#!/usr/bin/env python3
"""Adapt the pinned binding's paired ABI probes to a single Android process.

Use only generated *source* from tests/abi-layout.sh. Clang and Delphi each
calculate every size and offset again for ARM64 during the APK build.
"""

import re
import sys
from pathlib import Path


def generate(src, dst):
    c = (src / "abi-layout.c").read_text()
    pas = (src / "abi-layout.pas").read_text()
    c_rows = re.findall(r"^  PRINT_(SIZE|OFFSET)\(([^)]+)\);$", c, re.M)
    pas_rows = re.findall(r"^  Print(Size|Offset)\('(\w+)', (?:'(\w+)', )?", pas, re.M)
    keys = [(op.upper(), ", ".join(filter(None, (name, field)))) for op, name, field in pas_rows]
    if c_rows != keys or len(set(keys)) != 514 or len(keys) != 514:
        raise SystemExit("Expected the matching 514 C and Pascal probes generated with SDL 3.4.4 headers")
    rows = "".join(f"    PRINT_{op}({args}),\n" for op, args in c_rows)
    (dst / "layout.c").write_text("""\
#include <SDL3/SDL.h>
#include <stddef.h>

#define PRINT_SIZE(type) { #type, sizeof(type) }
#define PRINT_OFFSET(type, field) { #type "." #field, offsetof(type, field) }

static const struct { const char *name; size_t value; } table[] = {
""" + rows + """\
};
_Static_assert(SDL_MAJOR_VERSION == 3 && SDL_MINOR_VERSION == 4 && SDL_MICRO_VERSION == 4,
               "Unexpected SDL headers");

bool psg_verify_layout(size_t index, size_t actual)
{
    if (index >= SDL_arraysize(table)) return false;
    if (table[index].value != actual) {
        SDL_Log("FAIL: %s C=%zu Delphi=%zu", table[index].name, table[index].value, actual);
        return false;
    }
    return true;
}
""")
    # Keep the generated local variables, field spellings and PtrOffset helper.
    code = pas[pas.index("function PtrOffset"):].rstrip()
    if not code.endswith("end.") or "\nbegin\n  PrintSize(" not in code:
        raise SystemExit("Unexpected Pascal layout probe format")
    code = code[:-4].replace("\nbegin\n  PrintSize(", "\nbegin\n  N:=0;\n  Result:=True;\n  PrintSize(", 1)
    (dst / "AndroidLayout.inc").write_text("""\
function VerifyLayout(AIndex, AValue: NativeUInt): Boolean; cdecl; external 'libpsg_android.a' name 'psg_verify_layout';

function CheckLayout: Boolean;
var
  N: NativeUInt;

  procedure PrintSize(const AName: AnsiString; ASize: NativeUInt);
  begin
    if NOT VerifyLayout(N, ASize) then Result:=False;
    Inc(N);
  end;

  procedure PrintOffset(const AType, AField: AnsiString; AOffset: NativeUInt);
  begin
    PrintSize(AType, AOffset);
  end;

""" + code + """\
  if N <> 514 then Result:=False;
  if Result then SDL_Log('PASS: 514 Android ARM64 SDL layouts match (NDK and Delphi)');
end;
""")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("Use generate-android-layout.py BINDING_PROBE_SOURCE_DIR OUTPUT_DIR")
    generate(Path(sys.argv[1]), Path(sys.argv[2]))
