# Paper Fight — B.R.I.C.K. (Not In My House)

**Pitch (Nathan’s words):** Tier 2, 7 HP / 4 ATK. Name B.R.I.C.K. Call name Not In My House. Ability: While I am in the Dungeon, no Monsters may enter. If he is in the dungeon during initial setup, the dungeon is still set up as normal (all 6 starting monsters have no effect). If he is in the dungeon when a slice is emptied and WOULD be filled from the dungeon deck, instead behave exactly as if the dungeon deck was empty (close the slice, wheel gets smaller). The moment he is Defeated, ALL empty slices should be filled by available dungeon deck cards until it is back up to 6 monsters (or the deck is empty), filling clockwise from the position he was in by opening slices (reverse of the close animation).

**Restate (what the player does):** They never click this card. They Spin and fight him like anyone else. While he is alive on the wheel, killing (or otherwise emptying) another seat does not pull the next monster from the dungeon deck. That pie slice closes and the wheel has one fewer seat, even if the deck still has cards. When they Defeat B.R.I.C.K., the wheel grows back: new slices open, clockwise from where he sat, and the deck fills them until there are six living monsters or the deck runs out. Opening setup still seats all six, including him and whoever else is dealt with him.

**Where it happens in a round:** Passive, the whole time he is a living monster on the wheel — ready, fighting, after a kill, after Catapult leaves a hole. Not used up (he is a monster). No extra click. The lock is live presence, not a number that copies once. The reopen-to-six is specified as happening the moment he is Defeated.

---

**Which existing cards this touches:**

- **Empty dungeon deck (already live)** — this is the behavior we reuse while he is alive: `_challenge_refill_or_collapse` already closes a slice when `challenge_deck` is empty (`collapse_slice` then `wheel.remove_at`). The new rule is: if a living B.R.I.C.K. is on the wheel, take that same close path even when the deck still has cards. Do not `pop_front`. The deck count / peek stay honest.
- **Opening deal (`_challenge_seat_dungeon`)** — seats six with `_seat_opener`, not hole-fill. Hooking only hole-fill / collapse matches “setup is normal.” Do not let his lock fire during that loop.
- **Phoenix / Phoenix Egg** — Phoenix Defeated before it Attacks puts an Egg on top of the dungeon deck (SP-21). Challenge/Adventure then hole-fill that Egg. While B.R.I.C.K. is alive, that hole would close instead, and the Egg stays on top until he dies (then it is first in the burst). Mill has no hole-fill and installs the Egg into the vacated Phoenix seat (`_install_laid_egg`). That is a monster arriving without a deck draw.
- **Kobold Trapper / Bear Trap** — Trapper pushes Bear Trap onto the top of the deck. Same as Egg: the token cannot sit down while the lock is on; it waits on the deck.
- **Catapult** — Ejects the facing monster onto the deck, leaves a hole, then hole-fill. If you Catapult someone else while B.R.I.C.K. is up: that hole collapses; the ejected monster waits in the deck. If you Catapult B.R.I.C.K. himself: he is no longer on the wheel, so the lock’s “while I am in the Dungeon” sentence is off, but the How-it-works burst-to-six is written only for Defeat.
- **Polymorph** — Replaces the facing monster in place (a different monster sits down without a hole). That is entering. If you Polymorph B.R.I.C.K., he is gone without Defeat.
- **Quiet Bell** — Silence turns most wheel abilities off. This lock is written as presence (“while I am in the Dungeon”), which can be read as still on while silenced.
- **Mimic** — Gift still fires on the hole before fill/collapse (`_fill_challenge_hole`). Closing under B.R.I.C.K. must not skip that gift.
- **Loot pick after a hole fill** — A mill monster arriving from the deck opens pick-2 loot. Tokens skip loot. Burst-to-six is several delayed hole-fills. Each arriver would normally open loot, which is several drafts in a row after one kill.
- **Speed Demon / other On Enter** — `_seat_opener` still runs on burst arrivals. Enter effects fire when they finally sit, not when they were blocked.
- **Leech League** — already runs after a seated arriver (`_maybe_leech_takeovers` in refill). Burst must not skip it or run it on a shrinking wheel in the wrong order.
- **Commander / Wick / neighbor math** — Closing slices changes who is next door. His lock does not change their rules; the wheel size change does. Burst-to-six changes neighbors again.
- **Hornet, Queen, Dragon, Goblin, Slime, Wraith** — no extra rule vs him except they can be the cards waiting in the deck that cannot sit down, then sit in the burst.
- **Flying Saucer / Flee / Sandbag / Petty King** — Flee leaves him on the wheel and spins. The lock stays. Those cards do not empty a slice.
- **Ogre / Death Bell / neighbor kills** — extra seats emptying while he is alive should each collapse, same as a normal kill.
- **Undo** — hole fill and collapse are already in the undo snapshot. A Defeat that opens up to five new seats plus loot drafts is a long undo unit.
- **Tutorial / Developer Test** — he should not be in How to Play. A one-seat test wheel with him: kill the other five (if any), wheel shrinks to him, then burst.
- **Two copies** — “While I am in the Dungeon” means any living copy. Defeating one while another is still up should not reopen. Burst only when no living B.R.I.C.K. remains (unless silence says otherwise).
- **A second B.R.I.C.K. in the burst** — the deck can deal him as one of the reopened seats. If the lock turns on the moment he sits, the rest of the burst would stop short of six.

