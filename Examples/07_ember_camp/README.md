# Ember Camp

A small interactive campsite rendered with PSG's [Pixel theme](../../Docs/DEVELOPER_GUIDE.md#pixel-theme-and-game-controls).
The menu uses normal PSG widgets on top of animated pixel art. Change the
fire intensity, toggle fireflies or rest until dawn to restore health.
Use **View valley** or Escape to hide the panel, then **Camp menu** to return.

[![Ember Camp at night with a health bar, fire controls and camp menu](../../Docs/images/ember-camp.png)](../../Docs/images/ember-camp.png)

## Run

Follow the [setup guide](../../README.md#quick-start). From the repository root,
build and start the example with Delphi Win64 under WSL.

```sh
bash build-wsl-generic.sh Examples/07_ember_camp/EmberCamp.dpr Win64 delphi
./Bin/Win64/EmberCamp.exe
```

On Linux with Free Pascal, use the following commands.

```sh
bash build-wsl-generic.sh Examples/07_ember_camp/EmberCamp.dpr Linux64 fpc
./Bin/Linux64/EmberCamp
```

Pass `-self-test` to exercise the menu and scaled pointer input. Add
`-capture` to write `EmberCamp.bmp`, `Dawn.bmp` and `Valley.bmp` next to the executable.

## Use the same approach in a game

[EmberCamp.dpr](EmberCamp.dpr) sets a 448 × 252 logical resolution on the SDL
renderer, uses integer presentation and starts at 3×. A transparent root lets
the game scene show through. [Camp.Scene.pas](Camp.Scene.pas) draws the scenery,
sprites, fire and sparks. The static background uses a nearest-filtered texture.
No external sprite sheets or font files are needed.

For a playable inventory, spell wheel, dialogue, input binding, movement stick
and graphics preset selector, open [Test Lab](../01_test_lab/README.md#game)
with `-game`.
