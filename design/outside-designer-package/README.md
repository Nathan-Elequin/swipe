# Spinheritance — outside designer package

**Audience:** an expert game designer / balance lead who has never seen this game.  
**Engine:** Godot **4.7.2**, GDScript. Friends play https://nathan-elequin.itch.io/spinheritance-playtest  
**Repo checkout Nathan uses on Cherry:** `C:\Users\Natha\Documents\boss-rush`  
**Authority:** live code under `scripts/` and live data under `data/` beat any design markdown, including this folder. Nathan’s newest Saved card text beats older Ability strings.

This folder is docs-only. It does not change the game. Past outputs from the outside Claude go in `output/`.

---

## What the game is

**Spinheritance** (working names in older docs: Boss Rush, Swipe) is a single-player, mouse-driven **shrinking-wheel dungeon roguelite**.

You are a greedy little thief. A door flashes bait. You **Take** the shiny; the owner appears furious and sits in a wheel seat. Fill the dungeon. **Spin** to fight for the pile. Spend stolen tools as **items** in your hand, or eat the hit. Alive is the only score that matters in a fight. Between biomes you **Bank** loot into trophy cabinets at home, or **Push** deeper while carrying at most three items.

Through-line (Jam / creative bible): *Steal the shiny. Survive who owned it.*

It is **not** Mega Man boss-weapon collecting. It is closer to a solitaire “hand of tools vs a ring of owners that closes as you win.”

---

## Player fantasy

- Impish thief, not a hero.
- **Nib** — fence / older cousin voice in the cabin and tutorial.
- **Owners** — monsters who speak in first person about *their* loot.
- Tone in: cute, greedy, cheeky, short. Tone out: grim chapel sermons, mill poetry, meme spam.

---

## Core loop (as the game actually plays)

Numbers below come from `data/campaign.json`, `data/catalog.json` `player`, and `scripts/campaign_shell.gd` / `scripts/main.gd`. Where the old spreadsheet language in `catalog.json` still says “bribe” or “4 starters + 4 draft,” the **campaign Adventure path** is what friends play.

### 1. Cabin hub

After intro / tutorial beats, you live in Grandpa’s cabin: rooms, trophy boards (one face per biome), mudroom loadout hooks, Grandpa’s map.

### 2. Pick a biome on Grandpa’s map

Five tip biomes, then Endless:

| Id | Name | Weak / Tough / Deadly mix (10 monsters dealt) |
|---|---|---|
| `b1` | Verdant Hollow | 6 / 3 / 1 |
| `b2` | Crystal Cavern | 5 / 3 / 2 |
| `b3` | Ashen Crypt | 5 / 3 / 2 |
| `b4` | Cinder Forge | 4 / 4 / 2 |
| `b5` | Shadow Abyss | 4 / 3 / 3 |
| `endless` | Endless | 1 / 7 / 2 (then later floors use Abyss-style mixes — see RULES) |

**Progression:** each biome has a trophy **cabinet**. Banking **5 unique items** whose catalog `pool` matches that biome’s pool unlocks the next dungeon via the board **lever** (not merely by banking). Map pieces / portals follow lever pulls. There is **no** “3 unique to start” gate (`start_gate_uniques: 0`).

Weak / Tough / Deadly are **design ranks** (tiers 1 / 2 / 3). Player-facing UI must never show the words Tier, ATK, Weak, Tough, or Deadly.

### 3. Opening loadout of six

Each delve grants **six** opening items from `starter_item_mix: [3, 2, 1]` — three Weak-tier, two Tough, one Deadly — drawn from unlocked mill pools (`campaign_shell.starter_tiers` / `main._campaign_grant_starter_six`).

**Grandpa’s Lantern** (`tithe_lantern`): grant-only meta item. Ability: *Defeat any three units*. Owned after the Tithe / Cinder ceremony path. It is inserted into the opening six **only** when you start from Verdant Hollow while you own it — never as a 7th card, never on Crystal+ / Endless starts (`should_grant_tithe_lantern_on_start`).

