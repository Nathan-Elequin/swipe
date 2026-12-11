---
id: REQ-20261211-anim-overhaul-combat
status: open
priority: high
branch: cursor/anim-overhaul-combat-e59d
created: 2026-12-11T09:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → enter a fight (Adventure or Challenge)
---

# PR-A Combat / Monsters / Items / HUD animation overhaul

Cloud ship of Art Director Animation Overhaul **PR-A** (30 animations: #01, #14–#42). Local Cursor on Cherry: F5, shoot the table, write outbox RESULT. Do not mark done from cloud.

## What to verify

- Hall torches breathe; `bump_hall` settles with dust (reduce-motion off).
- Monster entrance by rarity; hit / lunge / defeat / block / bleed juice.
- Item hover BACK lift; loot fly bezier + land squash; heal hearts arc to hub.
- Hub block pip forge punch (ice-blue); hurt shake + vignette; low-HP heartbeat.
- Moves pip spend/gain; Take arc shield shatter; intent lethal red pulse.
- Hall wipe door slam; iris cubic fade; end-of-fight gold flash.
- Wheel spin still 1.56s cubic in-out — hub badges only moved.
- Reduce-motion: looping/shake effects early-out.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Mid-fight, facing a Weak/Minion | Entrance settle readable; hall torch glow alive | 01-minion-hall.png |
| 02 | fight | Hit a monster with an Attack item | Hit flash + knockback; no global time freeze | 02-item-hit.png |
| 03 | fight | Block a Take | Ice-blue clang / forge on hub or Take arc | 03-block-clang.png |
| 04 | fight | Drop below 30% HP | Hub HP heartbeat / red rim (reduce-motion off) | 04-low-hp-hub.png |
| 05 | fight | Lethal incoming intent visible | Intent badge red pulse on lethal hit | 05-lethal-intent.png |
| 06 | transition | Advance hall / wipe between rooms | Door slam wipe + dust; wheel geometry unchanged | 06-hall-wipe.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Confirm wheel spin duration/easing unchanged (no layout drift).

## Outbox path

`playtest/repot/outbox/REQ-20261211-anim-overhaul-combat/`
