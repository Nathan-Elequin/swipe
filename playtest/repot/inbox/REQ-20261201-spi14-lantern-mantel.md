---
id: REQ-20261201-spi14-lantern-mantel
status: open
priority: normal
pr: pending
tip_sha: d791dbebbdee
branch: cursor/spi14-lantern-mantel-nib-2e3d
created: 2026-12-01T22:50:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: cabin main (fireplace) via F5 playtest hub → Continue with Abyss unlocked / Cinder 5/5 save, or cheat to queue tithe ceremony
---

# SPI-14 PR2 — Grandpa's Lantern mantel + Nib unlock beat

Cloud ship: dedicated fireplace mantel (always present), large PLACEHOLDER lantern when owned, unlock pans to main with Nib arrow + new copy. Grant rules unchanged (Verdant-only, six-slot). Headless selftest only on cloud — local F5 shots needed.

## What to verify

- Mantel shelf pad is visible in cabin main even before the lantern unlocks (separate from right-wall pegboard).
- After unlock / when owned: large magenta PLACEHOLDER lantern on mantel (>2× peg icons), easy to click; pegboard does not show a tiny toggled-on lantern.
- Unlock beat: pan to main, arrow at mantel, Nib lines 1→2 (while pointing)→3 (“already lit”).
- Verdant full-start still grants lantern as one of six; Crystal+ / mid-map do not.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | main | cabin before lantern owned | mantel shelf pad present near fireplace; pegboard empty of lantern | 01-mantel-empty.png |
| 02 | main | after ceremony / owned | large PLACEHOLDER lantern on mantel; pegboard still no lantern icon | 02-mantel-lantern.png |
| 03 | main | mid unlock beat if catchable | Nib talk + arrow aimed at mantel lantern | 03-nib-arrow.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- PLACEHOLDER art is obviously temporary (magenta / label).
- Pegboard is not the confusing tiny toggled-on lantern.

## Outbox path

`playtest/repot/outbox/REQ-20261201-spi14-lantern-mantel/`
