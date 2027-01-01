# Cutscene + tutorial inventory (playtest/latest)

## Cutscenes / story moments seeded in the editor

| Scene id | Title | Status | Source files |
|---|---|---|---|
| intro | Opening storybook | Existing | `scripts/cabin/cutscene_player.gd`, `data/player-copy.json` |
| road-frame | Road frame (tutorial walk) | Existing | `scripts/cabin/road_frame.gd` |
| arrive | Arrive splash | Existing | `cutscene_player.gd` kind=arrive |
| tutorial | In-game tutorial (Nib rails) | Existing | `tutorial_guide.gd`, `main.gd`, `player-copy.json` tutorial.line.* |
| keyring | Key ring | Existing | `cutscene_player.gd` kind=keyring |
| will-reveal | Grandpa's Will reveal | Existing | `scripts/ui/will_reveal_card.gd` |
| biome-* | Biome splashes (5) | Existing | `scripts/ui/biome_splash.gd` |
| portal-unlock | Legacy lever / portal unlock | Legacy | `scripts/cabin/board_sequences.gd` |
| lantern-quest-live | Lantern quest (live one-panel) | Existing | `cutscene_player.gd` kind=lantern_quest |
| lantern-storybook | Grandpa's Lantern storybook | Draft | pitches seed + `nib.cabin.tithe.*` |
| tithe-throw | Tithe throw ending | Legacy | `cutscene_player.gd` kind=tithe_throw |
| finale-draft | Finale (give the light back) | Draft | pitches seed |
| ending-collection | Full-collection ending | Existing | `cutscene_player.gd` kind=ending |
| victory | Victory / off-ramp | Existing | `playtest_victory.gd`, `campaign_shell.gd` |
| gazette-letters | Workbench Gazette / letters | Existing | `gazette_card.gd`, `data/lore.json` |

## Tutorial tracks

| Track | Spoken | auto_spin | Rows | Beats | Source |
|---|---:|---:|---:|---:|---|
| Current (Slice 4 guided) | 66 | 4 | 70 | 51 | `playtest/latest` after PR #1045 (`082d43c76`); `data/player-copy.json` |
| Original long (pre-Slice 4) | 98 | 4 | 102 | 54 | git `0c3f528c2^` (`c9b832369`) `data/player-copy.json` |
| Pop-in (dev-only) | 46 | 4 | 50 | 40 | `tutorial_guide.gd` `popin_beats()`; `_start_tutorial_popin` / Ctrl+Shift+F9 |
| Proposed short (draft) | 0 | 0 | 0 | 0 | Empty — import JSON (`trackId` + `beats`) to fill |

Notes:
- Nathan's "~105 spoken" for the long track is the pre-cut desk count; recoverable non-blank rows are **98 spoken + 4 auto_spin**.
- Pause-menu **Short tutorial** (`short_mode` + cut at B28) is a separate runtime path, not one of these four tracks.
- Each beat has a `teaches` field for track-to-track diffs.

## Could not fully inventory

- Every single Nib cabin one-liner / tip that is not a cutscene or tutorial beat (too many ad-hoc keys; Gazette letters 2–3 are summarized rather than full lore bodies).
- Exact art plate dimensions for every biome splash composite beyond the mock framing.
