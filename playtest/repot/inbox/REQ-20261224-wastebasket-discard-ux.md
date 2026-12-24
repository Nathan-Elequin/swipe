---
id: REQ-20261224-wastebasket-discard-ux
status: open
priority: high
branch: cursor/wastebasket-discard-ux-fccd
created: 2026-12-24T21:50:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → fight with Wastebasket + 2–3 other hand items
---

# Wastebasket discard UX

Clearer discard selection chrome, keyboard toggle, live Block preview on Take, and discard→Block fly animation.

## What to verify

- Click Wastebasket in a fight: hub cue says pick/unselect + Take to confirm; other hand items show CHOICE cyan; Wastebasket itself shows cancel X (unless forced).
- Click an item: crimson discard rim + discard badge + × unselect cue + slight pop; Take arc Block shield shows live `+3` / `+6` / `+9` preview; Take enables.
- Click the same item again (or press its hotbar key): unselects; preview updates live down to `+0` / cleared; Take disables at 0 picks.
- With ≥1 pick, press Take / Space: each discarded card flies into the Block shield with a `+N` pip, Block total adds up per card, pick mode clears.
- Esc / click Wastebasket (when cancel allowed) cancels pick mode and clears preview.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Wastebasket pick mode, 0 items selected | hub cue visible; candidates CHOICE-cyan; Take disabled; no `+N` over Block | 01-waste-pick-empty.png |
| 02 | fight | two items selected for discard | crimson selected chrome + discard badge + ×; Take arc shows live `+6` (or Twins-doubled); Take enabled | 02-waste-two-selected.png |
| 03 | fight | mid-confirm or just after first discard flies in | trail/`+N` into Block shield; Block total increased | 03-waste-fly-to-block.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-wastebasket-discard-ux/`
