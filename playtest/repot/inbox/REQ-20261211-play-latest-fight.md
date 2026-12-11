---
id: REQ-20261211-play-latest-fight
status: done
priority: high
branch: playtest/latest
created: 2026-12-11T08:20:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New or Continue → Settings / home with bottom Play Latest (editor DevFlag)
---

# Play Latest goes straight into a recent-content fight

Superseded by `REQ-20261211-play-latest-campaign-fight` — #617’s `_dev_enter` path was legacy 10-slice; shoot the campaign-fight request instead.

Cloud fix: `_play_latest` was calling `_begin_adventure()` which only opens the campaign map. Restored direct fight via `_dev_fill_latest` + `_dev_enter` (10 newest monsters / 6 newest items). `brick` and `speed_demon` stamped at the top of `data/recent-edits.json`.

## What to verify

- Clicking **Play Latest** from the Settings bottom bar (or F4 / cabin editor strip) never shows the campaign map first.
- Fight starts at Ready with the wheel filled from recent monsters (up to 10) and the hand filled from recent items (up to 6).
- B.R.I.C.K. and Speed Demon both appear among the newest monsters on that wheel (side by side near the top of recency).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | settings/home | Open Settings on home so Play Latest is visible in the bottom bar | Play Latest button visible | 01-play-latest-button.png |
| 02 | fight ready | Click Play Latest | No map; Ready fight with recent monsters on wheel (brick + speed_demon present) and ~6 recent items in hand | 02-play-latest-fight.png |

## Pass criteria

- Both shots at 1680×1040.
- Shot 02 is a fight Ready screen, not the campaign map.
- brick and speed_demon readable on the wheel (or via inspect) in shot 02.

## Outbox path

`playtest/repot/outbox/REQ-20261211-play-latest-fight/`
