---
id: REQ-20261222-overlay-fly-card-busy-deadlock
status: open
priority: high
branch: cursor/overlay-fly-card-busy-deadlock-3ee0
created: 2026-12-22T05:25:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → How to Play / full tutorial through B17_read → B17a.1 continue (Breastplate read pin)
---

# overlay_anim_busy — settled `_fly_card` must not hold Nib

PR #859 treated any valid `_fly_card` as an active animation. After B17_read, `_fly_card` still pointed at a motionless Breastplate in the hand, so `KEY_TUTORIAL_SLOW B17a.1 continue` never released. Fix: only flags / tweens / in-progress methods count as busy — not a settled inspect pin.

## What to verify

- Complete tutorial through Breastplate read (`B17_read`). On the next continue beat (`B17a.1`), Nib's prompt appears and can be advanced — it must not stay held forever.
- Harpy Impatient → Shield (`B42`): Shield prompt still waits until the diagonal slash settles (PR #859 preserved).
- Spiked Flail (`B49`): `(click Spiked Flail)` dismisses on click before flight / SLAIN (PR #859 preserved).
- Optional: `godot --headless --path . --script res://scripts/dev/cause8_overlay_animation_gate_selftest.gd` → `CAUSE8_OVERLAY_ANIMATION_GATE_OK`.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | tutorial B17a.1 | After Breastplate inspect/read settles; first frame of B17a.1 continue | Nib continue prompt visible and not stuck-held; Breastplate may still be in hand | 01-tut-B17a1-continue-not-held.png |
| 02 | tutorial B42 | Freeze when B42 Shield prompt first appears after Harpy Impatient | Nib parchment only; no Impatient slash over it | 02-tut-B42-after-impatient.png |

## Pass criteria

- Shots at 1680×1040 (or note if viewport differs).
- PASS = B17a.1 advances; B42 still waits for slash.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request `done` from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261222-overlay-fly-card-busy-deadlock/`
