# Paper Fight — The Boulder

Answered 2026-12-17. Implemented same chat on `cursor/big-boulder-4cb5`.
Display name locked later as **The Boulder** (id stays `big_boulder`).

**Pitch (Nathan’s words):** On Spin, Attack 7 to the highest HP Enemy and Discard this. Sky-drop from the board (not the hotbar). Pool 3 Uncommon, additive.

**Answers locked:**
1. **Click** — Passive / unclickable (`ops.kind = passive`, same gate as Pacemaker). Auto-plays only on Spin.
2. **0 living enemies** — Keep in hand (do not Discard). Same idea as Boomerang with no target.
3. **2+ copies** — Fire sequentially in hotbar order; re-pick highest living HP after each lands (ties random).
4. **Facing dies before Oligarch** — Skip `_apply_oligarch_on_spin()` (Wealth Tax) for the rest of that Spin.
5. **Pool** — Additive in Pool 3 Tier 2 beside Wrecking Ball / Cleaver / Chakram.

**Hook:** After `_apply_boomerang_on_spin()`, before `_apply_oligarch_on_spin()`.

**Attack path:** `_deal_atk_at(target, 7)` so Prism, Bodyguard, Needleback, Goblin, Lich, Undo freeze, and deferred Bounty credit all apply.

**Art:** `flags.art = false`. No placeholder PNG. Pixel wires `big_boulder.png` + rubble + SFX before merge. FX helpers prefer those stems when present.

**Do not:** Merge until Pixel art is wired and CI is green.
