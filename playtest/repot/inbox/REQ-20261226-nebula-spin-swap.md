---
id: REQ-20261226-nebula-spin-swap
status: open
priority: high
branch: cursor/nebula-spin-swap-softlock-f632
created: 2026-12-26T00:45:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Nebula + another same-tier item in hand → Spin onto a living enemy
---

# Nebula mid-Spin Swap softlock + pick banner + On-Spin anim

Cloud ship: Nebula Swap pick no longer softlocks mid-Spin; hub cue banner shows while picking; slash/card pulse plays when Nebula fires On Spin.

## What to verify

- Mid-Spin with Nebula open: hotbar Swap candidates stay clickable while Spin / walker / item-hold locks are still on.
- Hub cue capsule shows **Nebula — pick an Item to Swap** until a candidate is clicked.
- Nebula On Spin plays item trigger (hotbar pulse + slash portrait) before the pick opens.
- Spin / Move / Take stay locked until the Swap pick finishes.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Nebula + Shield in hand; Spin onto living goblin; wait for Nebula fire | Hub cue reads "Nebula — pick an Item to Swap"; Shield seat looks clickable; Take disabled | 01-nebula-pick-banner.png |
| 02 | fight | Same setup; click Shield to Swap | Banner gone; Shield seat transformed (or same-tier roll); fight continues | 02-nebula-after-swap.png |

## Pass criteria

- Both rows shot at 1680×1040 (or note if viewport differs).
- Banner text readable without guessing.
- No softlock (can click a Swap candidate mid-Spin).

## Outbox path

`playtest/repot/outbox/REQ-20261226-nebula-spin-swap/`
