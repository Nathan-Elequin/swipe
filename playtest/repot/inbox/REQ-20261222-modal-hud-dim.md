---
id: REQ-20261222-modal-hud-dim
status: open
priority: normal
pr: 864
tip_sha: 07ae3d427
branch: cursor/cause5-modal-hud-dim-d769
created: 2026-12-22T05:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New (or Continue) until the goal box is visible top-right; then open each modal below
---

# Cause 5 — Dim HUD while a modal is open

When a real `key_modal` pop-up is open, the top-right goal box, Grandpa's Will strip, rest-room signs, and other background HUD chrome should drop to ~0.28 alpha. The modal itself stays full brightness. Closing the modal restores everything.

## What to verify

- With no modal open, goal box / Will strip / rest-room signs look normal (full brightness).
- With Welcome, Settings/Pause, Will reveal, or Commitment picker open: those HUD/sign roots are clearly dimmed; the modal face stays crisp.
- After close: no stuck dim.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | hub / cabin | goal box visible, no modal | goal box full bright; Will strip normal if shown | 01-idle-undimmed.png |
| 02 | hub | open Nathan Welcome modal | goal / ambient HUD dimmed; welcome talk crisp | 02-welcome-dimmed.png |
| 03 | any | Esc → Settings/Pause | goal / Will strip dimmed; pause board crisp | 03-settings-dimmed.png |
| 04 | rest or cabin | open Commitment picker (New Game path) or Will reveal | background HUD dimmed; picker/card crisp | 04-commitment-or-will-dimmed.png |

## Pass criteria

- All rows shot at 1680×1040.
- Dim vs full-bright readable without guessing.
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261222-modal-hud-dim/`
