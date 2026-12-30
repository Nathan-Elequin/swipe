# Paper Fight — 2026-12-29 monster tweaks

Batch from Nathan. Number-only, name-only, art-only, and “same function, new sentence” rows are listed under **Not in this fight**. Everything else is fought here. **Do not implement this turn.**

---

## Not in this fight (no rule collision)

- **Scaredcrow** Attack 3 (from 4). Exact number. Catalog `atk.base` is 4 and `atk_base` is already 3 — both become 3.
- **Mouse** 1 HP (from 5). Exact number.
- **Hornet Swarm** sprite unsquished to original dimensions. Art only.
- **Minotaur** Call name → Blockhead, same rule (full Block → +2 Attack). **Juggernaut** Call name → Butterfingers, same rule (Spin me → Gain a Shield). Names only. Today Blockhead is Juggernaut’s Call name; it moves to Minotaur.
- **Brainiac** Call name → Defenestration, same rule (Enter: Abacus; Spin me: lose HP = highest Block item).
- **Clockwork Knight** Ability already is “When I am Defeated, raise my Neighbor's HP and Attack until they are equal.” Same function; official sentence stays that.
- **Fan Knives** → Pool 2. Placement, not a rule. Pool 2 item mix will take it; at most two mill cards get dragged. Cheap Habit telegraph (slash + Junkie aura on forced discard) is feel on an existing rule unless a question below says otherwise.
- **Martyr** official Ability is already the new sentence. The **remaining-HP number** is still fought below because live Flow measures after the killing loss.

---

## 1. Crystal Warden — shorter Rock of Ages

**Pitch (Nathan’s words):** rewrite: "On Spin, Freeze a random Item. You may click Frozen Items to turn them into Medium Shards."

**Restate:** Every Spin, one random unfrozen item in the hotbar becomes Frozen. While that freeze is on the card, you may click it. That click replaces the item with a Medium Shard. You do not click a target on the wheel.

**Where it happens:** On Spin (Warden alive, not silenced) — auto. Click Frozen — player click, that seat becomes a Medium Shard (not used up as the original item). Today the click only works while a living unsilenced Warden is on the wheel, and Frozen thaws on the next Spin.

**Which existing cards this touches:**
- Freeze Ray / other Freeze — Frozen from someone else sitting on the bar when you click.
- Curses (Spider Egg, Exhaustion) — today they can be Frozen and clicked into shards.
- Medium Shard / Glass Cannon — shard then splits on HP loss; Junkie treats Common shards as Common.
- Oligarch (old Freeze tax) — if both freeze, click-to-shard may steal Oligarch’s lock.
- Quiet Bell — both halves off today.
- Thaw on next Spin — if Warden dies mid-fight, Frozen items may still be Frozen until thaw.

**Generous reading:** Dropping “While I’m alive” means you can still click Frozen items into shards after the Warden dies, and any Frozen item (Freeze Ray included) is clickable.

**Stingy reading:** Shorter text, same as today: only while a living Warden is on the wheel, and only items this ability Frozen.

**Ways it can fail:** Click still waiting after Warden dies; shard click eating a Freeze-Ray lock the player thought was just “skip a turn”; curse → shard removing the curse for free.

**What the player sees:** Frozen card, click it, it becomes a Medium Shard. If that still works after the Warden is gone, the balloon no longer explains why.

**If we skip this:** Live Rock of Ages already does Freeze + click-to-shard while alive.

**If we take the strongest reading:** Kill the Warden, then convert every Frozen card (including curses and Freeze Ray) into shards.

---

## 2. Junkie — Cheap Habit telegraph

**Pitch:** Slash portrait every forced discard; Commons blocked from that discard; aura so it is clear Junkie being alive is why.

**Restate:** When the hand is over 10, you must toss. Commons cannot be the toss. The slash plays, and Junkie’s aura is on during that toss.

**Where it happens:** Forced discard only (hand cap). Not a new spend rule if Commons are already locked.

**Touches:** Recycler / Echo / Knucklers (real Discard vs forced toss); Cube enter; curses already unchoosable; Silence.

**Generous / stingy:** Same rule; this is the slash + aura. No code-fork unless “forced discard” is meant to include every Discard, not only over-10.

