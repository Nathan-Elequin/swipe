---
id: REQ-20261217-wrecking-ball
status: open
priority: normal
branch: cursor/wrecking-ball-49d2
base: playtest/latest
created: 2026-12-17T03:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress or Brand New → fight with Wrecking Ball in hand (dev grant / pool 3 Ashen Crypt)
---

# Wrecking Ball item (Pixel art wired)

New Attack item: swings Attack 5 repeatedly until any enemy is Defeated (cap 10). Overkill hits the player via Attack damage (Block absorbs). Each swing plays `wrecking_ball_swing` f0–f5 with `speed_scale = 1.5^(n-1)` (no floor), impact VFX on landing, recoil frames on overkill.

## What to verify

- Hover shows `Attack 5 x N` (and overkill when cheap to estimate), otherwise `Attack 5, repeats`.
- Card icon is the black wrecking ball + chain (not Ball & Chain, not magenta placeholder).
- Using the card: accelerating swing anims into the face, clang + impact burst each land, then discard.
- Overkill: recoil swing-back on the player (Block can soak).
- Against Goblin, 10 swings then stop, 0 ball damage to you; late swings look very fast (no floor).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | dungeon fight | Grant Wrecking Ball; face a 7 HP Golem; hover the card | Icon + tip Attack 5×2 (or similar); ability matches locked text | 01-hover-preview.png |
| 02 | dungeon fight | Use Wrecking Ball on that Golem with 0 Block | Swing/impact readable; Golem Defeated; overkill recoil; card gone | 02-kill-overkill.png |
| 03 | dungeon fight | Face Goblin; use Wrecking Ball | Ten fast swings; Goblin still up; player HP unchanged by the ball | 03-goblin-cap.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-wrecking-ball/`
