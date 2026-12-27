---
id: REQ-20261227-cursed-soup-sfx
status: open
priority: normal
branch: cursor/cursed-soup-sfx-a906
pr: 1032
tip_sha: 481f8f101
created: 2026-12-27T22:10:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: Rest Area soup pot (F5 playtest hub → Middle Progress / Continue into a delve → leave a dungeon with curses in hand)
---

# Cursed soup landing SFX

Six curse duds and a cursed Bag of Holding play distinct soup-landing sounds (Pixel WAVs). Gameplay, pips, and toss timing are unchanged.

## What to verify

- Click the soup pot (manual toss) with Spider Egg, Toll, Rust, Blood Pact, Exhaustion, and Gelatinous Cube curse in the haul: each lands with its own sound (not the generic dud).
- A non-curse token (Marble / shard) still uses the generic dud.
- A cursed Bag of Holding (captured a monster) plays the new bag soup sound instead of the normal item pop, and still pays pips.
- An empty / normal Bag of Holding still uses the normal item pop.
- Blocked-portal auto-soup vortex uses the same per-item cues.

## Screenshots required

none — verify by ear in F5; optional one still of the Rest haul with a curse visible if useful for the outbox note.

## Pass criteria

- Each of the six curses has a distinct landing cue once per item on both manual and vortex paths.
- Cursed Bag of Holding: new cue; normal Bag of Holding: unchanged.
- Tokens / unknown curses: generic `cabin.soup_dud`.
- No change to +0 floats, pips, or toss timing.

## Outbox path

`playtest/repot/outbox/REQ-20261227-cursed-soup-sfx/`
