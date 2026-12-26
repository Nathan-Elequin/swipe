---
id: REQ-20261225-rubber-vest
status: needs_fix
priority: normal
tip_sha: a6439bb
branch: playtest/latest
created: 2026-12-25T23:10:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Rubber Vest in hand
---

# Rubber Vest Flee then self-Attack

Cloud ship of Pool 2 Uncommon Cheese item **Rubber Vest** (`rubber_vest`): Flee, then the next Monster you Spin immediately attacks itself (Flying Saucer pending-flag + Pocketwatch `_watch_attack` self-target). Pixel art pack wired verbatim.

## What to verify

- Hotbar shows Rubber Vest art (round coral-red rubber vest) and playable Cheese look.
- Ability / Shift: “Flee, then the next Monster you Spin immediately attacks itself.” / “Flee. The Monster you land on hits itself with its full Attack (every swing).”
- Play: Flee auto-Spins; landed monster hits itself; if it survives, Take still works.
- Multi-hit (Hornet) bounces every swing into itself; solo last monster still self-hits; Bodyguard neighbor redirects.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Rubber Vest in hand, face a living Enemy | card art readable; Flee + impact face glyphs | 01-hand.png |
| 02 | fight | after Rubber Vest use lands on a living Enemy | that Enemy shows self-hit HP loss (or Defeat) | 02-after-bounce.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-rubber-vest/`