**Generous reading:** The lock is only “no draws into empty seats from the dungeon deck.” In-place swaps (Phoenix Egg mill install, Polymorph) still happen. Quiet Bell turns the lock off. After he is Defeated, fill his own hole first, then open new slices clockwise until six, and each real mill arriver still gets loot. A second B.R.I.C.K. drawn in that burst does not stop the rest of that burst. Catapult on him ends the lock but does not reopen already-closed slices (only Defeat does the flood).

**Stingy reading:** Nothing named a monster may sit down while he is a living unsilenced copy, including Egg-in-the-same-seat and Polymorph. Silence does not help. His own Defeat closes his slice too; only brand-new slices open clockwise. Burst arrivals skip loot (they are a catch-up, not new hole-fills). If a second B.R.I.C.K. sits during the burst, stop immediately.

**Ways it can fail (crash, stuck game, card text that does not match the hit):**
- Hooking the lock in `_seat_opener` would also block the opening six, which you already said must not happen.
- Treating the deck as actually empty (clearing or hiding count) would eat Phoenix Eggs / Bear Traps / Catapult victims and lie on the crate.
- No reverse of `collapse_slice` exists yet (`boss_wheel.gd` only closes). A burst that `set_slices` to a longer wheel in one frame will pop seats open with no “create slice” motion.
- Burst loot: five pick-2s after one kill can stall in `_challenge_offer_pick`, fight input lock, or undo.
- Catapult / Polymorph B.R.I.C.K. after the wheel already shrank: if only Defeat reopens to six, you can be stuck on a 2–3 seat wheel with a full deck for the rest of the dungeon.
- Two copies + burst drawing a second copy: wheel stuck at 4 forever while the crate still shows cards (text says no monsters may enter).
- Adventure vs Challenge both hole-fill from `challenge_deck`. Missing Adventure would make the card a lie in one mode.
- Neighbor kills (Ogre) while he is alive: those paths sometimes `remove_at` without going through `_fill_challenge_hole`. If we only patch one function, some seats vanish and some still fill.
- `_challenge_resolve_holes` retries a hole if it is still a hole. Collapse removes the index. Burst insert changes every later index. Easy off-by-one / double-fill.

**What the player sees:** While he is up, a kill closes a wedge and the crate still shows leftover cards. That is the whole joke. When he dies, wedges open clockwise from his seat and new portraits land, up to six. If loot still happens, they then pick items for each new mill monster, one after another. Shift should say the close-while-alive and the reopen-on-Defeat, not only the flavor sentence.

**If we skip this:** Nothing else locks the dungeon deck. Empty-deck close is the weaker version (only when the crate is actually empty). Phoenix Egg / Bear Trap are the only “something new sits down” cards, and they still enter.

**If we take the strongest reading:** He is a 7/4 wall. You shrink the wheel on purpose, then killing him dumps up to five new monsters plus their loot in one beat. That can refill a dying dungeon or bury you. Strong, but it is the card. The scary part is not the 4 Attack; it is the flood and the loot.

**How this would be implemented (after answers, not this turn):**
1. Helper: living B.R.I.C.K. on the wheel (and silence, once you pick it).
2. In `_challenge_refill_or_collapse` only (plus any sibling kill paths that skip it: Ogre, mill, neighbor slay): if the helper is true, run the existing empty-deck collapse branch and do not pop the deck.
3. Do not touch `_challenge_seat_dungeon` / `_seat_opener` for the lock.
4. On Defeat of the last living copy: instead of collapse, a new “expand until 6 or deck empty” that inserts at clockwise indices starting from his seat, reverse-tweens `collapse_slice`, `_seat_opener` each arriver, then existing loot-skip-for-token rules if loot is on.
5. `boss_wheel.gd`: add expand (collapse 1 → 0 after the array already has the extra seat), do not fake it by stretching art.
6. Leave Phoenix mill-install, Polymorph, and Catapult-on-him as the answers below, not as guesses.

**Questions for Nathan:**
1. Phoenix Egg sitting in the Phoenix’s own seat (mill install), and Polymorph rewriting a seat: are those “entering,” or is the lock only dungeon-deck hole-fill?
2. When he is Defeated: fill his own hole first, then open extra slices clockwise until six — or close his slice too and only open new slices clockwise from where he was?
3. Each monster that sits in that reopen: normal loot pick, or no loot for the burst?
4. Quiet Bell: silence turns this off, or the lock stays while he is still on the wheel?
5. If he leaves without Defeat (Catapult, Polymorph): do already-closed slices reopen to six the same way, or only a real Defeat does the flood?
6. If a second B.R.I.C.K. is one of the burst draws: finish this burst to six, then his lock applies after — or stop the moment he sits?

**Self-audit:** restated as what the player does · named empty-deck / Phoenix / Catapult / loot / Quiet Bell · both readings · questions would change the code · not implementing this turn
