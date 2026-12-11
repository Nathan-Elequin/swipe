---
id: REQ-20261211-tonight-batch-phase2-fx
status: open
priority: high
branch: cursor/tonight-batch-phase2-fx-c836
pr: 620
created: 2026-12-11T08:50:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with tonight-batch cards in hand / on wheel
---

# Tonight batch Phase 2 — production FX + hover telegraphs

Phase 2 polish for all 10 tonight-batch cards: slash cut-ins / SFX, Moves & Attack pulses, hover telegraphs, multi-step realtime beats, Boomerang Thrown retention, Echo last-discarded face, Padlock Victory Flask on-Defeat. Cloud cannot F5 — Cherry shoots these after sync/merge.

## What to verify

- Speed Demon Enter and On Spin both play slash cut-in + Moves UI flash (Adventure).
- B.R.I.C.K. block entry plays slash; last B.R.I.C.K. leaving plays wheel-reopen pop then clockwise refill.
- Shadow Puppet Attack change flashes Attack pip and plays slash once (non-spammy).
- Padlock hover gold-pulses dungeon deck top card; use announces top monster and defeats it; Victory Flask face pulses.
- Boomerang hover does **not** preview 3 damage on the current face; Thrown survives Sandbag early-return; throw/return FX + Keep pop.
- Echo Bell copies last Discarded (not last used) with fly-in pulse.
- Hammock ghosts +3 hearts; Heal beat even at full HP then Flee beat.
- Wastebasket hover marks other hand cards; pick mode ghosts Block; confirm bins sequentially with Block pops.
- Chain perfect Defeat Keep shows +1 Attack clink/pop; Recycler countdown → arm → return → self-discard reads in order.
- Wheel never moves/resizes during these beats; no "Tier" / "ATK" in player UI.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Adventure, Speed Demon enters seat | slash cut-in + Moves wipe flash | 01-speed-demon-enter.png |
| 02 | fight | hover Padlock with deck ≥1 | gold pulse / telegraph on dungeon deck top card | 02-padlock-hover-deck.png |
| 03 | fight | hover Boomerang while facing a living monster | no −3 / kill ghost on facing seat | 03-boomerang-hover-no-dmg.png |
| 04 | fight | Hammock hover at mid HP | mint ghost hearts (+3) on hub | 04-hammock-heal-ghost.png |
| 05 | fight | Wastebasket hover / pick mode with 2 hand picks | other cards marked; Block ghost = 3×picks | 05-wastebasket-pick-telegraph.png |
| 06 | fight | Shadow Puppet Across Attack just changed | Attack pip flash (and/or slash) on Shadow | 06-shadow-puppet-atk-flash.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request done from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261211-tonight-batch-phase2-fx/`
