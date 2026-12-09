---
id: REQ-20261209-kept-previews
status: open
priority: high
branch: cursor/kept-previews-dec9-e762
base: playtest/latest
tip_sha: 65bbd612
created: 2026-12-09T18:15:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New (fresh save). REAL-PLAYER QA only — injected mouse/key via godot-mcp. No jump-to-screen hooks, no Art Preview room, no F12, no ArtPreviewFlags.
---

# Kept Dec 9 previews — permanent art on playtest/latest

Cloud ship promotes only Nathan’s kept Midjourney plates into permanent UI (no flags, no F12 room): I08 death plate, I11 campfire (pause + title Settings), I10 sack 9-slice, I07 sack interior backdrop, I06 rarity bursts on the draft-gate item reveal. Assets live under `assets/ui/mj_preview/{death,pause,panel,sack,rarity}/` with Nearest imports. Wheel must not move or resize; spin stays 1.56s cubic; no new player-facing copy; never show Tier / ATK / Weak·Tough·Deadly. Cloud cannot F5 — Cherry drains this inbox.

## What to verify

- Fresh save only. Reach each surface through the normal player path (no debug jump menus, no Give up for the death shot).
- Title → Settings: campfire backdrop behind the settings board; Esc/back hides the whole SettingsScreen (no leftover plate).
- Mid-run Esc pause: campfire behind the Veil; close pause — campfire gone with the menu.
- Draft gate / item reveal: soft copper/silver/gold burst behind the item card matching Common/Uncommon/Rare; pulse only; Take/Leave hit areas unchanged; hide_gate clears the burst.
- Rope-exit after a real run → sack peek: opaque fill + sack interior (1440×840 centered) behind cream panels; painted 9-slice panel; no trophy-board / cabin chrome leaking at the edges; Close hides every plate.
- Real in-fight death (HP to 0, not Give up): DefeatSpotlight shows painted `bg_death.png`; procedural Spotlight hidden while it shows; dismiss / limp home leaves no plate.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title Settings | fresh Brand New → title → Settings | campfire Backdrop; settings board readable; no Verdant splash | 01-title-settings.png |
| 02 | Esc pause | mid-run Esc | campfire behind Veil; pause board unmoved | 02-pause-campfire.png |
| 03 | draft gate | first/early draft item reveal (mystery relic on gate) | rarity burst visible behind the item card (copper/silver/gold by rarity) | 03-draft-burst.png |
| 04 | sack peek | finish a run → rope-exit → open sack peek | sack interior behind cream panels; 9-slice panel; no left-edge chrome leak | 04-sack-peek.png |
| 05 | defeat | lose a real fight (HP to 0; not Give up) | painted death plate; Sprout/quote/buttons in place; Spotlight cone hidden | 05-defeat-death.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- After closing Settings, pause, sack peek, and defeat, no leftover plate stays on screen.
- Wheel global rect unchanged across any fight screenshots (no move/resize).
- Input was injected only (godot-mcp); no editor “jump to screen”.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261209-kept-previews/`
