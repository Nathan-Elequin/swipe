# Cabin cheat codes (SPI-8)

Tester combination box on the cabin **Mountain Model** (hover: Grandfather's lockbox). Public itch build; new players can open it but will not know the codes (five digits, not written down in the repo).

Table: `scripts/cabin/cheat_codes.gd` (must stay outside `scripts/dev/*` — that folder is export-excluded)  
UI: `scripts/cabin/cheat_code_modal.gd`  
Copy keys: `cabin.dev.*` in `data/player-copy.json`

## Safety

- Before the **first** mutating cheat of a session, the current campaign save is copied to `user://campaign_save_cheat_backup.json`.
- Later cheats keep that one backup.
- The `restore_backup` code restores it.
- The `invincible_toggle` code is session-only (not saved).

## Codes

Every code is **five digits** (Nathan, 2026-12-20). The repo is public, so the codes are not
written here or in the game: the table keeps only each code's SHA-256, and Nathan holds the
list of codes. To change a code, hash the new five digits (`"12345".sha256_text()` in Godot,
`hashlib.sha256(b"12345").hexdigest()` in Python) and put it in that row's `sha`.

| Id | What it sets / does |
|----|---------------------|
| fresh | Brand-new campaign state + cabin `clear_to_fresh_save` (tutorial as new player). |
| restore_backup | Restores the pre-cheat backup. |
| verdant_clear | Verdant cabinet full; Crystal lever ready; land cabin. |
| crystal_clear | Verdant+Crystal full; Crystal startable; Ashen lever ready. |
| abyss_clear_normal | All prior biomes + Abyss clear recorded without lantern throw. |
| lever_crystal | Prior state then existing Crystal lever portal cutscene. |
| lever_ashen | Same for Ashen. |
| lever_cinder | Same for Cinder. |
| cinder_four | Cinder cabinet 4/5 (Abyss not startable). |
| cinder_five_ceremony | Cinder 5/5; queues Tithe ceremony (fires on cabin load / immediately). |
| invincible_toggle | Toggle session HP floor of 1. |
| legacy_migration | Synthetic old `shortcuts[]` save → run migration; toast + detail string. |
| win_fight | **Skipped**: no clean instant-win fight/room entry without rewriting combat. |
| true_ending | Verdant-origin Abyss clear holding Tithe Lantern → existing throw ending. |
| everything | All cabinets, levers/portals, biomes startable, lantern owned, Abyss cleared. |

Self-tests apply effects by id (`CheatCodes.apply_id`), never by code.

## Not implemented

- **win_fight**: Instant win current fight / clear dungeon. Combat win paths are tied to wheel empty, loot, draft, and leave sequences; there is no safe existing one-shot entry. Skipped rather than inventing a parallel path.

## Headless check

```bash
godot --headless --path . --script res://scripts/dev/cheat_codes_selftest.gd
```

Wired into `tools/qa/run_tip_smoke.sh`.
