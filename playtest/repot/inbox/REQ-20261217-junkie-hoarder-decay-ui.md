---
id: REQ-20261217-junkie-hoarder-decay-ui
status: open
priority: normal
branch: cursor/junkie-hoarder-decay-ui-b01b
base: playtest/latest
created: 2026-12-17T23:10:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Junkie on the wheel and Commons in hand
---

# Junkie (Hoarder) Decay-symmetry hotbar + wheel UI

Cloud ship: Option A — Full Decay-Symmetry System for Junkie. Reuses Zombie Decay’s 4-layer grammar (outer rim, 12×12 TL pip, link cue, hover escalation + bottom WarnChip) in Junkie’s Sage-Tin palette (`#9EC28E` / `#C8D4E0`). No rot textures, no purple wash, no new hand-coded PNGs. Mechanics and Ability copy unchanged.

## What to verify

- Kept Commons (while Junkie lives): 2px sage outer rim, 12×12 TL pip (`kw_junkie_mark.png`), bottom-right `KEPT` pill — card interior readable (no sage wash). Old 4px bottom edge strip gone.
- Marked transform target: 18×18 `junkie_stamp.png` at **bottom-right** (not covering the title). Galvanized-tin dashed rim at rest; escalates to `#E8553E` when hovering Junkie, Spin, or the Marked card. Always-on bottom preview chip: mini icon → last Common name (or `Spin → Last Common`).
- Junkie wheel seat: sage aura ring + last-Common mini badge when a copy is loaded. Wheel position/size unchanged.
- Hover telegraph: Junkie / Spin / Kept / Marked hover draws Sage Keep arcs to Kept Commons and Tin On-Spin arcs to the Marked card.
- Never show Tier / Weak / Tough / Deadly / Swipe in UI.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Junkie on wheel, Commons in hand, no mark yet | Sage rim + TL pip + KEPT on Commons; Junkie seat sage aura; no bottom edge strip | 01-junkie-kept-sage.png |
| 02 | fight | After Using a Common — one Marked card | Stamp bottom-right clear of title; tin dashed rim; preview chip `→ <Last Common>` | 02-junkie-marked-tin.png |
| 03 | fight | Hover Junkie seat (or Spin) with Kept + Marked | Sage arcs to Kept; tin/On Spin arc to Marked; Marked rim escalates to warn red | 03-junkie-hover-telegraph.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-junkie-hoarder-decay-ui/`

Cloud cannot F5/godot-mcp — local Cherry drain required.