Older catalog rulings still mention “four starters including Smoke Bomb.” Smoke Bomb exists in data (`status: todo`) and classic Challenge code paths; the live Adventure opening six is the campaign mix above. Verify in code for the mode you analyze.

### 4. Draft at the door (Take / Pass)

Mystery gate (`scripts/draft_gate.gd`): silhouette + shiny relic. **Take** seats the matching owner on the wheel and puts the item in your hand. **Pass / Refuse** leaves it. Deck targets: **6 on the wheel**, **4 in reserve** (`campaign.deck`).

Neighbor geometry matters: left/right neighbors, Across, empty seats after defeats (slices collapse).

### 5. Combat — Spin, spend, Done

1. **Spin** lands on a random living owner.
2. Resolve on-spin specials.
3. Player uses **zero or more** items from the hotbar (many spend; some **Keep**).
4. Player confirms (**Done** / Take resolve).
5. If the owner is already at 0 HP or Defeated, skip their Attack. Else resolve Attack vs Block: `incoming = max(0, enemy_atk − blk)` (ruling `blk_floor`).
6. Multi-swing / pierce / on-item-hit specials apply per monster (Hornet, Harpy, Shark, Dragon, …).
7. Lethal → Healing Potion / Revival path if present (`_try_potion` heals 3 and discards the potion).
8. Surviving or defeating removes the slice; neighbors close up.
9. Repeat until you die or the wheel is empty.

**Kill** (ATK damage to 0 HP) and **Defeat** (Boot, Sledgehammer, Fangs, lantern picks, etc.) are different verbs. Goblin ignores Attack damage but can still be Defeated.

### 6. Extraction — Bank vs Push

On clear, **Rope Exit** (`scripts/cabin/rope_exit.gd`):

- **Leave / Climb (Bank)** — go home; haul banks into `campaign_save` `banked` (unique ids → pool string). Cabinets credit the item’s **pool**, not which delve you found it in.
- **Push** — go to the next biome in the same run if that portal is unlocked. If Push is blocked (cabinet under quota, or 5/5 but lever not pulled), Nib interrupts and can send you home with bank credit but **no** map-piece stamp (`push_needs_nib` / `push_block_key`).

**Carry-3:** between dungeons you may keep at most **3** items (`scripts/carry_limit.gd`). Over cap requires a bag pick; until UI is complete, a dev fallback may carry nothing.

### 7. Death

Dying ends the delve. You limp home. Empty-handed returns skip fake haul ceremonies. Exact penalty for provisional / unbanked finds: confirm in `main.gd` defeat / homecoming paths — banked cabinet uniques persist on the save; the run’s unbanked hand does not become cabinet progress.

### 8. Endless

After Shadow Abyss lever / board completion path, Endless unlocks. Endless mills **every** mapped pool from floor 1. Push is never Nib-gated in Endless. Deadlies stay unique inside a run (reset each Endless loop of five floors).

---

## Decision points (strategy as coded)

1. **Take vs Pass** at the door — greed vs seating a dangerous owner / shaping neighbors.
2. **Where to seat** (when placement applies) — neighbor auras (Commander, Bodyguard, Prism), Across lines (Longbow, Pocketwatch, Huntsman).
3. **Rerolls** — 1 base per delve + 1 per stamped map piece (`rerolls_per_delve`, `rerolls_per_map_piece`).
4. **Item spend order** — Block setup vs cheese Defeat vs Keep economy; multi-swing monsters punish “one Block then Done.”
5. **Bank vs Push** — secure cabinet progress vs deeper risk with Carry-3.
6. **Mudroom / lantern lit** — whether to bring Grandpa’s Lantern on a Verdant-origin run for the true-ending chain.
7. **Which uniques to chase** — cabinets want five uniques *per pool*; an item found in Verdant that is pool-4 still fills Cinder’s board.

Where decisions **collapse to obvious picks:** look for always-on cheese (Boot/Sledge/Fangs vs specific ATK/HP checks), full-Block trivialize vs single-swing tanks (offline sim notes this heavily), and lantern “Defeat three” as a run-warping grant. Use `playtest/balance/` as prior art, not gospel (sim coverage is partial).

---

## Design principles & locked decisions

