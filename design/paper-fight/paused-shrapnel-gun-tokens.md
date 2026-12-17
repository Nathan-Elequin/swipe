# Paper Fight — Shrapnel Gun bows as tokens

Paused 2026-12-17 so Collector / Speed Demon / Minotaur / Ale Flagon could take CURRENT.md. Questions were never answered. Restore this file to CURRENT.md after that fight ships.

**Pitch (Nathan’s words):**

All Longbows and Crossbows created by Shrapnel Gun need to be tokens for soup balance (they currently pay Uncommon 4 pips each, which is far too many). Keep them as red-backed Attack items for hotbar color and sort order. Do not silently zero their pips: the player should be able to tell, at the end of a dungeon, that holding them does not feed the pot.

**Restate (what the player does):**

The player uses Shrapnel Gun. Every Block item in the hotbar becomes a Crossbow or Longbow with that item's Block as Attack, still red, still in the Attack cluster of the hotbar. Those created bows still fire like the mill Crossbow / Longbow. When the dungeon ends, they are not worth soup pips. A mill Crossbow or Longbow picked from a draft still is.

**Where it happens in a round:**

Shrapnel Gun is a one-click use during a fight (no extra target for the gun). Each created bow is used up when fired, same as today. The new rule is only about what those created copies are worth after the fight / at dungeon end: token-like (0 soup, and possibly dropped before the pot), not mill Uncommon.

**Which existing cards this touches:**
- Shrapnel Gun (creator)
- Crossbow and Longbow (same names and rules as the mill cards; a drafted copy in the same hand must stay a real Uncommon)
- Soup pot (Common 2 / Uncommon 4 / Rare 6; tokens and curses 0; Keep 1)
- Phoenix / other Token-pool cards (dungeon-end drop; Recycler can keep a uid through that drop)
- Curses (Toll, Rust, spider egg, Blood Pact): 0 pips but black veil, sort last, block some hand tax — wrong look for a bow you just made
- Yellow utility items (sort after Attack, not with red)
- Keep items (a Block-with-Keep that gets morphed is already rebuilt as a fresh bow; Keep does not carry)
- Recycler (copying a created bow, then surviving token drop)
- Echo / last-item copy, if they copy a created bow
- Hand cap of 10 (created bows still occupy seats until they leave)
- Trophy collect-by-id (using a created Longbow would still count as having used Longbow)
- Ice Queen petrify / Anchor (created bows are Attack items; they can be petrified)
- Goblin (created Longbow still deals Attack, which Goblin ignores)
- Hornet / Hydra / extra swings (the bow's hit, not the token flag)
- Tutorial kit (Shrapnel Gun is Pool 5; no tutorial collision)

**Generous reading:**

Created bows stay in the hand, fly into the pot with everything else, and pay 0. The player still "has" them at the soup door, so they can fire them in the last fight. They need a visible mark so a drafted Longbow (4 pips) is not confused with a created one (0).

**Stingy reading:**

Created bows are instance tokens: they vanish when the dungeon ends, the same way Phoenix-style tokens leave, and never enter the pot. The player who holds them for soup gets nothing, which is the lesson. They still look like red Attack cards until they drop.

**Ways it can fail (crash, stuck game, card text that does not match the hit):**
- Changing catalog Longbow / Crossbow to Token-pool would make drafted bows drop and pay 0 too.
- Silent `junk` with no mark: the player still thinks six red Uncommons are 24 pips.
- Curse flag: black veil, wrong hotbar seat, feels like a tax on a card you wanted.
- Yellow utility: sits with yellow cards, not red Attack.
- Recycler / undo snapshot missing the instance token flag: a created bow becomes a real Uncommon after copy or undo.
- Two Longbows in one hand, one mill and one created, looking identical at the soup door.

**What the player sees:**

Red Crossbow / Longbow in the Attack cluster, same as today. At dungeon end they either vanish (token drop) or go in the pot for 0, and the card itself must not look like a mill Uncommon if a mill one can sit next to it.

**If we skip this:**

Shrapnel Gun stays a soup printer: each converted Block item is an Uncommon 4-pip bow. Holding a full converted hand into the pot dwarfs a normal haul.

**If we take the strongest reading:**

Created bows are tokens that drop at dungeon end, stay red, and are marked so a mill Longbow in the same hand is obviously the one that pays. Combat numbers do not change.

**Questions for Nathan:**
1. When the dungeon ends, do created bows vanish before the pot (true token drop), or go into the pot and add 0?
2. How should a created bow look different from a mill Crossbow / Longbow in the same hand?
3. If Recycler or another copy effect copies a created bow, is the copy also a token?

**Self-audit:** restated as what the player does · named a live collision · both readings · questions would change the code · not implementing this turn

**Recommendation (not a pick until the questions land):**

Do not curse them. Do not paint them yellow. Do not retarget mill Longbow / Crossbow. Stamp only the Shrapnel-created copies as instance tokens, keep `card_color` Attack so they stay red and left-clustered. Prefer dungeon-end drop over silent 0-pip soup: vanishing is the existing token rule, and it is the thing the player can see without a new soup exception. They still need a mark so a drafted Longbow in the same hand is not a bluff.
