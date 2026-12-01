---
id: REQ-20261201-slice10-tithe-throw
status: open
priority: normal
tip_sha: 9c751eba
branch: cursor/tithe-throw-ending-a83c
created: 2026-12-01T10:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 → Verdant start with Tithe Lantern lit on pegboard → Push through all 5 → clear Abyss still holding lantern → Leave home
---

# Slice 10 — Tithe throw ending

True ending when Abyss is cleared on a Verdant→full-chain run while still holding the Tithe Lantern. Reuses ending cutscene frames with a dark tint + Grandfather letter (`nib.ending.tithe.*`). Same ABYSS victory code afterward. Without lantern / mid-chain start → normal victory + missing hint.

## What to verify

- Verdant start, lantern in hand, clear Abyss, Leave → dark-tinted throw cutscene (skippable) → victory screen with ABYSS code (no missing hint).
- Same path but use/discard lantern before Leave → normal victory + hint line about starting at Verdant / keeping the lantern.
- Fresh-start mid-chain (e.g. Cinder), clear Abyss with lantern → normal victory + hint (not throw).
- Ownership still permanent on pegboard after either ending.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | cutscene | True ending path after Abyss Leave | Dark-tinted ending frames + Tithe letter lines | 01-tithe-throw.png |
| 02 | victory | After throw | Victory / code card shows ABYSS-XXXX-XXXX | 02-victory-code.png |
| 03 | victory | Abyss clear without lantern | Normal victory body includes missing-lantern hint | 03-victory-hint.png |

## Pass criteria

- Rows shot at 1680×1040 (or note viewport).
- `RESULT.md` pass/fail per id.

## Outbox path

`playtest/repot/outbox/REQ-20261201-slice10-tithe-throw/`