Pulled from live docs / rules (not invented here):

- **Code + Saved catalog text win.** Chat may not restyle `author_lock` fields.
- **Paper Fight** before new gameplay rules (`design/paper-fight/RUBRIC.md`): restate clicks, collisions, generous vs stingy readings; ask Nathan only questions that change code.
- **One click, one verb, one live number** — idea-bank constraint (`design/idea-bank/BANK.md`): toys copy, invert, or tax a number the player can see.
- **Jam owns player-facing copy** (`data/player-copy.json`). Outside designers propose Ability text in Nathan’s voice for *new* cards; do not rewrite Jam UI strings.
- **Never show Tier / ATK / Weak·Tough·Deadly** in player-facing UI.
- **Unique art** — every card needs its own object sprite; no recolors-as-new (`unique-art.mdc`).
- **Pool placement quotas** — five pools; Cheese climb; keyword introduction caps; Goblin + Boot + Net teaching set in pool 1 (see `.cursor/rules/monster-shorthand.mdc`).
- **Playtest itch page** is the friends build; public `swipe` itch page is frozen unless Nathan says promote.

---

## Repo map (read these for ground truth)

| Path | Why |
|---|---|
| `data/catalog.json` | Items + monsters + keywords + rulings + player HP |
| `data/content-board.json` | Editor twin of catalog (Ability / Flow / Notes) |
| `data/campaign.json` | Biomes, mixes, cabinet quota 5, starter mix, deck 6+4 |
| `data/runtime.json` | Which ids the build expects live |
| `data/keyword-defs.json` | Keyword hover definitions |
| `data/player-copy.json` | UI / Nib / splash strings (Jam) |
| `data/lore.json` | Journal / letters / drawer |
| `scripts/main.gd` | Combat, items, monsters, draft, death — **largest source of truth** |
| `scripts/campaign_shell.gd` | Bank, Push, cabinets, lantern grant, Endless |
| `scripts/carry_limit.gd` | Carry-3 |
| `scripts/draft_gate.gd` | Take / Refuse door |
| `scripts/cabin/rope_exit.gd` | Extract UI Bank vs Push |
| `scripts/boss_wheel.gd` | Wheel seating / collapse |
| `scripts/dungeon_deck.gd` | Deck / reserve |
| `design/CREATIVE-BIBLE.md` | Fantasy / tone |
| `design/paper-fight/RUBRIC.md` | How new cards are reviewed |
| `design/idea-bank/BANK.md` | 100 prior ideas + live-verb constraint (**reuse; do not duplicate blindly**) |
| `playtest/balance/` | Offline Monte Carlo report, outliers, assumptions (**partial engine**) |
| `docs/catalog-audit/REPORT.md` | Art / registry gaps |
| `design/ART-TODO.md` | Leftover art notes |
| This folder `ITEMS.md` / `MONSTERS.md` / CSVs | Regenerated tables |

---

## Already in the repo (do not reinvent)

- **`design/idea-bank/`** — offline idea store + live verb list (Oct 2026). Build on it; mark which ideas already shipped.
- **`playtest/balance/`** — Monte Carlo duel/ladder signals (Nov 2026). Coverage ~29/67 item ops; treat outliers as review candidates.
- **`docs/catalog-audit/`** — consistency gaps (art registry, orphans).
- **`design/01_what_i_understand.md`** — early sheet reading; many numbers are **obsolete** vs campaign Adventure. Prefer campaign + code.

---

## Package contents

| File | Role |
|---|---|
| `README.md` | This briefing |
| `RULES.md` | Mechanics with file refs + doc/code mismatches |
| `ITEMS.md` / `items.csv` | Full item export |
| `MONSTERS.md` / `monsters.csv` | Full monster export |
| `OPEN_QUESTIONS.md` | Known holes, unfinished, bugs |
| `PROMPT.md` | One-shot prompt for outside Claude |
| `SETUP.md` | How Nathan runs Claude Code or claude.ai |
| `output/` | Where Claude writes reports (empty until run) |

Regenerate tables anytime:

```bash
python3 tools/outside_designer_export.py
```
