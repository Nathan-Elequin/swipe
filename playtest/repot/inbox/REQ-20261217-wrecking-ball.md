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

# Wrecking Ball item (placeholder art + swing loop)

New Attack item: swings Attack 5 repeatedly until any enemy is Defeated (cap 10). Overkill hits the player via Attack damage (Block absorbs). Animation uses accelerating hero swipes (×2/3 per swing) and a swing-back beat on overkill. Art/SFX are placeholders until Pixel delivers.

## What to verify

- Hover shows `Attack 5 x N` (and overkill when cheap to estimate), otherwise `Attack 5, repeats`.
- Using the card swings until a Defeat, then discards; no Take swing after mid-loop Defeat.
- Overkill visibly hits the player (Block can soak it).
- Against Goblin, 10 swings then stop with 0 player damage from the ball.
- Placeholder `?` art is fine; do not treat missing Pixel art as a fail.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | dungeon fight | Grant Wrecking Ball; face a 7 HP Golem; hover the card | Face glyphs / tip read Attack 5×2 (or similar); ability text matches locked card text | 01-hover-preview.png |
| 02 | dungeon fight | Use Wrecking Ball on that Golem with 0 Block | Golem Defeated; player took overkill; card left the hand | 02-kill-overkill.png |
| 03 | dungeon fight | Face Goblin; use Wrecking Ball | Goblin still up; player HP unchanged by the ball | 03-goblin-cap.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-wrecking-ball/`
