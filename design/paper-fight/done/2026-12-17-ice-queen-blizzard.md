# Paper Fight — Ice Queen Blizzard

Locked by Nathan 2026-12-17 (including Bola correction). Implemented same day; no open questions.

**Pitch (Nathan’s words):** Ice Queen, Monster, Minion (tier 1), pool 2 Crystal Cavern, 7th unique Minion. HP 2 / Attack 5. Ability name Blizzard. Card text: "When you Spin me, I Petrify all of your Attack Items." Bola is Attack only when it would deal damage to her; if it would Defeat her, leave it alone.

**Restate (what the player does):** Spin (or Flee auto-spin) onto Ice Queen. Every Attack Item in the hotbar turns to stone until the next Spin. Bola stones only when its live telegraph says damage. Move / Grappling Hook / Damsel walks do not pay. Silence stops it.

**Where it happens in a round:** On-Spin after a real land facing her (same gate as Gargoyle / Juggernaut). Auto. Not used up. Numbers unchanged — items become Unplayable until `_clear_petrify` on the next Spin.

**Which existing cards this touches:**
- Gargoyle (petrify path, duration, VFX, hotbar flag)
- Bola (damage vs Defeat/Silence telegraph via `_bola_outcome`)
- Spiked Shield / Chakram (Attack side only via `_item_atk_score`)
- Da Boot / Marbles / Shrapnel Gun / poison/heal/block (not Attack Items)
- Basilisk (already-stoned items left alone)
- Quiet Bell (Silence stops Blizzard)
- Undo (hotbar snapshot restores petrified)

**Generous reading:** Bola always counts as Attack because it can deal damage.

**Stingy reading (locked):** Bola only when `_bola_outcome() == "damage"` at the moment Blizzard fires.

**Ways it can fail:**
- Petrifying Defeat items (Boot) — blocked by classifier
- Re-petrifying Basilisk stones — skipped via `_item_stoned`
- Firing on walks — gated by `_facing_can_act` / On-Spin only
- Saying "ATK" in player copy — Ability/explainer use "Attack"

**What the player sees:** Slash, then petrify beams to each Attack Item, stone creep, Unplayable until next Spin.

**If we skip this:** Gargoyle already petrifies one highest Attack Item.

**If we take the strongest reading:** Every Attack Item locks for a Spin — planning around Freeze / Silence / non-Attack tools.

**Questions for Nathan:** None — locked spec + Bola correction.

**Self-audit:** restated · named collisions · both readings · questions none · implemented after lock
