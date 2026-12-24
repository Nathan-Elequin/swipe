---
id: REQ-20261224-defeat-recap-scorecard
status: open
priority: high
branch: cursor/defeat-recap-scorecard-6bf7
created: 2026-12-24T22:20:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → die in a fight (or stage a fight and force HP to 0) to open Defeat Recap
---

# Defeat Recap — Option C Clean Run Scorecard

Restyles the defeat screen into a parchment/folio Run Scorecard with a compact top-right last-hit stamp, journal quote, red wax seal stamp-in + B.S. signature, Nunito body / Crimson Pro titles. Fight log moved top-left. No new player-facing copy strings; no "Tier".

## What to verify

- Settled defeat screen is a centered parchment scorecard at 1680×1040 (not a sprawling telemetry wall).
- Compact top-right stamp names the last hit (monster / Poison / item) with sprite when available.
- Journal quote still shows; red wax seal + `B.S.` sit at the foot of the scorecard.
- Fight log button is top-left (not colliding with the stamp).
- Limp home / Quick start and Report bug / Leave feedback still work.
- No player-facing "Tier" / invented RUN ENDED label.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | defeat | Die to a named monster (e.g. Mimic / Vampire); wait until buttons live | Parchment scorecard centered; quote + seal + B.S.; compact Defeated-by stamp top-right with killer name/sprite; Fight log top-left; Limp home / Quick start | 01-scorecard-settled.png |
| 02 | defeat | Same run; open Fight log | Log panel opens from the left without covering the stamp | 02-fight-log-open.png |
| 03 | defeat | Die to Poison (or stamp_kind poison) if easy to force | Stamp shows Poison (text OK without sprite); scorecard still clean | 03-stamp-poison.png |

## Pass criteria

- All rows shot at 1680×1040.
- Stamp is clearly top-right and compact (not a full-screen silhouette drama).
- Wax seal + B.S. readable at the bottom of the folio.
- No "Tier" in any shot.

## Outbox path

`playtest/repot/outbox/REQ-20261224-defeat-recap-scorecard/`
