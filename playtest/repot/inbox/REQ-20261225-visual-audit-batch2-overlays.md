---
id: REQ-20261225-visual-audit-batch2-overlays
status: needs_fix
priority: high
branch: cursor/visual-audit-batch2-overlays-fcbb
tip_sha: c3a278d5a
created: 2026-12-25T06:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → cabin + Esc pause / New Game goal picker / Settings keys / How to play Keywords
---

# Dec 24 Visual Audit Batch 2 — Opaque overlays & layout clearance

Cloud fix for screens 05, 11, 13–16: solid Will/Melodeon plates + scrims, centered Pause crest, single Key Bindings drawer with A/D labels (no Developer Mode), Help Close clear of Spin, Goal Picker title/biome + Nib banner clearance.

## What to verify

- Grandpa's Will first-open: solid opaque parchment/oak folio over dimmed scrim (α≈0.78); cabin art never bleeds through; text readable.
- Snatchwick Melodeon: solid opaque dark-oak/brass jukebox over dimmed scrim; Trophy Wall counter `"2 / 35"` and silhouettes do not show through or collide with the title/track list.
- Pause / Give Up: entire carved crest + button stack centered inside 1680×1040 with generous top/bottom margin (title not cut off).
- Settings → Key Bindings: exactly one drawer + live wheel; curved arrows labeled **A** / **D**; no stray `"lic"`; no **Developer Mode** in normal playtest Settings.
- Help → Keywords: Close sits in a footer clear of every keyword row including **Spin**.
- Goal Picker: Nib dialogue banner does not cover card bottoms / Pick tags; card 3 `"Shadow Abyss"` has clean gap under wrapped title `"Defeat the shadow of the Abyss"`.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 05 | cabin | Middle Progress → fireplace → open Grandpa's Will (first-open / Read Will) | solid opaque folio + dimmed scrim; readable text; no cabin bleed | 05-will-opaque.png |
| 11 | hall | Trophy Wall → open Snatchwick Melodeon | solid jukebox; no `"2 / 35"` collision; no silhouettes through list | 11-melodeon-opaque.png |
| 13 | title | New Game → goal picker | Nib banner clear of all 3 cards; card 3 title/biome gap clean | 13-goal-picker-clear.png |
| 14 | run | Esc pause mid-run (or cabin Esc) | full Pause crest + buttons centered in viewport | 14-pause-centered.png |
| 15 | title/run | Settings → Key Bindings | one drawer + wheel; A/D on arrows; no Developer Mode; no `"lic"` | 15-keys-single-ad.png |
| 16 | run | How to play → Keywords | Close in footer; Spin row fully visible | 16-help-close-spin.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-visual-audit-batch2-overlays/`

## Re-shoot notes (Dec 25 review)

Re-shoot missing/unproven only (godot-mcp, real player path):

- `05` — Grandpa's Will opaque: study was locked; folio never opened.
- `11` — Melodeon: radio opened map instead of the jukebox.

Shots `13`, `15`, `16` passed Pixel review. Shot `14` pause centering passed; title copy "Settings" is a Spin copy question; carved-pause styling is tracked separately in `REQ-20261224-carved-pause-menu.md`.
