#!/usr/bin/env python3
"""Check the exact native libraries in an ARM64 Field notes APK."""

import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path
from zipfile import ZipFile


def require(condition, message):
    if not condition:
        raise SystemExit("FAIL: " + message)


def inspect(library, *options):
    return subprocess.check_output(
        ["readelf", "-W", *options, library], env=dict(os.environ, LC_ALL="C"), text=True
    )


def symbols(path):
    defined = set()
    required = set()
    for line in inspect(path, "--dyn-syms").splitlines():
        fields = line.split()
        if len(fields) < 8 or not fields[0].endswith(":"):
            continue
        name = fields[7].split("@")[0]
        if fields[6] != "UND":
            defined.add(name)
        elif fields[4] != "WEAK":
            required.add(name)
    return defined, required


def verify(apk, platform):
    require(platform.is_dir(), f"Missing NDK platform libraries in {platform}")
    names = apk.namelist()
    expected = {"AndroidManifest.xml", "resources.arsc", "classes.dex", "assets/Portable.assets/LiberationSans-Regular.ttf",
                "assets/Portable.assets/OFL.txt", "assets/Portable.assets/Postcards.png", "assets/Portable.assets/Journal.ini"}
    expected.update("assets/licenses/" + license_name for license_name in (
        "PSG.txt", "SDL3-for-Pascal.md", "SDL3.txt", "SDL3_ttf.txt", "THIRD_PARTY_NOTICES.md",
        "Unicode.txt", "FreeType.txt", "HarfBuzz.txt", "PlutoVG.txt", "PlutoSVG.txt"))
    require(expected.issubset(names), f"Missing APK files {expected.difference(names)}")
    libraries = [n for n in names if n.endswith(".so")]
    require(len(libraries) == 4 and len(set(libraries)) == 4, "Expected four distinct shared objects")
    pascal = "libNativeProbe.so" if "lib/arm64-v8a/libNativeProbe.so" in names else "libPortableCallbacks.so"
    exports = {"libmain.so": {"SDL_main"}, pascal: {"PSG_Init", "PSG_Event", "PSG_Frame", "PSG_Quit"},
               "libSDL3.so": {"SDL_Init", "SDL_EnterAppMainCallbacks"}, "libSDL3_ttf.so": {"TTF_Init"}}
    require({f"lib/arm64-v8a/{lib}" for lib in exports} == set(libraries), "Unexpected library or ABI")
    with tempfile.TemporaryDirectory() as tmp:
        paths = {Path(n).name: Path(apk.extract(n, tmp)) for n in libraries}
        for name, path in paths.items():
            headers = inspect(path, "-h", "-l")
            require("AArch64" in headers and "ELF64" in headers, f"Wrong architecture in {name}")
            segments = [s.split() for s in headers.splitlines() if s.lstrip().startswith("LOAD ")]
            require(segments and all(int(s[-1], 16) >= 16384 and
                    (int(s[1], 16) - int(s[2], 16)) % 16384 == 0 for s in segments),
                    f"Misaligned ELF load segment in {name}")
            dynamic = inspect(path, "-d")
            require(f"Library soname: [{name}]" in dynamic, f"Incorrect SONAME in {name}")
            if name == pascal:
                # delphi.ld asserts the two hook sizes. Running them at dlopen time
                # crashes the RTL before SDLActivity can supply its Java context.
                require("(INIT_ARRAY)" not in dynamic and "(FINI_ARRAY)" in dynamic and
                        not re.search(r"\.(?:ctors|dtors)\b", inspect(path, "-S")),
                        "Expected deferred Delphi startup with no orphan constructors")
                require({"SDL_GetAndroidJNIEnv", "SDL_GetAndroidActivity"} <= symbols(path)[1],
                        "Missing SDL to Delphi Android context bridge")
            needed = set(re.findall(r"\(NEEDED\).*?\[(.*?)\]", dynamic))
            if name == "libmain.so":
                require({pascal, "libSDL3.so"} <= needed, "Missing SDL or Pascal library dependency")
            defined, required = symbols(path)
            require(exports[name] <= defined, f"Missing exports in {name}: {exports[name] - defined}")
            for dep in needed:
                require(Path(dep).name == dep, f"Absolute or relative dependency path in {name}")
                target = paths.get(dep, platform / dep)
                require(target.is_file(), f"Missing dependency {dep} for {name}")
                required.difference_update(symbols(target)[0])
            require(not required, f"Unresolved imports in {name}: {sorted(required)}")
            print(f"PASS: {name} has ARM64 exports, resolved dependencies and 16 KiB ELF alignment")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("Use check-android-package.py APK NDK_PLATFORM_LIBRARY_DIRECTORY")
    with ZipFile(sys.argv[1]) as archive:
        verify(archive, Path(sys.argv[2]))
