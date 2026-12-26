---
id: REQ-20261226-wave3c-scaredcrow-goblin-egg-bushido
status: open
priority: high
branch: feat/wave3c-scaredcrow-goblin-egg-bushido-v3
created: 2026-12-26T09:00:00Z
created_by: claude-code
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress (or Continue) → fight with Scaredcrow, Goblin, Phoenix Egg and Bushido on the wheel
---

# Wave C — Scaredcrow, Goblin, Phoenix Egg, Bushido: full redesign + 6-frame slash hold + own cut-in sounds

Nathan-approved Wave C redesign packs wired on this branch: the headless-pole Scaredcrow (`scaredcrow`), Goblin (`goblin`), Phoenix Egg with the board-matched hatch (`phoenix_egg`) and Bushido (`bushido`). 76 PNGs (slash f0–f5 + base, facing idle f0–f3, wheel idle/breathe/base, extra portraits) and 4 Ogg Vorbis cut-in sounds (`assets/sfx/<id>_slash.ogg`). Slash pacing: frames 0–4 at 60 ms, frame 5 held at 160 ms. Each monster's cut-in now plays its own sound at snap-in (cue `mon.slash.<id>`, 6 dB under file level to sit with the other ability sounds, the same as Wave A and Wave B); if that file ever fails to load the older ability sound plays instead. Damsel timing and all other monsters untouched. Wheel position/size/spin timing untouched. No player-facing copy changes. Headless agent cannot F5 or listen — Cherry shoots and listens on this PR branch (or `playtest/latest` after merge).

## How to play it

- godot-mcp real player input only: clicks and key presses sent through godot-mcp, the way a player would. No dev hooks, no cheat codes, no direct state edits, and never OS-level mouse or keyboard.
- Fresh save, window at 1680×1040.

## What to verify

- Scaredcrow extra / facing / wheel idle show the approved headless-pole redesign, crisp Nearest, no blur; the pole reads as headless on purpose in every view, and is not clipped by the seat or the facing stage.
- Goblin extra / facing / wheel idle show the approved redesign, crisp Nearest, no blur.
- Phoenix Egg extra / facing / wheel idle show the approved redesign, crisp Nearest, no blur; the hatch in the cut-in matches the egg shown on the board.
- Bushido extra / facing / wheel idle show the approved redesign, crisp Nearest, no blur.
- Each slash cut-in plays f0→f5; f0–f4 feel snappy (~60 ms), f5 holds (~160 ms) as the finish pose. The portrait does not jump or resize between frames.
- Each cut-in plays that monster's new sound once at snap-in: no double trigger, no clipping, not louder than neighbouring ability sounds (Ogre, Merchant) or the Wave A and Wave B sounds (Admirer, Wraith, Ohhhhhgr, Poison Frog, Fungal Colony, Rust Bucket). The family sound on the slash-out still plays as before.
- Bushido's cut-in comes up after every Item used while facing it, and Goblin's each time an Attack does nothing to it: repeated cut-ins of the same monster in one dungeon (double speed) still show the f5 finish pose and still sound clean, with no pile-up of the same sound.
- Scaredcrow's cut-in is followed by its Flee, and Phoenix Egg's by the hatch into Phoenix: the new cut-in sound and the Flee / hatch sounds that follow do not trample each other.
- Combat wheel rect does not move or resize during any of the four slash cut-ins.
- No player-facing copy changes; monster ranks read Minion / Elite / Boss only, no retired rank words.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress; seat Scaredcrow on the wheel (facing or hover) | Headless-pole facing/wheel idle; nothing clipped; seat footprint unchanged | 01-scaredcrow-wheel-facing.png |
| 02 | fight | Trigger Scaredcrow's ability cut-in (Use an Item while facing it); capture mid slash, prefer f5 hold | Slash readable; f5 finish pose held | 02-scaredcrow-slash-f5.png |
| 03 | fight | Seat Goblin on the wheel (facing or hover) | Redesigned facing/wheel idle; seat footprint unchanged | 03-goblin-wheel-facing.png |
| 04 | fight | Trigger Goblin's ability cut-in (Attack it); capture f5 hold | Slash readable; f5 finish pose held | 04-goblin-slash-f5.png |
| 05 | fight | Seat Phoenix Egg on the wheel (facing or hover) | Redesigned facing/wheel idle; nothing clipped; seat footprint unchanged | 05-phoenix-egg-wheel-facing.png |
| 06 | fight | Trigger Phoenix Egg's ability cut-in (Defeat it); capture f5 hold | Hatch readable and matching the board egg; f5 finish pose held | 06-phoenix-egg-slash-f5.png |
| 07 | fight | Seat Bushido on the wheel (facing or hover) | Redesigned facing/wheel idle; seat footprint unchanged | 07-bushido-wheel-facing.png |
| 08 | fight | Trigger Bushido's ability cut-in (Use an Item while facing it); capture f5 hold | Slash readable; f5 finish pose held | 08-bushido-slash-f5.png |
| 09 | fight | Same fight before/after any of the four slashes | Wheel rect identical vs idle fight frame | 09-wheel-geometry-lock.png |
| 10 | journal / board | Open each of the four monsters' card or journal page | Redesigned portrait; crisp Nearest | 10-portraits.png |

## Listening check (no screenshot)

| id | setup | expect |
|----|-------|--------|
| A1 | Scaredcrow cut-in, sound on | New Scaredcrow sound once at snap-in; level sits with other ability sounds; Flee sound after it still clean |
| A2 | Goblin cut-in, sound on | New Goblin sound once at snap-in; level sits with other ability sounds |
| A3 | Phoenix Egg cut-in, sound on | New Phoenix Egg sound once at snap-in; level sits with other ability sounds; hatch after it still clean |
| A4 | Bushido cut-in, sound on | New Bushido sound once at snap-in; level sits with other ability sounds |
| A5 | Two Bushido cut-ins from back-to-back Item uses, sound on | Each plays once; no stacking, no clipping |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id (01–10, A1–A5) pass/fail with one line of evidence.
- No retired rank words on screen.

## Outbox path

`playtest/repot/outbox/REQ-20261226-wave3c-scaredcrow-goblin-egg-bushido/`
