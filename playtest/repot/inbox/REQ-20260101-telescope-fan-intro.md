---
id: REQ-20260101-telescope-fan-intro
status: open
priority: high
pr:
tip_sha: 8985d4644
branch: playtest/latest
created: 2027-01-01T20:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Continue → enter a campaign dungeon (first delve and a later one)
---

# Telescope-fan dungeon intro (concept A)

Replaces the stone-slam nest with the 2.00s telescope fan + keystone finish. Live dungeon wedges (real monsters/stats) swing in clockwise; brass rim chase + hub Sprout drop; stone dust; then the normal seated wheel. Wheel rect stays put. Spin stays 1.56s.

## What to verify

- Wheel Control never moves or resizes (gameplay box ~x=543 y=16 594×594, center 840,313) during or after the intro.
- Wedge 0 (top) reveals radially from the hub; wedges 1–5 swing clockwise from −60° into their seats, clipped to the emerged sector.
- Wedges show the **live** dungeon seats (monsters, HP, badges), not a static PNG.
- Brass rim chase with rivet glints, then fades back to wood; hub Sprout keystone drops (scale 0.35→1, y −18→0); stone dust puffs; no white flash / explosion / glow burst.
- Reduce-motion snaps to the seated wheel.
- First dungeon and a later dungeon both play the intro; fewer than 6 monsters still fans cleanly (empty seats OK).
- Spin is still 1.56s cubic in-out. No old stone-crunch on this intro.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | dungeon | ~0.12s into intro | top wedge emerging radially; other seats empty/absent | 01-wedge0-radial.png |
| 02 | dungeon | ~0.70s | several wedges seated; one mid-swing | 02-fan-mid.png |
| 03 | dungeon | ~1.55s | full fan; brass rim chase / glint visible | 03-brass-chase.png |
| 04 | dungeon | ~1.75s | hub Sprout dropping / just landed; dust OK | 04-hub-keystone.png |
| 05 | dungeon | after 2.00s / ready | seated live wheel; Take available; rect unchanged | 05-seated-ready.png |

## Pass criteria

- All rows shot at 1680×1040 from the real player path (not only the headless capture).
- Cloud left staged captures under `design/audit-shots/cursor/telescope_fan_intro_staged.gif` and `…_keyframes_staged.png` (also copied to `/opt/cursor/artifacts/`).

## Outbox path

`playtest/repot/outbox/REQ-20260101-telescope-fan-intro/`
