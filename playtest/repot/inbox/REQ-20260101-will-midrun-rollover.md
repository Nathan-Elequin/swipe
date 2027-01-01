---
id: REQ-20260101-will-midrun-rollover
status: open
priority: high
branch: cursor/will-midrun-rollover-c739
tip_sha: 45655998
created: 2027-01-01T18:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → fight until Grandpa's Will fills a seal (or load this branch and run the shot script)
---

# Will mid-run rollover + full-road strip

When the in-run Will bar fills, it stamps the wax seal, plays that notch's quick item+monster tease, then rolls over and keeps filling toward the next notch with leftover points. Area seals crack and recolour; a thin full-road strip sits under the bar with a you-are-here marker. Home / rest still own the real open (`shown`).

## What to verify

- Bar no longer pins forever at a full seal mid-run.
- Crossing one seal: stamp → tease → leftover share on the next trough; one waiting pip.
- Crossing an area seal: crack burst, fill colour becomes that area's stretch colour, line says go home to enter.
- Multi-notch gain: each seal gets its own quick tease back to back.
- Thin full-road under the bar shows area colours + Unlock X of Y + you-are-here marker.
- Wheel and hand stay clear; no ticking during fights; rest/defeat still stop the tease.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Will strip docked; points one short of the next seal | Bar nearly full; road strip visible under it | 01_before_fill.png |
| 02 | fight | Bar at full seal mid-stamp | Wax seal pressed / kicked on the tip | 02_stamp.png |
| 03 | fight | After rollover with leftover points | Bar reset onto the next trough with partial fill; waiting pip(s) | 03_after_rollover.png |
| 04 | fight | Area-opening seal just crossed | Seal cracked; fill recoloured; go-home area line | 04_area_seal_burst.png |
| 05 | fight | Settled after area seal | Full-road strip with you-are-here marker; Unlock count readable | 05_full_road_strip.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20260101-will-midrun-rollover/`

## Cloud note

Rendered frames also land from `scripts/dev/will_midrun_rollover_shots.gd` under xvfb + opengl3 into `design/audit-shots/cursor/will-midrun-rollover/`. Local Cherry still fulfills this inbox with godot-mcp when draining.
