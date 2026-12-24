---
id: REQ-20261224-tip-smoke-32-ui
status: open
priority: normal
tip_sha: 867764099
branch: cursor/fix-tip-smoke-32-f071
created: 2026-12-24T10:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: cabin main via F5 playtest hub → Continue; Rest Area via delve return
---

# Tip-smoke 32: cabin tutorial rows + Rest Area layout

Cloud tip-smoke fix for Wave 2 regressions. Local Cherry should confirm three UI seats that headless tests cover but cannot screenshot.

## What to verify

- Cabin pause board shows **Replay tutorial** and **Short tutorial** when not mid-run (Wave 2 five-button in-run chrome stays).
- Rest Area boss preview hangs fully above the portal plate (no overlap into GATE_PLATE).
- Story caption bar still clears the framed still and fits two DIALOG_FONT lines.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | cabin main | Esc pause at cabin (not mid-run) | Replay tutorial + Short tutorial rows visible on the pause board | 01-cabin-tutorial-rows.png |
| 02 | rest | Rest Area with next-area bosses previewed | Boss list ends above the portal arch (no overlap) | 02-rest-boss-preview.png |
| 03 | story | Any story still with a two-line caption | Caption bar below the frame; two lines readable | 03-story-caption.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-tip-smoke-32-ui/`
