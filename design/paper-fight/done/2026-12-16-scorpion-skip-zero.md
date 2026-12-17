# Paper Fight — Scorpion skips 0 Attack / Block items

**Pitch (Nathan’s words):** When targeting 'items that attack/block', this ability should not fire if it is an attack/block value of 0 (example: Buckler when the player hasn't been attacked yet, Left Bracer if that neighboring monster is Shrouded)

**Restate (what the player does):** You Spin onto Scorpion. Venom Sac picks a random Attack or Block item in your hand and turns it into a Poison Flask with that item’s current number. A Buckler showing 0 (you have not been hit yet) and a Left Bracer showing 0 (that neighbor is Shrouded) are not legal picks. If the only Attack/Block items you have are 0, Scorpion does not transform anything this Spin.

**Where it happens in a round:** On Spin, after Cleric and the other On Spin changes. Copied once. Happens by itself.

**Which existing cards this touches:** Buckler, Left/Right Bracer, Chain, Grimoire, Knucklers, Helmet, Medallion, Shield, Chakram, Quiet Bell, Plague Doctor, Recycler.

**Generous reading (picked):** Skip 0s. Still convert a random item that currently has a real Attack or Block number. If every Attack/Block item is 0, Scorpion does nothing this Spin.

**Stingy reading (not used):** Keep 0s in the roll. If the pick is 0, skip the whole ability this Spin.

**Ruling (2026-12-16):** skip_zeros_pick_real.

**Shipped:** `_scorpion_is_target` requires `_scorpion_value(it) > 0`.
