# Fight clips

Short videos of a fight, for posts and devlogs. Made on your machine from a fight the
game already wrote down. Players do nothing.

| File | What it does |
|---|---|
| `from_report.js` | Reads the fight log in a playtest report (the "Log" block a note sent from inside a fight carries) and writes a draft fight script. |
| `make_clip.js` | Replays one fight script in the real game at normal speed, saves every frame, and makes an mp4 when ffmpeg is on PATH. |
| `clip_recorder.gd` | The part that runs inside the game. Started by `make_clip.js`, never by hand. |

None of this ships: the export leaves out everything under `tools/`.

## Where a fight comes from

1. **A playtest report.** A note sent during a fight opens a GitHub issue with the fight
   log in it. `from_report.js` turns that log into a draft: the monsters in the order they
   were faced, where each Spin landed, the items used, and each Done. The log does not
   say which items sat unused in hand, the starting HP and Moves, or which target or
   option an item asked for. The draft lists those under `todo`; fill them in if the clip
   needs them.
2. **A bot fight.** The play-test bot's fight scripts (`tools/playbot/check.js gen ...`)
   are already in the right shape. Pick one with `--case NAME`.
3. **By hand.** Same shape as the bot's (see the top of `tools/playbot/referee.gd`):

```json
{"name": "goblin-knife", "hp": 6, "moves": 4,
 "items": ["throwing_knife", "shield"], "monsters": ["goblin", "wizard"],
 "faces": [0, 0],
 "actions": [{"do": "use", "item": "throwing_knife"}, {"do": "done"}]}
```

## Making a clip

Run from the game folder:

```
gh issue view 123 --json body -q .body > _tmp/report.md
node tools/clips/from_report.js _tmp/report.md _tmp/fight.json
node tools/clips/make_clip.js _tmp/fight.json
```

The clip lands in `_tmp/clips/<name>.mp4` (ignored by git). Options:

| Option | Meaning |
|---|---|
| `--case NAME` | Which fight, when the file holds several |
| `--out DIR` | Where the clip goes (default `_tmp/clips`) |
| `--fps 30` | Frames per second |
| `--size 1280x720` | Window and clip size |
| `--hold 0.6` | Seconds to pause on each step so viewers can read it |
| `--max-frames 1800` | Stop recording after this many frames (60 s at 30 fps) |
| `--keep-frames` | Keep the PNG frames after the mp4 is made |
| `--offscreen` | Open the game window off the edge of the screen |

`GODOT=<path to Godot exe>` picks another Godot; `GAME_DIR=<folder>` records another copy
of the game.

## Your real save is safe

The game saves under `%APPDATA%\Godot\app_userdata\Spinheritance`. `make_clip.js` points
`APPDATA` and `LOCALAPPDATA` (and `XDG_DATA_HOME` on Linux) at a fresh temp folder for the
Godot it starts, the same way `tools/playbot/run_referee.js` does, and deletes that folder
when it is done. Do not run `clip_recorder.gd` with a bare `godot --script`: that would
open the real save.

## Why a window opens

Godot draws nothing under `--headless`, so there would be no frames. The recorder runs the
game in a normal window (it refuses to start headless) with `--fixed-fps`, so each saved
frame is exactly one step of game time and the clip plays at true speed even though saving
is slow. `--offscreen` moves that window out of the way.

## Good to know

- The fight is set up through the developer test room, the same way the bot's referee
  does it, so the clip shows the fight screen, not the walk in.
- Spins land where the script says. Random effects inside items can still roll
  differently from the original fight; Lucky Nickel and Berserker can be fixed with
  `"coin"` and `"hot"` (see the referee).
- PNG frames at 1280x720 are large. The tool stops at `--max-frames` and deletes the
  frames once the mp4 exists, unless you ask to keep them.
