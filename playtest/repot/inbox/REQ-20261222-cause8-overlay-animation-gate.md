---
id: REQ-20261222-cause8-overlay-animation-gate
status: open
priority: high
branch: cursor/cause8-overlay-animation-gate-f684
created: 2026-12-22T04:05:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → How to Play / tutorial rails through Harpy Shield (B42) and Dragon Spiked Flail (B49)
---

# Cause 8 — Nib prompts wait for combat anim; clear on action

Tutorial / Nib action prompts no longer draw on top of elite/boss callout slash banners or linger while a card is mid-flight / SLAIN. Cloud cannot F5; local Cursor verifies in Godot.

## What to verify

- Land Harpy with Impatient callout: Nib's Shield line (`B42`) appears only after the diagonal Impatient slash banner settles — not stacked over the yellow slash / hit burst.
- Click Shield / Spiked Flail when Nib asks: the `(click …)` prompt disappears immediately as the card flies / resolves — never still on screen with SLAIN + dust.
- Optional: run `godot --headless --path . --script res://scripts/dev/cause8_overlay_animation_gate_selftest.gd` → `CAUSE8_OVERLAY_ANIMATION_GATE_OK`.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | tutorial B42 | Freeze when B42 Shield prompt first appears after Harpy Impatient | Nib parchment only; no Impatient slash banner / hit burst over it | 01-tut-B42-after-impatient.png |
| 02 | tutorial B49 | Click Spiked Flail; capture mid-flight or SLAIN frame | No `(click Spiked Flail)` / Nib action prompt over flying card or SLAIN | 02-tut-B49-no-prompt-mid-slay.png |

## Pass criteria

- Shots at 1680×1040 (or note if viewport differs).
- PASS = B42 prompt not stacked on Impatient banner; B49 action prompt gone during flight/SLAIN.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request `done` from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261222-cause8-overlay-animation-gate/`
