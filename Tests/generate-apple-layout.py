#!/usr/bin/env python3
"""Compare Delphi Mach-O layout data with the selected SDL framework in Clang.

Use the paired generated sources from the pinned binding's abi-layout.sh.
Pass no object to emit a Delphi unit. Pass the compiled unit object to
generate C11 assertions for Xcode. No target code needs to be executed.
"""

import re
import struct
import sys
from pathlib import Path


def probes(src):
    pas = (src / "abi-layout.pas").read_text()
    c = (src / "abi-layout.c").read_text()
    sizes = re.findall(r"^  PrintSize\('(\w+)', SizeOf\((\w+)\)\);$", pas, re.M)
    fields = re.findall(
        r"^  PrintOffset\('(\w+)', '(\w+)', PtrOffset\(@(V_\w+), @(\3\.\w+)\)\);$", pas, re.M
    )
    keys = [("SIZE", name) for name, _ in sizes]
    keys.extend(("OFFSET", f"{name}, {field}") for name, field, _, _ in fields)
    c_keys = re.findall(r"^  PRINT_(SIZE|OFFSET)\(([^)]+)\);$", c, re.M)
    if keys != c_keys or len(keys) != 514 or len(set(keys)) != 514:
        raise SystemExit("Expected matching C and Pascal probes generated with SDL 3.4.4 headers")
    declarations = re.findall(r"^  V_\w+: \w+;$", pas, re.M)
    # A pointer to a global record and a pointer to a field of the same
    # record have the same relocation target. The two addends differ by
    # offsetof even before the linker assigns the record its final address.
    for_sizes = [(f"sizeof({name})", "nil", f"Pointer(SizeOf({typ}))") for name, typ in sizes]
    for_fields = [(f"offsetof({name}, {field})", f"@{base}", f"@{member}")
                  for name, field, base, member in fields]
    return declarations, for_sizes + for_fields


# Delimit the table with non-address words. Fail closed if the compiler
# changes how the constants are stored in the object.
BEGIN = (0x50534731, 0x53444C33)
END = (0x53444C33, 0x50534732)


def write_unit(declarations, rows):
    print("unit AppleLayouts;\ninterface\nuses SDL3;\nvar")
    print("\n".join(declarations))
    print(f"const\n  Layout: array[0..{2 * len(rows) + 3}] of Pointer = (")
    pairs = [tuple(f"Pointer({n})" for n in BEGIN)]
    pairs.extend((base, address) for _, base, address in rows)
    pairs.append(tuple(f"Pointer({n})" for n in END))
    print(",\n".join(f"    {a}, {b}" for a, b in pairs))
    print("  );\nimplementation\nend.")


def write_checks(obj, rows):
    data = obj.read_bytes()
    marker = struct.pack("<QQ", *BEGIN)
    if data[:4] != b"\xcf\xfa\xed\xfe" or data.count(marker) != 1:
        raise SystemExit("Expected one Delphi layout table in a 64-bit Mach-O object")
    start = data.index(marker) + len(marker)
    stop = start + 16 * len(rows)
    if data[stop:stop + 16] != struct.pack("<QQ", *END):
        raise SystemExit("Unexpected layout table length")
    print("#include <SDL3/SDL.h>\n#include <stddef.h>")
    print('_Static_assert(SDL_VERSION == SDL_VERSIONNUM(3, 4, 4), "Expected SDL 3.4.4 headers");')
    for (expression, _, _), (base, address) in zip(rows, struct.iter_unpack("<QQ", data[start:stop])):
        print(f'_Static_assert({expression} == {address - base}, "Delphi mismatch for {expression}");')


if __name__ == "__main__":
    if len(sys.argv) not in (2, 3):
        raise SystemExit("Use generate-apple-layout.py BINDING_PROBE_SOURCE_DIR [AppleLayouts.o]")
    variables, checks = probes(Path(sys.argv[1]))
    if len(sys.argv) == 2:
        write_unit(variables, checks)
    else:
        write_checks(Path(sys.argv[2]), checks)
