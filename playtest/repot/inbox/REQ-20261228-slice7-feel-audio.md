---
id: REQ-20261228-slice7-feel-audio
status: open
priority: high
pr: 1046
tip_sha: 44e479c9a03c9031f7f9d6b99c39748e82f52d4c
branch: cursor/slice7-feel-audio-fbe2
created: 2026-12-28T09:45:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → enter a dungeon fight (or Ctrl+F9 Will reel and Space to Slice 7 stops)
---

# Slice 7 feel + audio variety

Dungeon-start eye flow, item hover target pop/soften, Full-Block hover preview, Will save glint / Rare spend beat, and audio variety (no new assets). Visual QA for the Slice 7 PR.

## What to verify

- Entering a dungeon: wheel monsters settle first, then the opening six fan into the hotbar (~0.3 s focus beat).
- Hover an Attack item (e.g. Cleaver): targeted monsters pop; non-targets soften; leave hover restores normal.
- Hover Shield when Block would fully soak the facing Attack: Block pip shows shield-shatter highlight + soft chime; nothing spends.
- With Grandpa's Will on, unpaid hand items show a warm wax-seal glint; spending Sledgehammer plays a weightier sacrifice beat.
- Reduce Motion: focus beat skips / lifts stay muted; no golden keyword blink reused for these cues.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Enter dungeon / restage fight so wheel is seated, catch the moment before or as the opening six land | Wheel visible first; hotbar fan follows after a short settle | 01-dungeon-eye-flow.png |
| 02 | fight | Six monsters seated; hover Cleaver (or another Attack that targets the face) | Facing / targeted seat brighter / lifted; other seats softer | 02-item-hover-pop.png |
| 03 | fight | Block 0, face Goblin (Attack 3), hover Shield | Block pip ice/shatter highlight visible; hand unchanged | 03-full-block-hover.png |
| 04 | fight | Will-on (or Ctrl+F9 Slice 7 Rare/Will stop); Sledgehammer + other finds in hand | Warm wax-seal glint on unpaid items; optional after-spend frame if Rare was used | 04-will-glint-rare.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Prefer Ctrl+F9 → Space through Will stops until Slice 7 captions if staging by hand is awkward.

## Outbox path

`playtest/repot/outbox/REQ-20261228-slice7-feel-audio/`
