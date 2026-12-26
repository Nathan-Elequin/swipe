---
id: REQ-20261226-damsel-animation-rework
status: open
priority: high
branch: cursor/damsel-animation-rework-aaa5
created: 2026-12-26T04:45:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress (or Continue) → fight with Damsel in Distress on the wheel; also open title once for presenter
---

# Damsel in Distress — reworked slash portrait + full-body idle / presenter frames

Cloud agent wired 23 verified 64×64 PNGs (slash f0–f4 + base, wheel idle/breathe/base, facing idle, title present f0–f5) and polished Damsel slash timing so the earnest clutch + warning finger-point (f3/f4) hold while neighbor link lines fire in `_damsel_resolve()`. Wheel position/size must stay locked — motion only inside sprite frames and VFX overlays.

## What to verify

- Title presenter Damsel plays the heel-rock → toe-lean warning loop (present f0–f5) crisply at Nearest (no blur).
- Wheel / facing idle (f0–f3) shows the same reworked full-body loop on her seat and stage; seats do not bob or resize.
- Damsel slash cut-in plays slash_f0→f4 smoothly; peak clutch (f3) and warning finger-point (f4) linger, then neighbor link lines fire while that pose is still readable.
- Combat wheel rect does not move or resize during Damsel setup, slash cut-in, or `_damsel_resolve()` (only a real window resize may move it).
- No player-facing copy changes; never show the word "Tier".

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title | Boot to title; focus a row that uses Damsel presenter (or force Damsel present frames) | Heel-rock → toe-lean present loop; crisp Nearest pixels | 01-title-presenter.png |
| 02 | fight | Middle Progress; seat Damsel on the wheel (facing or hover her seat) | Facing/wheel idle f0–f3 loop; seat footprint unchanged | 02-wheel-facing-idle.png |
| 03 | fight | Spin onto Damsel so `_damsel_resolve()` runs; capture mid slash cut-in at f3/f4 | Peak clutch + finger-point readable; link lines starting or about to fire | 03-slash-peak-cutin.png |
| 04 | fight | Same fight before/after Damsel ability (or pause mid-resolve) | Wheel rect identical vs idle fight frame | 04-wheel-geometry-lock.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the word "Tier".

## Outbox path

`playtest/repot/outbox/REQ-20261226-damsel-animation-rework/`
