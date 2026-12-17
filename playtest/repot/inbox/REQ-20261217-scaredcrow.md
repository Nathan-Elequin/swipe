---
id: REQ-20261217-scaredcrow
status: open
priority: normal
branch: cursor/scaredcrow-monster-485e
created: 2026-12-17T03:35:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → force-face Scaredcrow (Roster or debug) with Shield in hand
---

# Scaredcrow Use → Flee The Coop (final art)

Cloud ship: Elite Scaredcrow (Pool 3) with Pixel final art (64×64 crow-on-nest), facing/wheel/slash strips, Flee straw VFX, caw + rustle SFX. Verify slash portrait, +2 Attack count-up, Flee puff + spin, and inspect Flee keyword.

## What to verify

- Facing Scaredcrow, Use Shield: slash cut-in "Flee The Coop" with crow-spread portrait, Attack counts 4→6, straw/feather Flee puff, then Flee (wheel auto-Spins). Scaredcrow stays on the wheel with HP.
- Inspect Ability shows Flee as a keyword with the Flee tooltip.
- Art is the slate-blue shirt + gold nest + crow (not magenta placeholder, not Junkie/Sandbag).
- Second Use while facing him again stacks Attack +2 more (to 8).
- Optional: Hammock vs a non-Scaredcrow foe still Heals then one Flee Spin (no double Spin).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | face Scaredcrow, inspect | crow-on-nest art; name Scaredcrow; call Flee The Coop; Flee link | 01-inspect.png |
| 02 | combat | after Shield Use mid-slash or post +2 | slash portrait / Attack 6; not defeated | 02-after-use.png |
| 03 | combat | after Flee resolves | Flee puff or not facing him; he remains on wheel | 03-after-flee.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-scaredcrow/`
