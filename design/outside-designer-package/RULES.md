# Rules — distilled from code (with doc mismatches called out)

**Ground truth order:** `scripts/*.gd` → Saved fields in `data/catalog.json` / `data/content-board.json` → this file → older design markdown.

When Ability text, Flow, Notes, and code disagree, say so. Do not invent a fourth reading.

---

## Player vitals

| Rule | Value | Source |
|---|---|---|
| Starting HP | 6 | `catalog.json` → `player.hp_start` |
| Max HP | 6 | `player.hp_max` |
| Block on new Spin | resets to 0 | named var `blk` / combat flow |
| Resolve hit | `max(0, enemy_atk − blk)` | ruling `blk_floor`; `main.gd` resolve |

---

## Campaign shell

File: `scripts/campaign_shell.gd` + `data/campaign.json`.

| Rule | Value |
|---|---|
| Cabinet quota | **5** unique banked items per biome pool |
| Starter mix | `[3, 2, 1]` → six opening items (tiers 1/2/3 counts) |
| Wheel / reserve | **6** / **4** |
| Rerolls | +1 per delve start, +1 per owned map piece |
| Card pool → biome | pool `1`→`b1` … `5`→`b5` |
| Bank storage | `state.banked[item_id] = pool_id_string` |
| Push gate | next biome portal unlocked (lever / map piece), else Nib block |
| Endless Push | always allowed while Endless run active |
| Deadlies | unique inside one run (`seen_deadly`); Endless clears that list each 5-floor loop |

**Bank vs lever:** `bank()` only adds uniques. Opening the next portal / Endless is `open_portal()` on lever pull (`stamp_map_piece`). Push-block home banks without stamping map pieces.

---

## Opening hand & Grandpa’s Lantern

| Rule | Source |
|---|---|
| Adventure opening six from mix | `main._campaign_grant_starter_six`, `CampaignShell.starter_tiers` |
| Lantern id | `tithe_lantern` |
| Ability | Defeat any three units (`ops.kind: tithe_lantern`, `n: 3`) |
| Grant into opening six | Only Verdant origin (`biome_index == 0`), owned, not Endless |
| Never a 7th card | `opening_random_starter_count` shrinks random draws by 1 when granted |
| Mudroom lit flag | bring vs leave home; ownership permanent |

---

## Draft / door

| Topic | Live Adventure | Older catalog language |
|---|---|---|
| Choice | Take relic (seat owner + gain item) or Refuse/Pass | `draft.choice: add_monster / bribe_monster` still in catalog |
| UI | `draft_gate.gd` send / refuse | Bribe buttons still exist in `main.gd` for classic / edge modes |
| Tier odds (sheet) | `0.4 / 0.35 / 0.25` for tiers 1/2/3 | Campaign deals also pre-seed `next_run.deals` per biome |

**Mismatch:** treat Adventure Take/Pass + campaign deals as primary for balance analysis. Note bribe if you inspect Challenge / legacy paths.

---

## Combat phases (simplified)

From `catalog.combat_flow` and `main._resolve_then_continue`:

1. Spin → on-spin variables / specials  
2. Player item uses  
3. Done  
4. If defeated / HP≤0 → remove slice (skip Attack)  
5. Else apply Attack packet(s) with Block  
6. Death checks / potion  
7. Owner leaves even if you only survived the hit (**one encounter then gone** — ruling `one_encounter_then_gone`)

**Design consequence:** a single-swing monster you can fully Block is “free” for that exchange if you never need to kill them with Attack. Real pressure is pierce, multi-swing, scaling ATK, hand taxes, and fights where Block cannot be assembled.

---

## Keywords (player-facing definitions)

See `data/keyword-defs.json` and `catalog.keywords`. Important combat words:

- **Attack** — HP loss from a strike; other HP loss may not count as Attack (Goblin).  
- **Block** — reduces Attack damage this fight until spent by swings.  
- **Defeat** — remove without the ATK-to-0 path.  
- **Keep** — item stays after use.  
- **Neighbor / Across / Flee / Spin / Move / Poison / Petrify / Decay / Gaze / Hex / Toll / Curse / Shroud / Eject** — as defined in keyword-defs; confirm edge cases in `main.gd`.

---

## Item ops vs code

`catalog` `ops` is a partial machine encoding. `main.gd` also has a large hardcoded specials table (search near the top for item id → kind maps, and `MONSTER_SPECIAL`-style dictionaries).

Examples where catalog `ops` is empty but the card works in code:

- `fangs`, `healing_potion` / Revival Potion, several chaos utilities  
- Monster specials almost never use `ops` (empty on live monsters); behavior is Ability + `main.gd`

When proposing new cards, match the **schema fields** used by live rows (`id`, `name`, `tier`, `pool`, `ability`, `explainer`, `card_color` for items, `hp`/`atk` bases for monsters, `ops` when there is a clear kind, `status`, `mode_pool`, `count`, …) and describe code hooks in notes.

---

## Item type / color buckets (design)

`card_color` on items approximates Attack / Block / Defeat / Heal / Utility / chaos / egg / smoke. Pool placement rules (Cheese climb, teaching set) live in `.cursor/rules/monster-shorthand.mdc` — useful for proposing set mix, not shown to players.

---

## Carry-3

`scripts/carry_limit.gd`:

- `CARRY_MAX = 3`  
- Over cap at portal → must pick ≤3 uids  
- `DEV_FALLBACK_EMPTY_SELECTION = true` — if no picker selection, carry nothing (playable stopgap)

---

## Modes

- **Adventure / campaign** — biomes, cabinets, Bank/Push, lantern, Endless. Friends’ itch path.  
- **Challenge** — older draft/bribe / starter constants may still appear (`STARTER_ITEM_COUNT := 4` in `main.gd`). Call out which mode your analysis uses.

---

## Offline balance sim (not engine parity)

`tools/sim/` + `playtest/balance/`:

- Supports a subset of item ops  
- Models Goblin, Dragon pierce, Hornet double swing, Harpy, Shark simplifications  
- Ignores full wheel neighbors, many statuses, draft, true Adventure ladders  
- Outliers are **review candidates**, not auto-balance truth  

---

## Documented contradictions still listed in catalog

`catalog.contradictions` (sheet-era; verify each against current Ability + code before citing as live bugs):

- Dragon Ability pierce vs old “double first BLK/ATK” special_function  
- Healing Potion Heal-3 vs old set-HP-4 defined text (code path heals **3**)  
- Commander neighbor +2 (Ability/flow largely aligned now)  
- Knucklers / Spiked Flail old defined-column mismatches  
- Wraith “Captain” vs Commander naming  

---

## Animation / UX constants (non-balance but locked)

- Normal animation speed 0.675; Shift fast-forward 2.025 (`art-handoff` rules)  
- Crypt Classic art direction for new sprites  
- Do not invent player-facing UI copy in balance proposals without marking it as draft for Jam  

---

## Honest gaps in this RULES file

Could not fully restate without a full `main.gd` audit (35k+ lines):

- Exact death → which provisional items are lost vs kept  
- Every monster on-spin ordering vs item interrupt windows  
- Challenge mode starter composition vs Adventure six  
- Precise Bear Trap / Phoenix Egg / Toll / Decay stack interactions  

Flag these as “verify in code” in your report rather than guessing.
