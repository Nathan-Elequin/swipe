# Cabin cheat codes (SPI-8)

Tester combination box on the cabin **Mountain Model** (hover: Grandfather's lockbox). Tester codes work in local F5 runs only. Public web builds disable them (Nathan, 2026-12-27); the lockbox remains available there for player reward codes.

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

## Handed-out codes (G14)

The same lockbox also takes codes Nathan hands out to one player, such as a winner. The
lockbox tries the tester codes above first, then this list.

- List: `data/handout-codes.json` (ships empty). Each row: `sha` (the code's SHA-256),
  `reward`, `card`, `note`. No code is ever written in the repo.
- Rule: `scripts/cabin/handout_codes.gd`. Self-test: `scripts/dev/handout_codes_selftest.gd`.
- Rewards today: `unlock_card` puts one item card in its area's cabinet, the same way
  taking it home does. The cabinet counts it, so it can fill a cabinet.
- The save remembers which codes it opened (`handout_codes_used`, fingerprints only).
  Typing the code again says the card was already in the cabinet.
- A code for a card that is not live yet (not made, on hold or retired) does nothing
  and the lockbox says the card is not built yet. The code stays unused and works once
  the card is live. Only item cards: monsters have no cabinet.

### Adding a code for a winner

1. Pick five digits. Write down privately who gets them.
2. Run `py tools/codes/add_handout_code.py 12345 <item id>` (add `--note "Dec winner"`
   if you like; the note is public, so no real names or emails).
   The tool refuses digits that are already a tester code or already handed out.
   `py tools/codes/add_handout_code.py --list` shows the rows.
3. Commit `data/handout-codes.json` and ship a build. Send the player the five digits.

## Headless check

```bash
godot --headless --path . --script res://scripts/dev/cheat_codes_selftest.gd
```

Wired into `tools/qa/run_tip_smoke.sh`.
