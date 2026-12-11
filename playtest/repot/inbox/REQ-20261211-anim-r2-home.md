---
id: REQ-20261211-anim-r2-home
status: done
priority: high
tip_sha: 931d1167
branch: cursor/anim-r2-home-aba4
pr: 625
created: 2026-12-11T09:42:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Continue / Middle Progress → cabin (fireplace)
---

# Round 2 Lane A — Title + Cabin + Meta UI animations (#51–#74)

Cloud agent shipped juice for title logo/Nib, cabin doors/hotspots/cat/fire, trophy gild/claim/lever, journal/radio/drawer/will/sack/map/pack/draft overlays. No new PNGs. Real-player playthrough on Cherry via godot-mcp — no dev hooks / forced poses.

## What to verify

- Title: logo settles in once, then soft breath; Nib lantern bobs with warm halo; cleared biome windows twinkle and use emblem idle when frames fit.
- Cabin: chair/sack bump eases; sack dump shows wide land_dust ring; side doors swing on the hinge + warm spill; room pan overshoots then settles; hotspots scale on hover/press; locked hotspots rattle; cat breathes and pets spawn hearts; hearth embers drift while fire plays; Nib gasp/react hops; Nib watches trophy slots.
- Trophy: gild punches + gold sweep + light cascade + hand_glint; claim drops in with metal ring; lever pull thunks on f3.
- Overlays: journal/radio/drawer/will/sack open and close with scale/fade (not hard cuts); journal pages flip; radio needle eases; map stamp peel/press thunks; pack screen staggers in and cards fly between pool/bag; draft panel slides in with card flips + metal glint (wheel unchanged).
- Reduce Motion: loops/shakes/flashes early-out to end state or ≤0.12s fade.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title | F5 hub → title / new-game surface | logo present; Nib lantern lit; cleared windows sparkle if any | 01-title-alive.png |
| 02 | cabin main | Continue → fireplace | fire embers; hover a door (scale); locked door rattle if gated | 02-cabin-main.png |
| 03 | cabin hall | walk right to trophy hall | hover a claimed slot — Nib watch frame; pull lever or claim if available | 03-hall-trophy.png |
| 04 | journal | open journal from cabin | book opens with settle; flip a page | 04-journal-open.png |
| 05 | pack/draft | start a run → pack screen and/or challenge draft | pack stagger reveal or draft flip-in beside wheel | 05-pack-or-draft.png |

## Pass criteria

- Shots at 1680×1040 from a real F5 playthrough (godot-mcp), not editor FS.
- Each `expect` readable in the PNG without guessing.
- Wheel position/size/scale unchanged when draft is up.
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261211-anim-r2-home/`
