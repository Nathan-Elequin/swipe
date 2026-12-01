---
id: REQ-20261201-slice3-no-shortcut-chrome
status: open
priority: normal
branch: playtest/latest
created: 2026-12-01T07:55:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: cabin trophy hall → held map (M) with Crystal portal open; optional DEV save with leftover shortcut_fresh if available
---

# Slice 3 — no shortcut badge / path chrome

Shortcut start-floor system removed. Lever still opens start. Held map must not show "Start here" badge, bouncing pointer, dashed shortcut path, or shortcut splash after 100% board.

## What to verify

- After Verdant lever (Crystal portal open), Crystal stamp is launchable with glow only — no Start-here badge / pointer / dashed path from banner to Crystal.
- A leftover `shortcut_fresh` / `shortcuts` save (if you can load one) still does not paint badge/path chrome; startability follows lever / Abyss cabinet only.
- 100% Verdant board still gilds / chimes; no shortcut splash art and no nib.shortcut lines.
- Freeze guard (#570) and lever eligibility (#571) still behave.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | held map | Crystal portal open, open map picker | Crystal stamp launchable; no Start here badge / pointer / dashed shortcut path | 01-map-no-shortcut-chrome.png |
| 02 | trophy hall | after first 100% board ceremony (if reachable) | gild/chime only; no shortcut splash | 02-board-100-no-shortcut-splash.png |

## Pass criteria

- Rows shot at 1680×1040 (or note viewport).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261201-slice3-no-shortcut-chrome/`
