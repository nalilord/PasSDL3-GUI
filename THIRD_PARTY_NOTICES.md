# Third-party notices

The repository's MIT license covers project-owned PasSDL3-GUI code. Third-party
materials keep their own licenses.

## SDL3-for-Pascal

The `Lib/SDL3` Git submodule points directly to
[nalilord/SDL3-for-Pascal](https://github.com/nalilord/SDL3-for-Pascal), a
Delphi-capable fork of
[PascalGameDevelopment/SDL3-for-Pascal](https://github.com/PascalGameDevelopment/SDL3-for-Pascal).
Its units are distributed under the zlib license included in the submodule as
`LICENSE.md`. Individual source files may retain additional embedded notices,
including the dual MPL 1.1/LGPL notice in `jedi.inc` and the HIDAPI notice in
`SDL_hidapi.inc`.

## Unicode data

Unicode data in `Tests/Unicode` and the generated grapheme tables and emoji
catalogue in `Source` are distributed under the [Unicode License v3](Tests/Unicode/LICENSE.txt).
The picker uses [Unicode 17 emoji keyboard data](https://www.unicode.org/Public/17.0.0/emoji/emoji-test.txt).
Copyright © 1991–2026 Unicode, Inc.

## Field notes

[Field notes](Examples/06_portable) includes Liberation Sans Regular 2.1.5
from [Liberation Fonts](https://github.com/liberationfonts/liberation-fonts).
Digitized data copyright © 2010 Google Corporation. Copyright © 2012 Red Hat, Inc.
Keep the [SIL Open Font License 1.1 and notices](Examples/06_portable/Portable.assets/OFL.txt)
with the bundled font when redistributing the sample. The original illustrations
in `Postcards.png` are included under the project's MIT license.

## Native SDL libraries

SDL3 and SDL3_ttf runtime libraries are not committed to this repository. Their
upstream projects use the zlib license; obtain binaries or sources from the
[SDL releases](https://github.com/libsdl-org/SDL/releases) and
[SDL_ttf releases](https://github.com/libsdl-org/SDL_ttf/releases).
