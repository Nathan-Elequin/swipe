---
id: REQ-20261223-wave-visual-ui-bugs
status: open
priority: 1
branch: cursor/wave-visual-ui-bugs-3d6b
base: playtest/latest
created: 2026-12-23
---

# Wave visual UI bugs — local screenshot verify

Cloud agent fixed four layout/input bugs on `cursor/wave-visual-ui-bugs-3d6b`. Headless selftests pass; needs Godot MCP / F5 shots on Cherry.

## Entry
Playtest hub → Brand New (or Middle Progress with a locked door + Will unread).

## Screenshots required

| id | setup | pass criteria | filename |
|----|-------|---------------|----------|
| 01 | Intro title-screen beat (preview + caption + talk) | Preview gold frame + full caption ("Your progress…") have zero overlap with the talk box | 01-intro-title-no-overlap.png |
| 02 | Rest Area after a campaign clear (Goal picked) | Goal ring clear of BiomeChain left edge; no "Go deeper for rarer…" bleed under the bar | 02-rest-goal-biome-clear.png |
| 03 | Cabin → click a locked door (bubble) → open Grandpa's Will | "Locked. Climb home…" bubble is gone; Will parchment unobstructed | 03-will-no-locked-bubble.png |
| 04 | Title Settings → Video → click **Reset to Defaults** (real mouse) | Fullscreen returns to off; other Video toggles reset | 04-video-reset-click.png |

## Pass / fail
Write `playtest/repot/outbox/REQ-20261223-wave-visual-ui-bugs/RESULT.md` per SCHEMA.md.
