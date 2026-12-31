# Soft-lock secret ending — report

## What I built

Consecutive no-HP-loss spins on the same Monster `seat_uid` now count a stalemate streak (tutorial skipped). Spins 1–3 play at normal speed. From spin 4, the whole turn compounds ×1.5 each step through spin 9 (about ×11.39). Spin 10 shows a ribbon + parchment with Nathan’s exact lines, plays `confirm_big` as fanfare (no trumpet asset), defeats every living Monster through Grandpa’s Lantern’s sweep/defeat path, runs the normal dungeon clear, and sets a persistent `broke_the_game` cabin flag shown on Journal → Bests as **Broke the game**.

## Files

- `scripts/stalemate_break.gd` — streak/speed math + copy constants + swappable art paths
- `scripts/ui/stalemate_break_banner.gd` — ribbon/parchment UI (falls back to nameplate / tooltip parchment)
- `scripts/main.gd` — hooks on Spin land, HP loss, flee/leave, time scale
- `scripts/home_cabin.gd` — `broke_the_game` save flag
- `scripts/cabin/journal_overlay.gd` — Bests mark
- `scripts/dev/stalemate_break_selftest.gd` — headless coverage
- `assets/ui/stalemate/` — swappable art folder (Pixel can drop `ribbon.png` / `parchment.png`)
- `playtest/repot/inbox/REQ-20261231-stalemate-broke-the-game.md` — Cherry local shots

## Tests

`godot --headless --path . --script res://scripts/dev/stalemate_break_selftest.gd` → `STALEMATE_BREAK_OK`

- Spins 1–3 speed 1.0; spin 4 ×1.5; spin 9 ~×11.39
- HP loss resets streak + speed
- Freeze Ray Block + Mouse Scurry: no HP loss
- Spin 10 ending: badge set, speed restored, Monsters cleared via Lantern path

## Screenshots

- `/opt/cursor/artifacts/spin10_ribbon_parchment.png` (composed stand-in; live F5 shot is the repot request)
- Headless Godot also writes `user://stalemate_break_shots/spin10_ribbon_parchment.png` (plate fallback when the dummy renderer has no texture)

## Fanfare note

No trumpet SFX in the project. Ending uses `confirm_big`.

## Warhorn gold box (not coded this PR)

Ability text updated to Nathan’s rework sentence. Behavior still the old picker/+3 until Paper Fight answers. Questions are in `design/paper-fight/pending/warhorn-rework.md`.

## Open questions (Warhorn only)

1. Neighbors of the faced Monster only (no picker), or still click a Monster first?
2. If one Neighbor seat is empty/dead, does Warhorn still play, and is that side 0?
3. Is Block from Attack values after the +2, or before?
4. Is the +2 sticky for the rest of the dungeon (like today’s +3), or only this fight?
