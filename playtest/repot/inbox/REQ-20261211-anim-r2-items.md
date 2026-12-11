---
id: REQ-20261211-anim-r2-items
status: done
priority: high
branch: cursor/anim-r2-items-c61d
created: 2026-12-11T09:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → enter a fight (Adventure or Challenge). Real player path only — no dev hooks / forced poses.
---

# R2-B Item FX + safe wheel micro-juice + dungeon beats (#75–#92)

Cloud ship of Art Director Animation Overhaul **Round 2 Lane B** (18 animations). Local Cursor on Cherry: F5, shoot the table, write outbox RESULT. Do not mark done from cloud.

## What to verify

- Wheel pointer kicks on peg ticks; gold win-rim after land; idle sheen when not spinning.
- Boss seats show a soft danger rim; petrified seats get a stone glint; shroud shuffle uses wave under ring.
- Move hints show a travelling bright segment + chevron (Shuriken / Swift Sneaks / Captain's Wheel).
- Grappling Hook catch does **not** nudge the wheel — rope twang + head flash only.
- Courier flights arc (Boomerang spins on throw/return); Lucky Nickel shows a coin toss; Captain's Wheel / Grief Jar passives pulse ice-blue.
- Marble / Sai card juice; Death Bell shockwave rings; hero hit squash (if left-stage visible); speech bubbles scale in/out.
- Wheel `position` / `size` / `scale` unchanged; spin still 1.56s cubic. Reduce Motion early-outs loops.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Spin the wheel (Reduce Motion off) | Peg tick kick on pointer; gold win-rim on facing wedge after land; wheel geometry unchanged | 01-spin-win-rim.png |
| 02 | fight | Fight with a Boss/Deadly seat on the ring (not facing) | Soft orange danger rim on that seat | 02-boss-rim.png |
| 03 | fight | Use Grappling Hook on a neighbor | Rope twang; wheel does not jump/nudge | 03-hook-twang.png |
| 04 | fight | Use Boomerang (or watch courier flight) | Arc flight + spin; return arcs the other way if it comes back | 04-boomerang-arc.png |
| 05 | fight | Use Lucky Nickel | Visible coin toss then copper/gold land FX before Block | 05-lucky-nickel.png |
| 06 | fight | Trigger Captain's Wheel (Move Left) or Grief Jar (take a hit) | Ice-blue pulse on the card; helm turn or tear mote | 06-passive-pulse.png |
| 07 | fight | Death Bell / Toll ring if available, else any bell ring | Purple expanding rings + flash; wheel layout still fixed | 07-bell-rings.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Confirm wheel spin duration still 1.56 and wheel position/size/scale unchanged after hook + spin.

## Outbox path

`playtest/repot/outbox/REQ-20261211-anim-r2-items/`
