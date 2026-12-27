---
id: REQ-20261227-living-armor-barkeep
status: open
priority: normal
branch: pixel/living-armor-barkeep
created: 2026-12-27T22:00:00Z
created_by: pixel
viewport: 1680x1040
entry: F5 playtest hub, fresh save, real player path into a dungeon
---

# Living Armor Block persistence + Barkeep drink prompt

Living Armor should keep Attack equal to the most recent Block gained, between Spins, the way Skeleton keeps the last enemy HP. It should not drop back to printed 3 on the next Spin.

Barkeep's drink choice should read like the Merchant offer prompt (gold offer plates) while still using the Hired Hand choice treatment on the two drinks. Drink labels stay Heal 3 / Poison 3. No copy rewrite.

## How to play it

- godot-mcp real player input only. No dev hooks, no cheat codes, no direct state edits, and never OS-level mouse or keyboard.
- Fresh save, window at 1680x1040.

## What to verify

- Gain Block while Living Armor is on the wheel. Spin again. Living Armor Attack is still that Block amount, not 3.
- A later Block gain replaces that Attack, and the new value also survives the next Spin.
- Spin onto Barkeep. Heal 3 and Poison 3 are offered as gold Merchant-style offer plates, and picking one still applies the drink to the player and living Neighbors.
- Compare that prompt with Merchant and Hired Hand prompts.
- Wheel does not move or resize. Spin timing unchanged.
- No player-facing copy changes.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Living Armor on wheel after gaining Block | Attack equals the Block gained | 01-living-armor-after-block.png |
| 02 | fight | Same Living Armor after the next Spin | Attack still equals that Block, not 3 | 02-living-armor-next-spin.png |
| 03 | fight | Spin onto Barkeep, drink choice open | Heal 3 / Poison 3 gold offer plates | 03-barkeep-drink-prompt.png |
| 04 | fight | Merchant offer prompt | Gold offer plates on legal items | 04-merchant-prompt.png |
| 05 | fight | Hired Hand bribe prompt | Choice rings on hand items, Decline | 05-hired-hand-prompt.png |

## Pass criteria

- Shots at 1680x1040.
- RESULT.md marks each id pass/fail.
- Real playthrough only.

## Outbox path

playtest/repot/outbox/REQ-20261227-living-armor-barkeep/
