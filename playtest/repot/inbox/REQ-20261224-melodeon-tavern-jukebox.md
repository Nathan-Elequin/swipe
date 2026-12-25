---
id: REQ-20261224-melodeon-tavern-jukebox
status: open
priority: high
branch: cursor/melodeon-tavern-jukebox-5c55
created: 2026-12-25T00:15:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → cabin fireplace → click Snatchwick Melodeon (radio)
---

# Snatchwick Melodeon — Storybook Tavern Jukebox (Option C)

Nathan's locked Visual Picker Batch 4 redesign. Warm dark oak cabinet, brass horns/trim, glowing track cards, Gloria firefly lantern with bobbing glow, and a brass power-flow conduit that pulses while Music is audible. Nunito for track list / dials / UI; Crimson Pro Bold for jukebox + track titles. Station selection, volumes 0–100, mute/power-dim, and cabin return unchanged. No player-facing copy edits.

## What to verify

- Melodeon opens as an oak + brass tavern jukebox (not the old flat radio_close plate alone).
- Gloria sits in a lantern/jar on the left and visibly bobs / glows.
- Brass conduit from the jar into the mechanism shows a marching firefly glow **while Music (and Master) are above 0**; glow dims when Music is muted to 0.
- Four glowing track cards list the existing station names; click selects that bed; L/R arrows still step.
- Crimson title reads the existing `radio.title` line; selected track header uses Crimson; dials / Done use Nunito.
- Master / Music / SFX dials still show 0–100 with +/−; no Ambience dial; Done closes back to cabin.
- Never show the word "Tier".

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | cabin radio | open Melodeon at default station, Music > 0 | Oak cabinet + brass horns; Gloria in jar; conduit glowing; four track cards; Crimson titles | 01-melodeon-open-playing.png |
| 02 | cabin radio | click second track card | That card selected / glowing; now-playing title updates; needle moves | 02-track-card-select.png |
| 03 | cabin radio | set Music dial to 0 | Conduit glow off / dim; track cards muted look; readout 0 | 03-music-muted-power-off.png |
| 04 | cabin radio | raise Music; press Right tuner | Next station; conduit glowing again; L/R arrows correct | 04-tuner-step-powered.png |
| 05 | cabin radio | hover Gloria jar | Gloria tip readable above chrome; jar still reads as lantern | 05-gloria-hover.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-melodeon-tavern-jukebox/`
