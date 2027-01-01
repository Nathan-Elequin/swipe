---
id: REQ-20260101-postcard-portrait-match
status: open
priority: high
branch: cursor/postcard-portrait-match-796b
created: 2027-01-01T18:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: end an outing → Postcard (Bosses beaten row) via F5 playtest hub
---

# Postcard bosses use wheel portraits

Cloud ship: postcard / combat-log faces now call `DungeonArt.monster_face` / `item_face` (wheel portrait + hand `item_tex`) instead of raw `MONSTER_PNG` / `ITEM_PNG` extras. Art files unchanged.

## What to verify

- Postcard "Bosses beaten" portraits for Phoenix Egg, Slime Boss, Vampire, Spider Queen, Dragon match those monsters on the wheel.
- "Items home" / Left Behind icons match the hand item cards.
- Save picture still works (share PNG).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | postcard | outing postcard with those 5 bosses beaten | each boss mount shows the live wheel art, not the old `assets/dungeon/extra/` still | 01-postcard-bosses.png |
| 02 | wheel | same run / staged wheel with those bosses | seat art matches the postcard mounts for the same ids | 02-wheel-portraits.png |
| 03 | share | Save picture from that postcard | share PNG saves; no crash | 03-share-picture.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Boss faces on postcard readable as the same sprites as the wheel.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20260101-postcard-portrait-match/`

## Cloud notes

Headless + xvfb composites also land under `design/audit-shots/cursor/postcard-portrait-match/` when `scripts/dev/postcard_portrait_match_shots.gd` is run with opengl3. Local Cherry should still F5-confirm.
