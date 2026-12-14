# Spinheritance

Grandpa Bartleby Snatchwick died inside the mountain. You go down to bring his things home.

A shrinking-wheel dungeon: monsters sit on a wheel, you spin to face one, and every item you
do not spend in a fight can be carried back to the cabin. Friends play the itch.io page.
This repo is the source.

Working on the game? Start with [AGENTS.md](AGENTS.md).

## Play

**Play (playtest):** https://nathan-elequin.itch.io/spinheritance-playtest

The public page https://nathan-elequin.itch.io/swipe is frozen. Do not push builds there.

Source: https://github.com/Nathan-Elequin/swipe (the repo keeps its old name; the game is Spinheritance)

The live branch is `playtest/latest`. `main` is no longer used.

## Open in Godot (editing)

1. Godot **4.7.2**
2. Import this folder
3. F5

Roster, Script, and Developer Test only show in the editor. They are hidden in the web build friends play.

## Export the playtest web build

F5 in the editor is the playtest game. Friends play the playtest itch page.

Godot: **Project → Export → Web Playtest → Export Project** to `build/web-playtest/index.html`.

```
Godot_v4.7.2-stable_win64.exe --headless --path . --export-release "Web Playtest" build/web-playtest/index.html
```

After a playable fix, export and `butler push` in that same turn to `nathan-elequin/spinheritance-playtest` (channel `html5`). Do not wait. Do not push `nathan-elequin/swipe`. Worker setup: `tools/playtest-inbox/README.md`.

## Check a change

```
./tools/qa/run_tip_smoke.sh
```

Loads the game, runs every self-test and the banned-word check, and prints one summary.
It uses a throwaway save folder. Details: [tests/README.md](tests/README.md).
