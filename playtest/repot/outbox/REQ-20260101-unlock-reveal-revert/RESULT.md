---
id: REQ-20260101-unlock-reveal-revert
status: done
branch: cursor/unlock-reveal-revert-4890
---

# RESULT — Unlock reveal revert + trunk fly-out + monster spotlight

Cloud xvfb/opengl3 capture at 1680×1040 with live Pool 1 catalog entries.

## Pixel review fixes (this pass)
- Monster plaques sized to keep Minion / Elite / Boss from covering each other (trunk overlay no longer steals stack height; tile capped; beams clipped per row).
- Stage beams + floor pools behind monsters (bucket panel + Will stage).
- Item fly-out uses card-back plaques (rank rim + silhouette art); trunk stays until the last card lands, then fades.

## Shots

| id | file | notes |
|---|---|---|
| pass | `shots/00_pre1093_pool1_settled.png` | Comparison: parent of #1093 (`bd03428f^`) Pool 1 settled |
| pass | `shots/01_pool1_mid_fly.png` | Card-back ghosts arcing out of open `trunk_open.png` |
| pass | `shots/02_pool1_settled.png` | All Pool 1 items + monsters face-up; trunk faded; spotlight cones |
| pass | `shots/03_will_mid_fly.png` | Will pair mid-summon from open trunk |
| pass | `shots/04_will_settled.png` | Will item + monster face-up with top-down cone + floor pool |
| pass | `shots/05_will_settled_hover.png` | Hover on a face-up unlock card |

Also copied to `/opt/cursor/artifacts/unlock-revert/`.
