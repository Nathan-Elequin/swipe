---
id: REQ-20261231-stalemate-broke-the-game
status: open
priority: normal
branch: cursor/stalemate-broke-the-game-7072
created: 2026-12-31T21:50:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: playtest hub → Middle Progress → any dungeon with Freeze Ray + last Scurry Mouse (or force via stalemate_break_shots.gd)
---

# Soft-lock secret ending — ribbon + parchment

Spin-10 stalemate ending UI: ribbon banner and scrawled parchment over the fight.

## What to verify

- After 10 consecutive no-HP-loss spins on the same Monster, a ribbon lowers from the top reading exactly: `Congratulations, you broke the game!`
- Parchment under it reads exactly: `You deserve a prize: Here, how about you just win this dungeon?`
- Fanfare plays (confirm_big placeholder if no trumpet asset).
- Every living Monster is then defeated with Grandpa's Lantern sweep visuals.
- Normal dungeon clear / rewards follow.
- Journal → Bests shows **Broke the game** once the badge is set.
- Game speed returns to normal after the ending (and after any mid-streak HP loss).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| a | fight | mid-streak ~spin 5, wheel visible | combat screen + wheel | a-mid-streak-spin5.png |
| b | fight | ribbon fully lowered | "Congratulations, you broke the game!" legible | b-ribbon-lowered.png |
| c | fight | parchment unfolded | "You deserve a prize: Here, how about you just win this dungeon?" legible | c-parchment-unfolded.png |
| d | fight | lantern-style defeat | Monsters defeated / sweep | d-monsters-defeated.png |
| e | clear | post-clear | clear / rewards chrome | e-post-clear.png |
| f | cabin journal | Bests page after badge | "Broke the game" | f-journal-bests.png |

## Agent-captured shots (xvfb + opengl3)

Cloud: `xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 --resolution 1680x1040 -s res://scripts/dev/stalemate_break_shots.gd`

Cherry: re-shoot on F5 if llvmpipe frames look off.

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261231-stalemate-broke-the-game/`
