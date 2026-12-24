---
id: REQ-20261224-junkie-common-kill-petrify
status: open
priority: high
tip_sha: 500b16330
branch: cursor/junkie-common-kill-repetrify-ffcb
created: 2026-12-24T23:10:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → fight with Junkie on the wheel
---

# Junkie Cheap Habit — no re-Petrify after Common kill Spin

Cloud fix for Nathan's Dec 24 report: after defeating the facing enemy with a Common item while Junkie is alive, the next Spin clears Petrify and must leave non-Common items playable (including landing on Almighty Worm / Hunger Pains). A second close-fight path was re-Petrifying with `Items used this fight: 0`.

## What to verify

- Mid-fight Common Use still Keeps the Common and Petrifies non-Commons for the rest of that fight.
- Common kill → next Spin (auto or manual, including Worm Hunger) → non-Commons are unpetrified and clickable until the next Common Use.
- Discarding/sacrificing a Common for Worm Hunger does not Petrify.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Junkie on wheel, face Scorpion (or any soft face), hand has Bola (Common) + Breastplate + Poison Flask; Use Bola to Defeat the face | non-Commons briefly show Junkie Petrify during the kill resolve is OK | 01-common-kill-petrify.png |
| 02 | fight | After that kill, Spin to the next monster (prefer Almighty Worm if on the wheel) | Breastplate / Poison Flask are NOT petrified; playable; no fresh "Junkie petrify …" with 0 items used this fight | 02-after-spin-playable.png |
| 03 | fight | Same outing, mid-fight on Junkie face: Use a Common without ending the fight | non-Commons Petrified until the next Spin | 03-midfight-still-petrifies.png |

## Pass criteria

- Rows 01–03 shot at 1680×1040 from this branch tip after sync.
- Row 02 must show unpetrified non-Commons after the Spin settles.
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261224-junkie-common-kill-petrify/`
