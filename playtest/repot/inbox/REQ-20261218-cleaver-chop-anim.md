---
id: REQ-20261218-cleaver-chop-anim
status: open
priority: normal
tip_sha: 01875f62
branch: cursor/cleaver-chop-anim-cebb
created: 2026-12-18T21:55:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → enter a fight with Cleaver in hand
---

# Cleaver dedicated chop animation

Cleaver no longer reuses Wrecking Ball's swing. It plays its own 6-frame chop, impact FX, and whoosh/hit SFX, speeding up each repeat like Wrecking Ball, with horizontal flip on odd chops.

## What to verify

- Using Cleaver in a fight plays `cleaver_chop_f0..f5` (not wrecking ball chain swing).
- Impact beat shows diagonal slash sparks (`cleaver_impact`), not wrecking ball ring.
- Odd chops flip horizontally; repeats accelerate (1.5× each).
- Wrecking Ball still uses its own swing / clang / recoil unchanged.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Facing a high-HP monster with Cleaver; use Cleaver so at least 2 chops play | Cleaver blade chop frames visible on the facing enemy (not wrecking ball) | 01-cleaver-chop.png |
| 02 | fight | Same fight, catch impact frame / sparks | Diagonal slash impact FX on the enemy | 02-cleaver-impact.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261218-cleaver-chop-anim/`
