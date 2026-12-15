---
id: REQ-20261215-nitrous-drop
status: open
priority: high
tip_sha: 77eb80af
branch: cursor/nitrous-drop-enter-wipe-d715
created: 2026-12-15T18:10:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New (fresh save) → fight with Speed Demon on the wheel (Adventure Moves on). godot-mcp injected input only; no dev hooks / `--shots` / QA instant.
---

# Nitrous Toxide Moves-badge poison droplet

Presentation-only reminder under the Moves round badge when Speed Demon’s Nitrous Toxide fires. Also: Enter Moves wipe removed (all modes); ability text is Spin-only.

## What to verify

- Speed Demon Enter does **not** wipe Moves (Challenge and Adventure).
- After a Spin where Nitrous fires (+2 Moves beat): a poison droplet appears just under the Moves badge with a number equal to remaining Moves (pending next-Spin conversion).
- Spending Moves updates the droplet number; at 0 it fades.
- Next Spin: when Nitrous applies poison, the droplet flies to the player hub poison/HP and clears.
- Droplet never covers the Moves number, Move arrows, wheel, or Undo. Wheel position/size unchanged.
- Reduce Motion: static droplet, no idle loop.
- Ability / inspect text: `On Spin, Gain Poison equal to your Moves, then Gain 2 Moves.` (no Enter wipe sentence).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Fresh save; fight with Speed Demon; Moves ≥ 1; **before** Spin | No droplet under Moves; Moves still > 0 after Demon entered | 01-before-spin.png |
| 02 | combat | Same fight; Spin so Nitrous fires; wait through +2 Moves tick | Droplet visible under Moves badge with number = remaining Moves | 02-after-nitrous-drop.png |
| 03 | combat | Next Spin; poison from Nitrous applies / droplet resolves | Droplet flies/pops to player and is gone after resolve | 03-next-spin-resolve.png |

Fresh save only; godot-mcp injected input only; no `--shots` / shot harness / QA instant / editor Save cheats.

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261215-nitrous-drop/`
