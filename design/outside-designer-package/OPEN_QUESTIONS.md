# Open questions, unfinished work, known soft spots

Short list for the outside designer. Not a full bug database. Prefer verifying against current `playtest/latest` before treating any line as still true.

---

## Unfinished / non-live catalog rows

From `data/catalog.json` at export time (see also `ITEMS.md` / `MONSTERS.md` Non-live sections):

**Items**

| Id | Status | Note |
|---|---|---|
| `smoke_bomb` | todo | Still referenced in older starter rulings and some code paths; Adventure opening six may skip it |
| `healing_potion` | todo | Display name “Revival Potion”; code `_try_potion` still implements Heal 3 on lethal |
| `danger_magnet` | hold | Spin steering |
| `dagger`, `helmet_hidden`, `bandana`, `caltrops` | retired | |

**Monsters**

| Id | Status | Note |
|---|---|---|
| `hornet_swarm`, `mimic`, `gargoyle`, `plague_doctor`, `phoenix` | todo | Several still appear in runtime / art / balance focus lists — status vs runtime mismatch worth auditing |
| `basilisk` | hold | Gaze |
| `three_seeker`, `triclops` | retired | |

**Runtime vs status:** `data/runtime.json` still lists ids such as `smoke_bomb`, `healing_potion`, `hornet_swarm`, `mimic`, `gargoyle`, `plague_doctor`. Catalog `status` and runtime inclusion can disagree — call this out with evidence.

---

## Art / presentation gaps

- `tithe_lantern` (Grandpa’s Lantern) and `fairy_in_a_bottle`: `flags.art: false` / missing registry notes in `docs/catalog-audit/REPORT.md`  
- Nib portrait still shares goblin frames (`design/ART-TODO.md`)  
- Orphan PNGs on disk listed in catalog-audit (low severity)  
- Biome splash / title art quality has drawn Nathan notes in repot threads (hi-res AI look) — art, not rules  

---

## Systems still soft

- **Carry-3 UI:** logic shipped; `DEV_FALLBACK_EMPTY_SELECTION` still true — over-cap without a pick carries nothing  
- **Catalog `ops` coverage:** many live items rely on `main.gd` specials with empty or partial ops  
- **Offline sim** (`playtest/balance/`): large unsupported-ops list; neighbor/wheel systems out of scope  
- **Challenge vs Adventure:** two historical loops; friends play Adventure/campaign  

---

## Design / balance questions already implied by data

These are prompts for the outside report, not answered here:

1. Are Defeat checks (Boot / Sledge / Measuring Tape / Orb / Tesla) creating binary “bring the key or skip”) loops?  
2. Does full Block make too many Tough seats free under one-encounter-then-gone?  
3. Is Grandpa’s Lantern (Defeat 3) warping Verdant-origin runs and true-ending routing too hard?  
4. Pool 1 teaching set vs later Cheese density — does the climb match `monster-shorthand` intent?  
5. Items with Keep + scaling (Lantern heal, Grief Jar, Spiked Flail, Knucklers) — intentional snowball or accidental dominant?  
6. Multi-swing / pierce suite (Hornet, Harpy, Shark, Dragon, Amalgam) vs single-swing tanks — is the difficulty cliff readable?  
7. Cabinet credits **pool**, not find-biome — do players understand that?  
8. Smoke Bomb / Revival Potion `todo` status vs player expectation of “always in the kit.”  

---

## Sheet-era contradictions (re-verify)

Listed in `catalog.contradictions` — several may already be fixed in Ability text. Re-check before citing:

- Dragon pierce vs old double-trigger special_function  
- Healing Potion Heal 3 vs set HP 4  
- Knucklers / Spiked Flail defined-column leftovers  
- Wraith “Captain” wording  

---

## Playtest inbox

Open GitHub issues labeled `playtest` should be listed by the local agent each chat. As of package authoring, the open set can be sparse or include telemetry test notes (e.g. off-ramp rating stubs). Prefer live `gh issue list --label playtest` over this paragraph.

Prior balance signals: `playtest/balance/outliers.md` (Nov 2026 Monte Carlo).

---

## Idea bank overlap

`design/idea-bank/BANK.md` has ~100 ideas. Many names later shipped as real cards (Mirror Shard, Echo Bell, Quiet Bell, Counting Beads, …). When proposing 20+ new cards, **diff against the live roster and the idea bank** so you do not resubmit something already in `catalog.json`.
