---
id: REQ-20261217-plague-doctor-clockwise
status: open
priority: normal
tip_sha: 22353315
branch: cursor/plague-doctor-clockwise-sweep-562f
created: 2026-12-17T06:55:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Continue into a fight with Plague Doctor not facing (seat index ≠ 0)
---

# Plague Doctor Outbreak clockwise sweep

Outbreak radiate lines should walk true clockwise from the seat after the Doctor, not array index 0..n-1. Same targets and +1 Poison; only order/VFX sequence changes.

## What to verify

- With Plague Doctor alive and not silenced, Spin once.
- Poison beams leave the Doctor toward the hub first (player), then around the wheel clockwise starting at the next seat after him.
- When he is not at seat 0, the first monster hit is not seat 0 unless that seat is the one clockwise of him.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Stage or deal a wheel where Plague Doctor sits at a non-zero seat; Spin | Outbreak lines leave him and walk clockwise around the wheel (not left-to-right by array index) | 01-outbreak-clockwise.png |

## Pass criteria

- Shot at 1680×1040 (or note if different).
- Clockwise start seat is readable from the frame / sequence, or note confirmed in F5.
- `RESULT.md` marks 01 pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-plague-doctor-clockwise/`
