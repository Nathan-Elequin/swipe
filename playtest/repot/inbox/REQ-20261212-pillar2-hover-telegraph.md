---
id: REQ-20261212-pillar2-hover-telegraph
status: open
priority: high
branch: cursor/pillar2-hover-telegraph-579b
created: 2026-12-12T00:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → Adventure fight with Moves
---

# Pillar 2 — Pre-Click Hover Telegraphing

Huntsman-style multi-link hover telegraphs for Move arrows, Spin (threats only), item cards, Take, and neighbor seat links. Cloud cannot F5 — Cherry shoots after sync/merge.

## What to verify

- Hovering an enabled Move arrow with Lurker / Quicksand Crab on the wheel draws animated portrait auras + threat lines to the arrow (Exhaustion ghost / −2). Left arrow with Captain's Wheel in hand shows a cyan/steel +2 line to that card.
- Hovering Spin in ready shows only punishing threats (Speed Demon / Plague Doctor / Lurker / Poison / Cursed Scroll / Spider Queen / Oligarch) — no Cleric/Boomerang/Marble/Top/Hex clutter.
- Hovering a Block item telegraphs Minotaur +1 only when that Block would fully soak the facing Attack; Eel warns when facing Eel.
- Hovering Take draws Vampire/Ogre/Snitch/multi-swing and hand growth lines; hovering Commander/Fairy/Bodyguard/Snitch/Shadow Puppet draws seat-to-seat neighbor/across links.
- Reduce Motion: lines stay high-contrast static (no rapid pulse). Huntsman Straight Shot still works when no hover is active. Wheel spin timing/size unchanged.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Adventure, Lurker + Crab on wheel, hover Left Move | Huntsman-style lines from Lurker/Crab to Left arrow; Exhaust/−2 chips | 01-move-lurker-crab.png |
| 02 | fight | Captain's Wheel in hand, hover Left Move | cyan/steel line to Captain's Wheel with +2 | 02-move-captain-wheel.png |
| 03 | ready | Speed Demon + Plague Doctor on wheel, hover Spin | threat lines only; no benign buff clutter | 03-spin-threats-only.png |
| 04 | fight | Minotaur facing, hover Block that fully covers ATK | Minotaur portrait + +1 line to card | 04-block-minotaur-full.png |
| 05 | fight | hover Commander (or Bodyguard / Shadow Puppet) seat | seat-to-seat neighbor or Across link lines | 05-slice-neighbor-links.png |
| 06 | fight | hover Take with Hornet or Shark facing | multi-swing indicator + Take threat lines | 06-take-multiswing.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request done from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261212-pillar2-hover-telegraph/`
