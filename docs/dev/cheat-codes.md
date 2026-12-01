# Cabin cheat codes (SPI-8)

Tester combination box on the cabin **Mountain Model** (hover: Grandfather's lockbox). Public itch build; new players can open it but will not know the codes.

Table: `scripts/cabin/cheat_codes.gd` (must stay outside `scripts/dev/*` — that folder is export-excluded)  
UI: `scripts/cabin/cheat_code_modal.gd`  
Copy keys: `cabin.dev.*` in `data/player-copy.json`

## Safety

- Before the **first** mutating cheat of a session, the current campaign save is copied to `user://campaign_save_cheat_backup.json`.
- Later cheats keep that one backup.
- Code **998** restores it.
- Code **600** is session-only (not saved).

## Codes

| Code | Id | What it sets / does |
|------|----|---------------------|
| 000 | fresh | Brand-new campaign state + cabin `clear_to_fresh_save` (tutorial as new player). |
| 998 | restore_backup | Restores the pre-cheat backup. |
| 111 | verdant_clear | Verdant cabinet full; Crystal lever ready; land cabin. |
| 222 | crystal_clear | Verdant+Crystal full; Crystal startable; Ashen lever ready. |
| 333 | abyss_clear_normal | All prior biomes + Abyss clear recorded without lantern throw. |
| 411 | lever_crystal | Prior state then existing Crystal lever portal cutscene. |
| 412 | lever_ashen | Same for Ashen. |
| 413 | lever_cinder | Same for Cinder. |
| 555 | cinder_four | Cinder cabinet 4/5 (Abyss not startable). |
| 556 | cinder_five_ceremony | Cinder 5/5; queues Tithe ceremony (fires on cabin load / immediately). |
| 600 | invincible_toggle | Toggle session HP floor of 1. |
| 601 | legacy_migration | Synthetic old `shortcuts[]` save → run migration; toast + detail string. |
| 700 | win_fight | **Skipped** — no clean instant-win fight/room entry without rewriting combat. |
| 777 | true_ending | Verdant-origin Abyss clear holding Tithe Lantern → existing throw ending. |
| 999 | everything | All cabinets, levers/portals, biomes startable, lantern owned, Abyss cleared. |

## Not implemented

- **700** — Instant win current fight / clear dungeon. Combat win paths are tied to wheel empty, loot, draft, and leave sequences; there is no safe existing one-shot entry. Skipped rather than inventing a parallel path.

## Headless check

```bash
godot --headless --path . --script res://scripts/dev/cheat_codes_selftest.gd
```

Wired into `tools/qa/run_tip_smoke.sh`.