**If we skip:** Live Cheap Habit already locks Commons on over-10.

---

## 3. Fungal Colony — Spore Outbreak → copy on Poison death

**Pitch:** "On Spin, I apply 2 Poison to my Neighbors. When another Monster dies to Poison, they turn into an exact Copy of me." (should follow polymorph logic)

**Restate:** Every Spin, each living Colony marks 2 Poison on its two Neighbors. When a different monster’s HP hits 0 from a Poison tick, that seat becomes a Fungal Colony instead of staying empty. You do not click.

**Where it happens:** On Spin, auto, every Colony on the wheel. Poison death, auto. Polymorph today: facing monster becomes the chosen Neighbor’s card with that Neighbor’s current HP, max HP, Attack (minus aura), and poison. **Not** a Defeat. Seat stays filled.

**Which existing cards this touches:**
- Polymorph — the named copy path (current stats, no Defeat, seat stays).
- Barkeep / Poison Frog / player Poison flasks — who applied the killing Poison; text says dies **to Poison**, not “Poison I applied.”
- Hex / Boot / Net — not Poison, no copy.
- Wick / Berserker / Victory Flask / Mimic — fire on Defeat. Polymorph does not Defeat.
- Goblin — Poison can kill Goblin (Attack cannot). Copy would replace Goblin.
- Slime — ATK=HP; copy is a Colony, not a Slime.
- Commander / Lich auras — recalc after the seat’s id changes.
- Quiet Bell — both halves off.
- Two Colonies — which “me”; both applying 2.
- Empty neighbor / last monster — no neighbor, or the whole wheel becoming Colonies.
- Tutorial kit — no Colony there.

**Generous reading:** Any Poison kill anywhere (even your flask) turns that seat into a full printed Colony (6 HP / 3 Attack, no leftover poison). Transform like Polymorph: not a Defeat, wheel does not shrink, you now face or neighbor a new Colony.

**Stingy reading:** Only Poison the Colony applied. Copy the **living** Colony’s current HP/Attack/poison (Polymorph’s “exact”). If that was a Defeat, the seat empties then a Colony is not spawned (or is spawned after Defeat). Colony dying to Poison does not copy.

**Ways it can fail:** Infinite Colonies (poison Neighbors → they become Colonies → next Spin they poison their Neighbors). Copy keeps the killing Poison and dies again the same tick. Wick double-pays if it is both Defeat and transform. Two Colonies, dead seat copies the wrong one.

**What the player sees:** Neighbor hits 0 from the droplet, poof, another mushroom is sitting there.

**If we skip:** Live Colony still gives 1 Poison to Neighbors and you gain that Poison when someone dies to it.

**If we take the strongest reading:** One Colony can fill the wheel with printed 6/3 Colonies without those deaths counting as Defeats, so Wick never ticks and you never get loot from those seats.

---

## 4. Fairweather — Heal you, then she grows

**Pitch:** "On Spin, I Heal you for 1. If I do, I Gain +2 HP and Attack."

**Restate:** On Spin she tries to Heal you 1. If that Heal actually adds HP, she gains +2 current/max HP and +2 Attack. The old “when you Lose HP, she shrinks” is gone.

**Where it happens:** On Spin, auto. Heal is the same Heal as potions (hits current HP, not over max unless something else says so). Number on her plate updates if the Heal happened.

**Which existing cards this touches:**
- Cleric / Heal-on-Heal items / cheers that watch Heal.
- Full HP (6 or soup-boosted) — Heal 1 does nothing, so “If I do” means she does not grow.
- Bleed / Poison on you — Heal 1 still lands if you are missing HP.
- Quiet Bell.
- Multiple Fairweathers — each Spin each one Heals 1 (2 HP if two live) and each grows if their Heal landed.
- Old Fairweather shrink — removed, so taking a hit no longer punishes her.
- Move is not Spin.

**Generous reading:** Every Spin while she lives anywhere, Heal 1 even at full (overheal or still counts) and she always gains +2/+2.

**Stingy reading:** Only when you Spin **onto her**. Heal 1 only if you are missing HP; at full she does nothing and does not grow.

**Ways it can fail:** Two Fairweathers Heal 2 then both grow from the same Spin. Heal at full still triggering grow. Shift text still describing the old shrink.

