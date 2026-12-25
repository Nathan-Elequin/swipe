---
id: REQ-20261224-carved-pause-menu
status: open
priority: high
branch: cursor/carved-pause-menu-096f
tip_sha: 0af4135b9
created: 2026-12-25T00:15:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Continue / Middle Progress → start or resume a run → Esc pause; also Esc at cabin fireplace
---

# Pause Menu & Give Up — Carved Tabletop Crest Menu (Option A)

Nathan's locked Visual Picker redesign. Warm carved oak tabletop panel with beveled brass/gilt crest header, parchment/slate inset, crisp Nunito button stack, and a matching carved-crest Give Up confirmation (destructive Yes vs safe No). Crimson Pro Bold on the crest title only. Copy and Esc / Resume / Settings / Give Up behavior unchanged.

## What to verify

- Esc mid-run opens a carved oak plate (not the old flat pause_board wood alone) with a brass/gilt crest header titled **Paused** (Crimson Pro).
- Button stack is Nunito on parchment/brass tags: Resume, How to play, Settings, Give up, Quit (desktop) — equal spacing in the slate inset.
- Give up opens a matching carved-crest confirmation card; Yes reads destructive (ember), No reads safe (parchment). Copy matches Spin keys verbatim.
- Esc / Resume / click-outside / Esc-on-confirm still cancel correctly; Give up Yes still leaves the run.
- Cabin Esc (not mid-run): no Give up / How to play; crest chrome still matches.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Esc mid-run after a Spin | Carved oak + crest **Paused**; Nunito Resume / How to play / Settings / Give up stack | 01-pause-in-run.png |
| 02 | fight | Esc → Give up | Carved confirm card; ember Yes + parchment No; ask copy readable | 02-give-up-confirm.png |
| 03 | cabin | Esc at fireplace (not mid-run) | Crest chrome; no Give up; Resume + Settings (+ tutorials if offered) | 03-pause-cabin.png |
| 04 | fight | Esc → Settings | Crest title flips to Settings; shared settings panel inside inset | 04-pause-settings.png |

## Pass criteria

- All rows shot at 1680×1040.
- No "Tier", "Swipe", or "boss-rush" in any shot.
- Crest title is serif (Crimson); buttons are sans (Nunito).
- Confirm Yes is clearly more dangerous than No.

## Outbox path

`playtest/repot/outbox/REQ-20261224-carved-pause-menu/`
