---
id: REQ-20261226-will-shelf-burst-sfx
status: open
priority: high
tip_sha: bd82b4f2c
branch: cursor/will-shelf-burst-sfx-753d
created: 2026-12-26T02:45:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → finish a dungeon with unused uniques → climb home → Hall trophy shelf unpack
---

# Grandpa's Will shelf→strip burst + rising tick SFX

Cloud ship of Nathan's approved shelf-to-Will point burst: Hall WillStrip slide-in, literal `+8`/`+12`/`+16` ring-out over shelved uniques, golden arc into Grandpa's Will, impact shake/glow, rising `will.tick` per bar mark, plus the same rising tick in core combat for 1–3 pt kills. Cloud cannot F5 — local Cursor shoots these on this PR branch (or `playtest/latest` after merge).

## What to verify

- Returning to the Hall with unused unique items slides Grandpa's Will in at top-right `(1310, 40)` clear of the Collector's Crest before the first scoring shelf land.
- Each unused unique rings the literal `+8` / `+12` / `+16` over its shelf slot, plays a bright launch chime, flies a rich golden burst to the Will strip, shakes/glows the strip, and ticks the bar forward by that exact amount with rising ticks.
- Already-paid / used items (0 home points) place on the shelf with no burst.
- After the last scoring item (or Skip), the strip tucks away cleanly; Hall stays clear for the Crest; dock position restores to `(1310, 40)`.
- In a fight, beating a Minion/Elite/Boss plays the same crisp rising `will.tick` per small bar mark (and a light strip pulse); optional compact `+1`/`+2`/`+3` near the strip. Wheel position and size never change.
- Reduce motion: no stuck strip, bar total still correct, clean tuck.
- Never show the word "Tier".

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | hall | Climb home with at least one unused Common/Uncommon/Rare; watch first scoring shelf land | WillStrip slid in at top-right; bold `+N` over item; gold flying to strip | 01-shelf-burst-launch.png |
| 02 | hall | Same return, mid-impact on a Rare (+16) | Strip vibrating/glowing; bar advanced; Crest still clear | 02-shelf-impact-glow.png |
| 03 | hall | After unpack finishes (or Skip) | WillStrip tucked away; Hall Crest clear; no stuck strip | 03-strip-tucked.png |
| 04 | fight | Defeat a Minion for +1 Will | Compact gain near strip; bar ticks with audible rising ticks; wheel unmoved | 04-combat-will-tick.png |
| 05 | fight | Wide 1680×1040 after combat Will tick | Wheel rect unchanged; no Tier anywhere | 05-combat-wheel-safe.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the word "Tier".
- Wheel rect unchanged vs pre-tick baseline on this checkout.

## Outbox path

`playtest/repot/outbox/REQ-20261226-will-shelf-burst-sfx/`
