---
id: REQ-20261209-mj-art-wiring
status: open
priority: high
branch: cursor/mj-art-wiring-dec8-5330
base: playtest/latest
created: 2026-12-09T00:40:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New (intro cutscene) / title; Middle Progress for cabin levers, Carry-3, journal memories, wheel biomes
---

# MJ main-set art wiring (Dec 8)

Cloud ship: Midjourney main-set plates from `art/mj-main-set-dec8` wired into cutscenes, title, levers, backpack, journal thumbs. Wheel node unmoved; spin timing untouched; no player-facing copy edits. Cloud cannot F5 — Cherry drains this inbox.

## What to verify

- Intro p1–p5 and road ambush show empty MJ plates with real sprite overlays (Sprout/Nib/monsters). No old-attic flash on p1 candle loop.
- p1 window rain/drip sits on the new smaller right-side window.
- Title uses `mj_v2/title/bg_title.png`; settings backdrop unchanged.
- Ashen/Cinder lever splashes use their own plates (no Crystal tint).
- Carry-3 overlay shows `backpack_plate.png` under labels/pool/bag/Delve.
- Wheel backdrops b1–b4 and biome splashes are drop-in; wheel position/size/spin unchanged.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title | boot to title / playtest hub title | MJ title plate full-bleed; Spinheritance wordmark; no black band | 01-title.png |
| 02 | intro p1 | Brand New intro, hold p1 | new attic + Sprout overlay; candle flame on left stub; rain on right window | 02-intro-p1.png |
| 03 | intro p2 | advance to p2 | empty plate + Sprout/Nib overlays; full rain OK | 03-intro-p2.png |
| 04 | road ambush | first-run road frame ambush beat | ambush plate + sprite overlay trio | 04-ambush.png |
| 05 | carry-3 | rest → open bag / Carry-3 | backpack plate visible; labels/Delve above it | 05-carry3.png |
| 06 | lever ashen | cabin → Ashen lever splash | portal_ashen plate, no purple Crystal tint | 06-lever-ashen.png |
| 07 | wheel b1 | enter Verdant wheel fight | new b1 backdrop; wheel unmoved | 07-wheel-b1.png |
| 08 | journal | cabin journal Memories tab | p1/p2 thumbs show characters over empty plates | 08-journal-memories.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261209-mj-art-wiring/`
