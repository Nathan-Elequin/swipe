---
id: REQ-20261231-double-defeat-refill
status: open
priority: high
branch: cursor/double-defeat-refill-6d58
created: 2026-12-31T21:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Continue / Middle Progress → Adventure delve → fight with Ohhhhhgr + a 1-HP face target
---

# Double defeat refill (face + God of Empathy)

When Throwing Knife (or any Attack) kills the facing monster and Ohhhhhgr's God of Empathy also kills Ohhhhhgr in the same resolve, both defeats must draft/place before the next auto-Spin. The wheel must not collapse to two giant slices while the dungeon deck still has cards.

## What to verify

- Two deaths in one item resolve each get a dungeon-deck place (and loot draft in live play).
- Auto-Spin does not start while empty defeat seats are still pending.
- Wheel slice count stays consistent with survivors + fills (not a 2-slice half-wheel when the deck had cards).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat wheel | After face+Ohhhhhgr double kill with stocked dungeon deck | Four normal slices (survivors + two fills); not two giant halves | 01-after-double-kill.png |

Cloud headless capture (same setup): `/opt/cursor/artifacts/double-defeat-refill-after.png` — local Cherry should re-shoot in-game via godot-mcp into `playtest/repot/outbox/REQ-20261231-double-defeat-refill/shots/`.

## Pass criteria

- Row 01 shows a normal multi-slice wheel after the double kill.
- Headless `double_defeat_refill_selftest.gd` prints `DOUBLE_DEFEAT_REFILL_OK`.

## Outbox path

`playtest/repot/outbox/REQ-20261231-double-defeat-refill/`
