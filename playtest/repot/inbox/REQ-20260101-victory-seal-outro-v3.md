---
id: REQ-20260101-victory-seal-outro-v3
status: open
priority: high
branch: playtest/latest
created: 2027-01-01T19:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → clear Verdant Hollow (or use staged capture script)
---

# Victory seal Flow outro v3

Cloud ship of the Flow-tracked end-of-dungeon victory seal outro (flip → twist → fitted rise → slam → stone dust/chips → gold glint). Replaces the PR #1091 exit motion. Duration ~4.0s. Final frame seats on the wheel rect 543,16 594×594.

## What to verify

- Normal wheel never moves or resizes during setup / ready / spin / fights.
- Spin still 1.56s cubic in-out.
- Outro only: wood front + 10 etchings flip to seal_<dungeon> plate with same etchings.
- Fitted rise (~12 px), slam overshoot +30 px, stone FX (not shared wood dust), 7 px shake 0.38s, gold glint.
- Stone thunk at impact; no wood sounds on this outro.
- After hide, base wheel stays blank (`victory_exit_blank`).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | delve wheel | staged capture or real Verdant Hollow clear, mid-hold front | wood front + 10 upright etchings on band; wheel rect unchanged | 01-front-hold.png |
| 02 | delve wheel | first edge-on / face swap ~1.46s | foreshortened disc; seal plate coming; no empty wheel chrome | 02-face-swap.png |
| 03 | delve wheel | hover before slam ~2.4s | seal risen ~12 px, scale 1, etchings on plate | 03-hover.png |
| 04 | delve wheel | impact ~2.58s | slam + stone dust/chips along bottom; seated soon after | 04-impact.png |
| 05 | delve wheel | glint ~3.6s | seated seal + gold diagonal glint; wheel rect 543,16 594×594 | 05-glint-seated.png |

## Pass criteria

- All rows shot at 1680×1040.
- Motion matches staged GIF/keyframes under `design/audit-shots/cursor/victory_seal_exit*` (label: staged capture, not a real playthrough).
- No shared `assets/fx/wheel/dust_puff_*` used on this outro path.

## Outbox path

`playtest/repot/outbox/REQ-20260101-victory-seal-outro-v3/`
