---
id: REQ-20260101-unlock-strip
status: open
priority: high
branch: cursor/unlock-strip-trunk-spotlight-34ae
created: 2027-01-01T18:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: Will unlock reveal (rest notch) + Pool 1 / bucket reveal via F5 → Brand New / Middle Progress
---

# Unlock reveal — strip trunk, spotlights, under-card caption

Nathan's Jan 1 design: on Will reveal + Pool 1 bucket reveal, remove monster spotlights, Heirloom Trunk (keep `assets/ui/unlock/trunk_open.png` unused), and the under-card caption line. Keep Will road bar, counters, card flip/swell, hover, sounds, Got it / Onward.

Cloud agent cannot F5. xvfb/opengl3 shots are in
`playtest/repot/outbox/REQ-20260101-unlock-strip/shots/` and
`/opt/cursor/artifacts/unlock-strip/`.

## What to verify

- Will settled: item + monster face-up; no trunk; no overhead beam / floor ellipse / cone; no soft halo behind monster art beyond the sprite itself; no caption under the cards ("New threats…", "New finds…", "Unlock N of 77" under cards).
- Will mid-flip: cards swell/flip in place (no fly-out from a chest).
- Pool 1 settled: full Items/Monsters board, no trunk, no stage spotlights, Onward present.
- Will road bar + Items/Monsters counters still present on Will.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | will | settled item+monster | no trunk/spotlight/caption; bar+counters+Got it | after_will_settled.png |
| 02 | will | mid-flip | no trunk fly-out | after_will_mid_flip.png |
| 03 | pool1 | settled | no trunk/spotlights | after_pool1_settled.png |
| 04 | will | before (base) | comparison with trunk+spotlight+caption | before_will_settled.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
