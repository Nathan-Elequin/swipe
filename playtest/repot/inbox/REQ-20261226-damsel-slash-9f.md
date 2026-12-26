---
id: REQ-20261226-damsel-slash-9f
status: open
priority: high
tip_sha: 45b564e8e
branch: feat/damsel-slash-9f
created: 2026-12-26T05:10:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress (or Continue) → fight with Damsel in Distress on the wheel; spin onto her so the slash cut-in plays
---

# Damsel in Distress — 9-frame gasp-to-mouth-cover slash cut-in

Nathan-approved slash strip (`damsel_in_distress_slash_base.png` + `f0`–`f8`) wired into Spinheritance. Frames `0`–`7` dwell 50 ms each; frame `8` (final shock-clutch settle) dwells 160 ms; post-strip `DAMSEL_HOLD_MS` stays 220 ms. Right hand clenches over chest, left hand covers mouth in shock — no pointing. Idle / presenter / wheel full-body plates are untouched. Cloud agent cannot F5 — Cherry shoots these on this PR branch (or `playtest/latest` after merge).

## What to verify

- Damsel slash cut-in plays all 9 frames (`f0`→`f8`) smoothly at Nearest (no blur / no mip smearing).
- Sequence reads as gasp → mouth-cover shock (chest clutch + mouth cover); no finger-point pose.
- Final settle (`f8`) holds long enough to read before the cut-in clears; neighbor link lines in `_damsel_resolve()` still fire while Damsel is readable.
- Combat wheel rect does not move or resize during Damsel setup, slash cut-in, or resolve (only a real window resize may move it).
- Wheel / facing idle and title presenter still show the previously approved full-body plates (not rewritten by this PR).
- No player-facing copy changes; never show the word "Tier".

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress; seat Damsel; spin onto her; capture early slash (~f0–f2) | Gasp / chest-clench wind-up; crisp 64×64 Nearest | 01-slash-early.png |
| 02 | fight | Same resolve; capture mid slash (~f4–f6) | Mouth-cover shock readable; no pointing finger | 02-slash-mouth-cover.png |
| 03 | fight | Same resolve; capture late slash (f8 settle / hold) | Final shock-clutch settle held; link lines starting or about to fire | 03-slash-settle-hold.png |
| 04 | fight | Same fight before/after Damsel ability (or pause mid-resolve) | Wheel rect identical vs idle fight frame | 04-wheel-geometry-lock.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the word "Tier".

## Outbox path

`playtest/repot/outbox/REQ-20261226-damsel-slash-9f/`
