---
id: REQ-20261226-wave3b-frog-fungal-rustbucket
status: open
priority: high
branch: feat/wave3b-frog-fungal-rustbucket-v2
created: 2026-12-26T08:00:00Z
created_by: claude-code
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress (or Continue) → fight with Poison Frog, Fungal Colony and Rust Bucket on the wheel
---

# Wave B — Poison Frog, Fungal Colony, Rust Bucket: full redesign + 6-frame slash hold + own cut-in sounds

Nathan-approved Wave B redesign packs wired on this branch: Poison Frog (`poison_frog`), Fungal Colony (`fungal_colony`) and the upside-down Block-steel Rust Bucket (`rust_bucket`). 57 PNGs (slash f0–f5 + base, facing idle f0–f3, wheel idle/breathe/base, extra portraits) and 3 Ogg Vorbis cut-in sounds (`assets/sfx/<id>_slash.ogg`). Slash pacing: frames 0–4 at 60 ms, frame 5 held at 160 ms. Each monster's cut-in now plays its own sound at snap-in (cue `mon.slash.<id>`, 6 dB under file level to sit with the other ability sounds, the same as Wave A); if that file ever fails to load the older ability sound plays instead. Damsel timing and all other monsters untouched. Wheel position/size/spin timing untouched. No player-facing copy changes. Headless agent cannot F5 or listen — Cherry shoots and listens on this PR branch (or `playtest/latest` after merge).

## How to play it

- godot-mcp real player input only: clicks and key presses sent through godot-mcp, the way a player would. No dev hooks, no cheat codes, no direct state edits, and never OS-level mouse or keyboard.
- Fresh save, window at 1680×1040.

## What to verify

- Poison Frog extra / facing / wheel idle show the approved redesign, crisp Nearest, no blur.
- Fungal Colony extra / facing / wheel idle show the approved redesign, crisp Nearest, no blur.
- Rust Bucket extra / facing / wheel idle show the approved upside-down Block-steel bucket, crisp Nearest, no blur; it reads as upside-down on purpose in every view, and is not clipped by the seat or the facing stage.
- Each slash cut-in plays f0→f5; f0–f4 feel snappy (~60 ms), f5 holds (~160 ms) as the finish pose. The portrait does not jump or resize between frames.
- Each cut-in plays that monster's new sound once at snap-in: no double trigger, no clipping, not louder than neighbouring ability sounds (Goblin, Merchant) or the Wave A sounds (Admirer, Wraith, Ohhhhhgr). The family sound on the slash-out still plays as before.
- Fungal Colony's cut-in can come up on several Spins in a row, and Poison Frog's on a Spin and again on a hit: repeated cut-ins of the same monster in one dungeon (double speed) still show the f5 finish pose and still sound clean, with no pile-up of the same sound.
- Combat wheel rect does not move or resize during any of the three slash cut-ins.
- No player-facing copy changes; monster ranks read Minion / Elite / Boss only, no retired rank words.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress; seat Poison Frog on the wheel (facing or hover) | Redesigned facing/wheel idle; seat footprint unchanged | 01-poison-frog-wheel-facing.png |
| 02 | fight | Trigger Poison Frog's ability cut-in (Spin onto it, or hit it); capture mid slash, prefer f5 hold | Slash readable; f5 finish pose held | 02-poison-frog-slash-f5.png |
| 03 | fight | Seat Fungal Colony on the wheel (facing or hover) | Redesigned facing/wheel idle; nothing clipped; seat footprint unchanged | 03-fungal-colony-wheel-facing.png |
| 04 | fight | Trigger Fungal Colony's ability cut-in (Spin with it on the wheel); capture f5 hold | Slash readable; f5 finish pose held | 04-fungal-colony-slash-f5.png |
| 05 | fight | Seat Rust Bucket on the wheel (facing or hover) | Upside-down Block-steel bucket facing/wheel idle; nothing clipped; seat footprint unchanged | 05-rust-bucket-wheel-facing.png |
| 06 | fight | Trigger Rust Bucket's ability cut-in (as it enters the wheel); capture f5 hold | Slash readable; f5 finish pose held | 06-rust-bucket-slash-f5.png |
| 07 | fight | Same fight before/after any of the three slashes | Wheel rect identical vs idle fight frame | 07-wheel-geometry-lock.png |
| 08 | journal / board | Open each of the three monsters' card or journal page | Redesigned portrait; crisp Nearest | 08-portraits.png |

## Listening check (no screenshot)

| id | setup | expect |
|----|-------|--------|
| A1 | Poison Frog cut-in, sound on | New Poison Frog sound once at snap-in; level sits with other ability sounds |
| A2 | Fungal Colony cut-in, sound on | New Fungal Colony sound once at snap-in; level sits with other ability sounds |
| A3 | Rust Bucket cut-in, sound on | New Rust Bucket sound once at snap-in; level sits with other ability sounds |
| A4 | Two Fungal Colony cut-ins on back-to-back Spins, sound on | Each plays once; no stacking, no clipping |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id (01–08, A1–A4) pass/fail with one line of evidence.
- No retired rank words on screen.

## Outbox path

`playtest/repot/outbox/REQ-20261226-wave3b-frog-fungal-rustbucket/`
