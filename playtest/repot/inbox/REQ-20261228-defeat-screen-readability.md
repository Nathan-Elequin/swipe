---
id: REQ-20261228-defeat-screen-readability
status: open
branch: cursor/defeat-screen-readability-642a
entry: defeat screen after a real death (first dungeon, New! tip open)
created: 2026-12-28
---

# Defeat screen: readable gains + no Nib cover

Cloud agent cannot F5. Local Cherry: load this branch, start the first dungeon with a New! item so Nib's "Survive without using…" tip is open, then die. Shoot the settled defeat screen.

## Screenshots required

1. `defeat-gains-parchment.png` — Settled defeat screen: What You Gained sits on its own parchment plate with readable ink; Delve Again and Return to Cabin are separate clickable rows; Sprout is not under floating cream text.
2. `defeat-no-nib-cover.png` — Same death path when a Nib tip was open mid-fight: tip is gone; quote and lost-items report on the scorecard are fully visible; no Nib panel past the right edge.

## Pass criteria

- Gains text is readable on an opaque plate (not cream text over the green character).
- Delve Again is immediately usable.
- No Nib tip or pointer covers the defeat summary.
- Works for first and later deaths; Reduce Motion and a smaller window still look right.