**What the player sees:** Spin, you gain 1 HP (or don’t), her plate jumps +2/+2 only when you did.

**If we skip:** Live Fairweather still grows on every Spin and shrinks when you Lose HP.

**If we take the strongest reading:** Park her on the wheel, Spin other fights, Heal 1 and a bigger monster every Spin even at full HP.

---

## 5. Powder Keg — Short Fuse rewrite

**Pitch:** Powder Keg (4 hp, 2 atk) Short Fuse "On Spin, I Lose 1 HP. If you are facing me when I am Defeated, I Attack you twice more." Counts for Poison, Hex, Take combat resolution (3 Attacks total), and slaying while facing. Exception: dies anywhere else on the wheel. Scary aura at 1 HP.

**Restate:** He is 4 HP / 2 Attack. On Spin he loses 1 HP. If that (or anything else) Defeats him while you are facing him, he Attacks you two extra times at his Attack. Take while facing: his normal combat Attack plus those two = three hits. If he dies on another seat, no extra Attacks. At 1 HP his sprite/HP glows because the next Spin onto him will tick him to 0.

**Where it happens:** On Spin HP loss — auto. Extra Attacks — when Defeat happens while facing. Aura — while HP is 1. Old “Attack damage explodes to neighbors/self/you” is gone.

**Which existing cards this touches:**
- Hornet Swarm — two swings vs Keg’s “twice more” on top of Take.
- Hex — Defeat while facing, no Take swing unless you already Took.
- Poison tick — can Defeat from any seat; extra Attacks only if facing.
- Boot / Net / Scythe / instant Defeat — facing = two extra Attacks.
- Goblin — extra Attacks are Attacks at you, not at Goblin.
- Block / Dragon pierce / Bodyguard — extra hits are normal Attacks into Block.
- Quiet Bell — both halves off?
- Wick — Neighbor Defeat still ticks Wick if this is a real Defeat.
- Take / bleed twice (Hornet flow) — three hits can Bleed three times.
- His own On-Spin −1 at 1 HP while **not** facing: Exception says no extra Attacks.

**Generous reading (for the player):** On Spin −1 only when you land on him. Extra Attacks only the two death hits; Take is 1+2=3. Hex/Poison while facing = only two hits (no phantom third). Aura only at 1 HP.

**Stingy reading (for the player):** On Spin −1 every Spin while he lives anywhere, so at 1 HP a Spin onto anyone else kills him off-facing (no extra Attacks) and you never had to land on him. Extra Attacks ignore Block.

**Ways it can fail:** On-Spin −1 on a 1 HP keg not facing you: dies silently, aura lied. Take after he already died on Spin: 2 death hits then a Take at a corpse. Hex while facing counted as 3. Neighbor kegs no longer chain (old fuse gone) — intended.

**What the player sees:** Fuse burns 1 HP per (relevant) Spin. At 1 HP he glows. Kill him in your face → two more swings. Kill him over there → he just goes.

**If we skip:** Live Short Fuse still explodes 1 to neighbors, self, and you on Attack damage.

**If we take the strongest reading (against the player):** Every Spin anywhere ticks him; facing Defeat always adds two unblocked Attacks on top of Take and Hex.

---

## 6. Martyr — remaining HP on death

**Pitch:** "When I lose HP, I die. When I am Defeated, my Neighbors gain HP equal to my remaining HP."

**Restate:** Any HP loss kills Martyr (0 Attack, 6 HP). When that Defeat happens, each living Neighbor gains HP equal to Martyr’s remaining HP. Official Ability already is this sentence. Live Flow: remaining HP is **after** the loss that killed them; instant Defeat with HP still up uses the HP still on the plate.

**Where it happens:** Auto on HP loss / Defeat. Neighbors gain max HP like Vampire today.

**Touches:** Poison 1 on 6 HP; Boot/Hex Defeat with 6 HP still on the plate; empty neighbors; Quiet Bell; Wick (this is a Defeat); Vampire stacking max HP.

**Generous (for the player, mean for neighbors):** Remaining = after the hit (1 damage on 6 → neighbors get 5, or 0 if the die-on-loss zeros them). Hex Defeat → neighbors get 6.

