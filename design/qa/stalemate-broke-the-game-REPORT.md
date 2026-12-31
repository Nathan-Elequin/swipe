# Soft-lock secret ending — report

## What I built

Consecutive no-HP-loss spins on the same Monster `seat_uid` now count a stalemate streak (tutorial skipped). Spins 1–3 play at normal speed. From spin 4, the whole turn compounds ×1.5 each step through spin 9 (about ×11.39). Spin 10 shows a ribbon + parchment with Nathan’s exact lines, plays `confirm_big` as fanfare (no trumpet asset), defeats every living Monster through Grandpa’s Lantern’s sweep/defeat path, runs the normal dungeon clear, and sets a persistent `broke_the_game` cabin flag shown on Journal → Bests as **Broke the game**.

## Files

- `scripts/stalemate_break.gd` — streak/speed math + copy constants + swappable art paths
- `scripts/ui/stalemate_break_banner.gd` — folded-tail ribbon (runtime geometry + gold trim) + parchment_panel_9 + Grenze scrawl
- `scripts/main.gd` — hooks on Spin land, HP loss, flee/leave, time scale
- `scripts/home_cabin.gd` — `broke_the_game` save flag
- `scripts/cabin/journal_overlay.gd` — Bests mark
- `scripts/dev/stalemate_break_selftest.gd` — headless logic coverage
- `scripts/dev/stalemate_break_shots.gd` — xvfb + opengl3 real-frame capture (a–f)
- `assets/ui/stalemate/` — swappable art folder (Pixel can drop `ribbon.png` / `parchment.png`)
- `playtest/repot/inbox/REQ-20261231-stalemate-broke-the-game.md` — Cherry local shots
- `playtest/repot/outbox/REQ-20261231-stalemate-broke-the-game/` — captured frames + RESULT.md

## Tests

`godot --headless --path . --script res://scripts/dev/stalemate_break_selftest.gd` → `STALEMATE_BREAK_OK`

`xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 --resolution 1680x1040 -s res://scripts/dev/stalemate_break_shots.gd` → `STALEMATE_BREAK_SHOTS_OK`

## Screenshots (real renderer)

Under `playtest/repot/outbox/REQ-20261231-stalemate-broke-the-game/shots/`:

- `a-mid-streak-spin5.png` — combat mid-streak, wheel visible
- `b-ribbon-lowered.png` — ribbon fully down, copy legible
- `c-parchment-unfolded.png` — parchment + prize line legible
- `d-monsters-defeated.png` — defeat sweep / empty seats
- `e-post-clear.png` — post-clear rest area
- `f-journal-bests.png` — Journal Bests shows Broke the game

Also mirrored under `/opt/cursor/artifacts/`.

## Fanfare + speed

- No trumpet SFX in the project. Ending uses `confirm_big` (verified via session_log spy: `FANFARE_CUE=confirm_big`).
- After clear: `_stalemate_speed_mult=1.0`, `Engine.time_scale=0.675`.

## Warhorn (ignored this follow-up)

Ability text was updated earlier; behavior still waiting on Paper Fight. Not part of this verification pass.
