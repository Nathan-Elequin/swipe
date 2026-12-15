# A slimmer web engine (experiment, not yet run)

The engine file is about 38 MB of the 118 MB download. Godot can be built without the parts a
2D game never uses. This folder holds everything needed to try that; nothing here changes
what ships today.

## What is switched off

`tools/engine/slim_web.py`: 3D, the two 3D physics engines, 3D navigation, both XR
modules, multiplayer, and debug symbols. The engine docs put "no 3D" alone at about 15%.

Left on, on purpose: the advanced GUI (the game uses rich text; the in-game editors use
more) and 2D physics.

## How to try it

1. On GitHub: Actions, "Slim web engine (experiment)", Run workflow. It takes up to two
   hours the first time. It publishes nothing.
2. The run summary shows the engine file size with the stock engine and the slim one.
3. Download the `web-playtest-slim` artifact and play it through: title, cabin, a whole
   dungeon, the journal, the map, the settings menu, the feedback form. A missing engine
   part shows up as a blank panel or an error in the browser console, not as a crash.

## If it is good

Keep the `web-slim-template` artifact somewhere permanent, and point the "Web Playtest"
preset's custom release template at it in `export_presets.cfg`. Then lower the engine
line in `tools/qa/build_size_budget.json` so the saving cannot quietly be lost.

## Honest status

The workflow has never been run. The first run is its test: the Emscripten version, the
name of the zip the build writes, and whether the game needs a switched-off part are all
unproven. It cannot be started from a branch; it has to be on the repository's default
branch first.