**Stingy / scary:** Remaining = before the hit (1 damage on 6 → neighbors get 6). Hex → get 6.

**Ways it can fail:** 6 damage on 6 HP → remaining 0, neighbors get nothing, Ability looks like a lie. Explainer still says “On HP loss or Defeat: I die” which is the live Flow.

**What the player sees:** Chip Martyr, Martyr dies, neighbors’ HP jumps by a number that must match the plate they just saw.

---

## 7. Oligarch — Wealth Tax without Freeze

**Pitch:** "When I Enter, swap 2 Items for a higher Rarity. You may only Use your highest-Rarity items." Grey unplayable + Oligarch badge. Dynamic: if the only Rares are not click-Uses (Revival Potion) or Use-Keep already used (Breastplate), Uncommons ungrey with a hotbar animation.

**Restate:** On Enter, pick up to 2 items, Merchant-upgrade each (same as today). While she lives, you may only click-Use items whose rarity matches the highest rarity among items you **can currently Use**. Spent Keep Rares and non-click Rares do not lock the bar. Grey + Oligarch badge on locked cards. When the lock drops a rank, those cards ungrey with a hotbar animation. Freeze tax is gone.

**Where it happens:** Enter — picker, blocks Spin until done. Lock — continuous while she lives, rechecked after each Use.

**Which existing cards this touches:**
- Merchant upgrade ladder (Curse→Common→Uncommon→Rare).
- Revival Potion — Rare, not a click-Use during the fight.
- Breastplate / other Use-Keep — after Use, spent Keep should stop counting.
- Frozen (Crystal Warden) — unusable Rare should not lock Uncommons.
- Curses — usually not “Use.”
- Echo — Use of a copy.
- Silence / Bag of Holding.
- Two Oligarchs.
- Tokens / Shards rarity vs printed Rare.

**Generous (for the player):** Lock uses only **currently clickable** Uses. Revival Potion, spent Keep, Frozen, and grey cards do not count. After the last clickable Rare is spent, Uncommons animate on. Enter swap stays.

**Stingy:** Highest rarity **in the hand** including Revival Potion and unused Keep, so a Revival Potion forever locks you to Rare even if you cannot click it. Freeze leftover from the old tax still applies.

**Ways it can fail:** Revival Potion keeps Uncommons grey forever. Breastplate Keep still counting as a live Rare. No animation so the bar looks broken. Lock survives Oligarch’s death. Enter swap still Frozen from old code.

**What the player sees:** Grey Uncommons with an Oligarch badge. Use the Rare. Badge lifts, Uncommons clickable.

**If we skip:** Live Wealth Tax still Freezes lower rarity on Spin and does not unlock mid-fight.

**If we take the strongest reading (against the player):** Any Rare in hand, clickable or not, locks everything else until she dies.

---

## Questions for Nathan

1. Crystal Warden: after it dies, can you still click Frozen items into shards?
2. Crystal Warden: click **any** Frozen item, or only ones this Warden Frozen?
3. Fungal Colony: Poison death is a **Polymorph transform** (seat stays, not a Defeat) or a **Defeat** then the seat becomes a Colony?
4. Fungal Colony: copy the **printed** Colony (6 HP / 3 Attack) or the **living Colony’s current** HP / Attack / poison (Polymorph)?
5. Fairweather: Heal (and grow) on **every Spin while she lives**, or only when you **Spin onto her**?
6. Powder Keg: Lose 1 HP on **every Spin while he lives**, or only when you **Spin onto him**?
7. Powder Keg extra Attacks while facing: **Take = 1 combat swing + 2 death swings (3)**; Hex / Poison / Boot while facing = **only the 2 death swings**?
8. Martyr: neighbors gain HP from the plate **before** the killing loss, or **after**?
9. Wealth Tax: highest rarity among **currently clickable Uses** (Revival Potion / spent Keep / Frozen Rare do not lock), or highest rarity **sitting in the hand**?
10. Wealth Tax lock: while Oligarch is **alive anywhere**, or only while you are **facing her**?

**Self-audit:** restated as what the player does · named Polymorph, Hex, Take, Hornet, Wick, Freeze Ray, Revival Potion, Breastplate · both readings · questions would change the code · not implementing this turn
