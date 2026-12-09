---
id: REQ-20261209-art-previews
status: open
priority: high
branch: cursor/art-preview-wiring-9368
base: art/previews-dec9
tip_sha: ca01ae8c
created: 2026-12-09T17:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New (fresh save). REAL-PLAYER QA only — injected mouse/key via godot-mcp. No jump-to-screen hooks. F12 Art Preview room is the one allowed preview-branch hotkey.
---

# Art previews Dec 9 — swap screens + F12 preview room

Cloud ship on `art/previews-dec9`: Midjourney preview plates under `assets/ui/mj_preview/` wired behind `ArtPreviewFlags` (`DEV_PREVIEW_BUILD` + editor/debug). Swaps (I01/I02/I03/I05/I08/I10/I11) sit on their natural screens. Preview-room pages (I06/I07/I09/I12–I15) open with F12 on the title. Wheel must not move or resize; spin timing untouched; no new player-facing copy; never show Tier / ATK / Weak·Tough·Deadly. Cloud cannot F5 — Cherry drains this inbox.

## What to verify

- Fresh save only. Reach each swap through the normal player path (no debug jump menus).
- F12 on the title opens the Art Preview room; Left/Right pages I06→I07→I09→I12→I13→I14→I15; Esc (or F12) returns to the title. Dev overlay shows file paths only.
- Verdant (b1) wheel fight: parallax layers drift; wheel position/size unchanged.
- Cinder (b4) Boss-rank fight: full boss lair backdrop + callout plate behind the right-gutter portrait + ember weather.
- Defeat spotlight: painted death plate; Sprout / quote / buttons timing unchanged; procedural Spotlight hidden while the plate shows.
- Sack peek: painted 9-slice panel (margins 24).
- Pause (in run) and title Settings: campfire behind the veil / as Backdrop.
- With each flag forced off (or `DEV_PREVIEW_BUILD` false), that screen matches `playtest/latest`.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title | boot to title (fresh / Brand New path to title) | Spinheritance title; no Art Preview yet | 01-title.png |
| 02 | preview I06 | F12 → first page | three rarity bursts + real sprites; wheel for scale; label shows rarity paths | 02-preview-i06-rarity.png |
| 03 | preview I07 | Right → sack interior | sack plate at (120,100) with real item icons in slots | 03-preview-i07-sack.png |
| 04 | preview I09 | Right → postcard | postcard 1:1 and ×2 on rope-exit cavern | 04-preview-i09-postcard.png |
| 05 | preview I12 | Right → tunnel | full-screen stairs + Sprout idle at foot | 05-preview-i12-tunnel.png |
| 06 | preview I13 | Right → itch capsule | capsule 1:1 and ×2; art only (no logo) | 06-preview-i13-capsule.png |
| 07 | preview I14 | Right → itch banner | banner fitted to 1680 wide | 07-preview-i14-banner.png |
| 08 | preview I15 | Right → bestiary | centred page + real monster still in hollow | 08-preview-i15-bestiary.png |
| 09 | title after Esc | Esc from preview room | back on title; preview closed | 09-title-after-esc.png |
| 10 | Verdant wheel | fresh delve → Verdant hollow ready/fight | parallax backdrop drift; wheel unmoved | 10-verdant-parallax.png |
| 11 | Cinder Boss | reach Cinder Boss-rank facing fight | boss full backdrop + callout plate + ember weather; wheel unmoved | 11-cinder-boss.png |
| 12 | defeat | lose a run to open DefeatSpotlight | painted death plate; Sprout/quote/buttons in place | 12-defeat-death.png |
| 13 | sack peek | pause or rope-exit → sack peek | painted 9-slice parchment panel | 13-sack-panel.png |
| 14 | pause | Esc pause mid-run | campfire behind Veil; board unmoved | 14-pause-campfire.png |
| 15 | title settings | title → Settings | campfire Backdrop; board unmoved | 15-title-settings.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- Wheel global rect matches the locked nest across 10 and 11 (no move/resize).
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Input was injected only (godot-mcp); no editor “jump to screen” except F12 as named.

## Outbox path

`playtest/repot/outbox/REQ-20261209-art-previews/`
