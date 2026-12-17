---
id: REQ-20261217-junkie-hoarder
status: open
priority: normal
tip_sha: feb1ce5a
branch: cursor/junkie-elite-monster-c852
created: 2026-12-17T03:00:00Z
updated: 2026-12-17T03:20:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Junkie on the wheel
---

# Junkie (Hoarder) Elite — final art wire (stamp A + kept edge B)

Cloud ship of Elite monster Junkie with Pixel's final art (replacing magenta placeholders). Nathan's picks: hotbar mark = stamp A (`junkie_stamp.png` @ 18×18 top-right); Kept cue = sage bottom edge B (`junkie_kept_edge.png`).

## What to verify

- Junkie portrait / wheel seat / slash show final trash-can + tinfoil-hat art (not magenta)
- Commons while Junkie lives show the sage bottom edge bar (Kept cue B)
- After Using a Common, Junkie marks a hotbar item with stamp A (head badge), not Beggar's face
- Pick plays lid-clank VFX + `junkie_pick` SFX; On Spin transform plays swirl VFX + `junkie_transform` SFX over the Merchant flip
- Silencing Junkie hides mark + kept edge; Commons no longer Keep from his aura
- Stamp B/C and kept lock A are NOT in the build

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Junkie on wheel, Commons in hand | Sage edge on Commons; final Junkie seat art | 01-junkie-kept-edge-art.png |
| 02 | fight | Use a Common while Junkie lives | Stamp A on marked hotbar item; Common Keeps | 02-junkie-stamp-a-mark.png |
| 03 | fight | After a Common Used, Spin | Marked item transforms with swirl VFX into last Common | 03-junkie-spin-transform.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-junkie-hoarder/`
