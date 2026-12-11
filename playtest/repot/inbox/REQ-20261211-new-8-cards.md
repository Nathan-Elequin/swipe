---
id: REQ-20261211-new-8-cards
status: open
priority: high
branch: cursor/new-8-cards-phase2-fx-55bd
pr: 627
created: 2026-12-11T17:45:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Minotaur / Snitch / Lurker on the wheel and Cleaver / Crowbar / Fan Knives / Abacus / Exhaustion in hand (Roster / Play Latest / cheat as needed). Real-player godot-mcp playthrough only — no dev hooks, forced poses, or scripted injects.
---

# New-8 Phase 2 — ability SFX/cut-ins + tailored item animations

Phase 2 production polish on top of NB3 art/SFX (PR #626 / `60964dfd`). Wires Minotaur / Snitch / Lurker ability feedback and tailored Cleaver / Crowbar / Fan Knives / Abacus / Exhaustion animations. Cloud cannot F5 — Cherry shoots these after sync.

## What to verify

### Monsters
- **Minotaur** — on a full Block of any attack: ability SFX + slash cut-in + Attack-up pulse on each living Minotaur.
- **Snitch** — when Snitch Attacks: ability SFX + slash cut-in + Attack-up pulse on each neighbor that gains Attack.
- **Lurker** — Move → Exhaustion: violet-ash drop-in + fatigue shudder + Echo-style fly-in into hand; On Spin with Exhaustion in hand: crisp HP + Attack pulses (and slash) on each Lurker.

### Items
- **Cleaver** — heavy chop on the enemy; when they survive and HP is set to match, energy arc from enemy HP → player HP + hub settle pop.
- **Crowbar** — snappy pry strike; on Defeat → Draw 1: gold pry-spark at the fallen enemy + card fly-in into hand (distinct from a non-lethal hit).
- **Fan Knives** — sequential 3-knife volley: spinning knife streak to each pick in click order (~0.09–0.12s stagger) + hit spark on arrival.
- **Abacus** — any other item use while Abacus is in hand: tiny bead-clack pulse on the Abacus card; on Abacus use: ice-blue `block_forge` burst scaled by Block gained (1–5).
- **Exhaustion** — on Lurker gain: drop-in + fatigue; on click: crimson HP-drain flash + Moves pip spark + Keep bounce-back into slot.

### Hard rules (pass/fail)
- Wheel never moves or resizes; 1.56s cubic in-out spin untouched.
- No `Engine.time_scale` writes from these beats.
- Reduce Motion: flashes/rings only — no long flights or multi-step volleys.
- No player-facing `Tier` / `ATK` labels.
- Item icons load from `assets/dungeon/items/<id>.png`; item use SFX via `_announce_item_use` → `_sfx_item_use`.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Minotaur on wheel; fully Block its Attack | Minotaur slash cut-in and/or Attack pip pulse | 01-minotaur-block-buff.png |
| 02 | fight | Snitch Attacks with a living neighbor | Snitch slash + neighbor Attack pip pulse | 02-snitch-neighbor-buff.png |
| 03 | fight | Lurker on wheel; player Moves once | Exhaustion card fly-in / violet drop into hand | 03-lurker-exhaustion-gain.png |
| 04 | fight | Cleaver use vs living enemy that survives | chop beat; if HP sets, mirror arc / hub HP settle | 04-cleaver-chop-mirror.png |
| 05 | fight | Crowbar Defeats facing enemy | gold pry-spark + drawn card fly-in | 05-crowbar-defeat-draw.png |
| 06 | fight | Fan Knives pick 3 living seats | sequential knife streaks in click order | 06-fan-knives-volley.png |
| 07 | fight | Abacus in hand; use another item, then Abacus | bead-clack on cycle; ice block_forge on use | 07-abacus-bead-forge.png |
| 08 | fight | Exhaustion in hand; click it | crimson HP flash + Moves spark + Keep bounce | 08-exhaustion-use-keep.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request done from cloud.
- Prefer a real playthrough path; do not use forced pose / inject helpers.

## Outbox path

`playtest/repot/outbox/REQ-20261211-new-8-cards/`
