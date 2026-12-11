# Paper Fight — Hammock + Wastebasket (Recycler chain)

**Pitch (Nathan’s words):** Create both P5 items from the mock. Recycler already says copy once then Discard this.

**Answers (2026-12-11):**
1. Wastebasket can throw away any other hotbar card, including curses, tokens, Smoke, Keep, and petrified.
2. Grey until there is at least one other card. Continue needs 1–3 picks.
3. Click 1–3, then Continue on the Take arc.
4. Echo opens a new pick of up to 3.
5. Oligarch starts the pick. You cannot cancel.
6. Last monster: Heal 3, then Spin anyway.
7. Echo copies Heal 3 then Flee.
8. A Recycler that discards after copying can tick another Recycler (second copy of that discarded Recycler). A watcher that already fired on the original Discard is not copied back as a self-fire.

**Shipped:** `heal_then_flee` on `hammock`, `discard_blk` on `wastebasket`. Recycler fire now discards the watcher and chains.
