---
id: REQ-20261228-defeat-screen-layout-will
status: open
branch: cursor/defeat-screen-layout-will-e3dc
entry: defeat screen after a real death (first dungeon)
created: 2026-12-28
---

# Defeat screen: button stack + first-promise Will

Cloud agent cannot F5. Local Cherry: load this branch, die on the first dungeon, shoot the settled defeat screen.

## Screenshots required

1. `defeat-buttons-separated.png` — After a real death (not Ctrl+F9 alone), settled defeat screen showing Delve Again, What You Gained, and Return to Cabin as three separate rows.
2. `defeat-first-will-gains.png` — Same screen with What You Gained showing the first-notch Will points (8) and unlocks (Helmet, Skeleton), not "Nothing new this run".

## Pass criteria

- The three options do not share one rectangle; Delve Again and Return to Cabin are both clickable.
- First-dungeon death shows the Will gain the player will actually receive after leaving defeat.
