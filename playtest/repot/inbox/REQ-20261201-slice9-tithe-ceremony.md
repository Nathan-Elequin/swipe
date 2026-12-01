---
id: REQ-20261201-slice9-tithe-ceremony
status: open
priority: normal
tip_sha: beae5bb7
branch: cursor/abyss-tithe-ceremony-a83c
created: 2026-12-01T09:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Continue / Middle Progress with Cinder Forge cabinet at 5/5 (or bank the 5th Cinder unique) → cabin main
---

# Slice 9 — Abyss-open Tithe ceremony + pegboard loadout

One-time Grandfather letter when Abyss becomes startable (Cinder 5 uniques). Lantern appears on a six-slot pegboard by the door; lit = bring on next delve, dim = leave. Ownership permanent after ceremony.

## What to verify

- First time Cinder hits 5/5 (or next cabin entry on an already-at-5 save): 3–4 click-through letter lines (`nib.cabin.tithe.*`), Space/click advances, never stuck without exit.
- After the letter: Tithe Lantern icon on pegboard slot 0 (lit by default).
- Click peg: dims / relights; hover tags match lit/dim copy.
- Start a delve with peg lit → lantern in starting hand; with peg dim → not in hand.
- Use lantern in a run (discards) → return home → still owned on pegboard.
- Ceremony does not replay on a second cabin visit after owned.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | main | Cinder 5/5 save, first cabin entry after Slice 9 | Letter dialog open (grandfather voice); Space continue visible | 01-tithe-ceremony.png |
| 02 | main | After dismissing letter | Pegboard shows Tithe Lantern lit by the door | 02-pegboard-lit.png |
| 03 | combat | Delve started with peg lit | Hotbar includes Tithe Lantern | 03-delve-granted.png |

## Pass criteria

- Rows shot at 1680×1040 (or note viewport).
- `RESULT.md` pass/fail per id.

## Outbox path

`playtest/repot/outbox/REQ-20261201-slice9-tithe-ceremony/`
