---
id: REQ-20261226-wave3a-admirer-wraith-ohhhhhgr
status: open
priority: high
branch: feat/wave3a-admirer-wraith-ohhhhhgr-v2
created: 2026-12-26T06:30:00Z
created_by: claude-code
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress (or Continue) → fight with Admirer, Wraith and Ohhhhhgr on the wheel
---

# Wave A — Admirer, Wraith, Ohhhhhgr: full redesign + 6-frame slash hold + own cut-in sounds

Nathan-approved Wave A redesign packs wired on this branch: Admirer (`admirer`), close-bust Wraith (`wraith`) and peaceful god Ohhhhhgr (`ohhhhhgr`). 57 PNGs (slash f0–f5 + base, facing idle f0–f3, wheel idle/breathe/base, extra portraits) and 3 Ogg Vorbis cut-in sounds (`assets/sfx/<id>_slash.ogg`). Slash pacing: frames 0–4 at 60 ms, frame 5 held at 160 ms. Each monster's cut-in now plays its own sound at snap-in (cue `mon.slash.<id>`, 6 dB under file level to sit with the other ability sounds); if that file ever fails to load the older ability sound plays instead. Damsel timing and all other monsters untouched. Wheel position/size/spin timing untouched. No player-facing copy changes. Headless agent cannot F5 or listen — Cherry shoots and listens on this PR branch (or `playtest/latest` after merge).

## What to verify

- Admirer extra / facing / wheel idle show the approved redesign, crisp Nearest, no blur.
- Wraith extra / facing / wheel idle show the approved close-bust redesign, crisp Nearest, no blur; the bust is not clipped by the seat or the facing stage.
- Ohhhhhgr extra / facing / wheel idle show the approved peaceful-god redesign, crisp Nearest, no blur.
- Each slash cut-in plays f0→f5; f0–f4 feel snappy (~60 ms), f5 holds (~160 ms) as the finish pose. The portrait does not jump or resize between frames.
- Each cut-in plays that monster's new sound once at snap-in: no double trigger, no clipping, not louder than neighbouring ability sounds (Goblin, Merchant). The family sound on the slash-out still plays as before.
- A second cut-in of the same monster in one dungeon (plays at double speed) still shows the f5 finish pose and still sounds clean.
- Combat wheel rect does not move or resize during any of the three slash cut-ins.
- No player-facing copy changes; never show the word "Tier".

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress; seat Admirer on the wheel (facing or hover) | Redesigned facing/wheel idle; seat footprint unchanged | 01-admirer-wheel-facing.png |
| 02 | fight | Trigger Admirer's ability cut-in; capture mid slash, prefer f5 hold | Slash readable; f5 finish pose held | 02-admirer-slash-f5.png |
| 03 | fight | Seat Wraith on the wheel (facing or hover) | Close-bust facing/wheel idle; nothing clipped; seat footprint unchanged | 03-wraith-wheel-facing.png |
| 04 | fight | Trigger Wraith's ability cut-in (defeat it); capture f5 hold | Slash readable; f5 finish pose held | 04-wraith-slash-f5.png |
| 05 | fight | Seat Ohhhhhgr on the wheel (facing or hover) | Peaceful-god facing/wheel idle; seat footprint unchanged | 05-ohhhhhgr-wheel-facing.png |
| 06 | fight | Trigger Ohhhhhgr's ability cut-in; capture f5 hold | Slash readable; f5 finish pose held | 06-ohhhhhgr-slash-f5.png |
| 07 | fight | Same fight before/after any of the three slashes | Wheel rect identical vs idle fight frame | 07-wheel-geometry-lock.png |
| 08 | journal / board | Open each of the three monsters' card or journal page | Redesigned portrait; crisp Nearest | 08-portraits.png |

## Listening check (no screenshot)

| id | setup | expect |
|----|-------|--------|
| A1 | Admirer cut-in, sound on | New Admirer sound once at snap-in; level sits with other ability sounds |
| A2 | Wraith cut-in, sound on | New Wraith sound once at snap-in; level sits with other ability sounds |
| A3 | Ohhhhhgr cut-in, sound on | New Ohhhhhgr sound once at snap-in; level sits with other ability sounds |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id (01–08, A1–A3) pass/fail with one line of evidence.
- Never show the word "Tier".

## Outbox path

`playtest/repot/outbox/REQ-20261226-wave3a-admirer-wraith-ohhhhhgr/`
