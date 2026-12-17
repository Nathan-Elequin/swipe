# Paper Fight — Deck-draw: pick loot before the monster sits

**Pitch (Nathan’s words):** The new card flip animation when a new monster is drawn from the dungeon deck and seated is good, but it should clearly force the player to choose an item, THEN drop the monster into their seat and activate any of their on-enter abilities (like Phantom, Oligarch, etc.)

**Restate (what the player does):** You Defeat someone (or a hole otherwise opens). The dungeon-deck card lifts, glides, and flips so you can see who is coming. Two loot cards fly out and turn face-up. You must click one of those two items. Only after that click does the monster travel into the empty wheel seat. Only after that landing do on-enter abilities run (Phantom covers, Oligarch gifts items, Basilisk Gazes, Death Bell / Rust, and the rest). You cannot Spin, Use the hotbar, or skip past the loot while the hole is still empty. Tokens with no loot pair (Phoenix, Bear Trap) have no click; they still drop then on-enter.

**Where it happens in a round:** Mid-dungeon hole fill from the dungeon deck only (the approved card-flip path). Not the opening deal of six. Not a hotbar Use. The loot click is the same pick-two as today. The card you take goes into the hand, then the monster sits, then on-enter sees that hand. Used up: the loot card you did not pick stays out of the bag until reshuffle, same as today.

**Which existing cards this touches:**

- **Phantom** — pick first, then Phantom sits, then covers.
- **Oligarch** — gifts wait until after loot is in hand.
- **Basilisk** — Gaze happens after the new item is in hand.
- **Quiet Bell** — cannot Use it before they sit.
- **B.R.I.C.K. / Hydra** — one arriver at a time: pick, drop, on-enter, then the next card lifts.
- **Death Bell / Rust Bucket** — on-enter after the drop.
- **Tutorial / Undo** — same fill; undo during loot must not leave a half-seated arriver.

**Answers (2026-12-17):**

1. The pick-two loot: click one of the two items. Then they drop. Then on-enter. Hotbar stays locked until that is done.
2. Hang over the empty hole (or in the air after the split). Only after the click do they travel in, land, then on-enter.

Anchor gold box, same batch: a second Move while Petrified adds nothing; next Spin can +3 once again. Already how `_anchor_grow_on_petrify` works.

**Shipped:** `finish_drop()` after the loot click; `_deck_draw_commit_after_loot` awaits on-enter.
