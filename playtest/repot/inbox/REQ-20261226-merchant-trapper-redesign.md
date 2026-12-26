---
id: REQ-20261226-merchant-trapper-redesign
status: open
priority: high
branch: cursor/merchant-trapper-redesign-dec5
created: 2026-12-26T05:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress (or Continue) → fight with Merchant and Kobold Trapper on the wheel
---

# Merchant + Trapper — full redesign + 6-frame slash hold

Cloud agent wired Nathan-approved Merchant (`merchant`) and Trapper (`kobold_trapper`) redesign packs already staged on this branch (38 PNGs: slash f0–f5 + base, facing idle f0–f3, wheel idle/breathe/base, extra portraits). Slash pacing: frames 0–4 at 60 ms, frame 5 held at 160 ms. Damsel timing and all other monsters untouched. Wheel position/size/spin timing untouched. No player-facing copy changes.

## What to verify

- Merchant extra / facing / wheel idle show the approved redesign (hat + scale read), crisp Nearest, no blur.
- Trapper extra / facing / wheel idle show the approved redesign (grin + trap), crisp Nearest, no blur.
- Merchant slash cut-in plays f0→f5; f0–f4 feel snappy (~60 ms), f5 holds (~160 ms) as the finish pose.
- Trapper slash cut-in plays f0→f5 with the same 60 / 160 pacing; finish pose readable.
- Combat wheel rect does not move or resize during either slash cut-in.
- No player-facing copy changes; never show the word "Tier".

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress; seat Merchant on the wheel (facing or hover) | Redesigned facing/wheel idle; seat footprint unchanged | 01-merchant-wheel-facing.png |
| 02 | fight | Spin onto Merchant; capture mid slash, prefer f5 hold | Hat/scale slash readable; f5 finish pose held | 02-merchant-slash-f5.png |
| 03 | fight | Seat Trapper on the wheel | Redesigned facing/wheel idle; trap readable | 03-trapper-wheel-facing.png |
| 04 | fight | Spin onto Trapper (or force ability slash); capture f5 hold | Grin + trap slash; f5 finish pose held | 04-trapper-slash-f5.png |
| 05 | fight | Same fight before/after either slash | Wheel rect identical vs idle fight frame | 05-wheel-geometry-lock.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the word "Tier".

## Outbox path

`playtest/repot/outbox/REQ-20261226-merchant-trapper-redesign/`
