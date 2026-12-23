---
id: REQ-20261223-wave15-opening-cutscene
status: open
priority: high
branch: art/wave1-5-opening-cutscene
created: 2026-12-23T08:15:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: Brand New → intro p1–p3 (will + seal glint) → road approach/ambush → arrive; or Journal memory thumbs for intro panels
---

# Wave 1.5 Opening Cutscene overhaul plates

Staged 1280×720 (strict 4× Nearest from 320×180) stills for intro p1–p5, road ambush, and wax-seal glint frames (`intro_p3_seal_f0`…`f3`). Imports: lossless, no mipmaps; runtime `TEXTURE_FILTER_NEAREST`. No copy / campaign / save changes.

## What to verify

- Intro p1–p3 stills are the new Wave 1.5 plates inside the existing frame; crisp Nearest (no blur).
- Panel 3 shows live `will.title` / `will.sign` text inside the parchment zones (not on desk wood); wax seal glints via `intro_p3_seal_f0`…`f3`.
- Road approach (`intro_p4`) and ambush (`intro_ambush`) use the new plates; no doubled Sprout/monster overlays.
- Arrive splash still uses live cabin exterior (not framed `intro_p5`); `intro_p5.png` remains available for journal/memory if wired.
- No player-facing copy regressions; Will overlay still reads from existing keys.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | intro | Brand New → panel 1 | New loft still; frame/caption/Autoplay; Nearest crisp; no doubled Sprout | 01-intro-p1.png |
| 02 | intro | Same run → panel 2 | New knock still; Nib bust on his line; no doubled cast | 02-intro-p2.png |
| 03 | intro | Same run → panel 3 will | New will desk; title + signature text on parchment; seal glint loop visible | 03-intro-p3-will.png |
| 04 | road | Approach caption | New road approach; framed; no sprite overlay | 04-road-approach.png |
| 05 | road | Ambush settle / choice | New ambush under Yes/Skip; buttons unchanged | 05-road-ambush-choice.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261223-wave15-opening-cutscene/`
