---
id: REQ-20261228-slice3-danger-delve
status: open
priority: high
branch: cursor/slice3-danger-delve-5c3b
created: 2026-12-28T09:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → start a Verdant delve; or Ctrl+F9 review reel stops 1–3
---

# Slice 3 — danger skulls, lethal Take, Delve Again

Cloud ship of Spinheritance Slice 3. Local Cherry: load the PR branch, F5 / Ctrl+F9, shoot the three surfaces below.

## What to verify

- Before Spin, a Monster whose Attack (or Mouse Scurry On-Spin) would kill Sprout shows a passive skull / crimson rim on the wheel; updates when HP or Block changes.
- Lethal Take (and self-HP-cost items) glow with a skull badge; click runs immediately with no confirm modal.
- Defeat screen: primary **Delve Again**, compact **What You Gained** strip, **Return to Cabin** below. Settings no longer has a lethal-confirm toggle.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Ctrl+F9 stop 1 (or 1 HP vs Dragon, no Block) | wheel skull / crimson on Dragon before Spin | 01-wheel-danger.png |
| 02 | fight | Ctrl+F9 stop 2 (1 HP facing Dragon) | Take arc / hub lethal skull; no death-ask modal on click | 02-lethal-take.png |
| 03 | defeat | Ctrl+F9 stop 3 (or die once) | Delve Again primary, What You Gained strip, Return to Cabin | 03-defeat-delve.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261228-slice3-danger-delve/`
