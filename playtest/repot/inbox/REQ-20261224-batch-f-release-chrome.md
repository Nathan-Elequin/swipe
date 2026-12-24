---
id: REQ-20261224-batch-f-release-chrome
status: open
priority: normal
branch: playtest/latest
created: 2026-12-24T08:45:00Z
created_by: cloud-agent-batch-f
viewport: 1680x1040
entry: F5 playtest hub (Feedback FAB + goal badge visible with default FORCE_RELEASE=false)
---

# Batch F — release-mode chrome toggle

Central `ReleaseConfig.FORCE_RELEASE` (default false) drives `PlaytestFlag.chrome()`. Playtest builds keep Feedback / goal badge / hub; flipping the flag hides that chrome without HUD holes.

## What to verify

- Default playtest/latest F5: Feedback FAB still shows after leaving the hub; goal badge still shows when a commitment tier is set.
- With `ReleaseConfig.FORCE_RELEASE := true` (temporary local flip only for this check): no Feedback FAB, no goal badge, no What's new / postcard playtest corner tags; fight HUD still lays out cleanly (no empty reserved strip).
- Headless `release_mode_selftest.gd` prints `RELEASE_MODE_OK`.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title/hub | Brand New → leave hub into cabin or fight with default FORCE_RELEASE=false | Feedback FAB visible bottom-right; goal chip present if a goal was picked | 01-playtest-chrome-on.png |
| 02 | same surface | rebuild with FORCE_RELEASE=true (do not commit that flip) | Feedback FAB and goal chip gone; no blank chrome hole in the corner | 02-release-chrome-off.png |

## Pass criteria

- Both shots at 1680×1040.
- Default path still looks like today's playtest.
- Release path hides playtest-only chrome without breaking layout.

## Outbox path

`playtest/repot/outbox/REQ-20261224-batch-f-release-chrome/`
