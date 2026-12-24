---
id: REQ-20261224-hex-one-per-landing
status: open
priority: normal
tip_sha: f207f8ac3
branch: cursor/hex-one-per-landing-b274
created: 2026-12-24T22:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with two Hex copies
---

# Hex one-per-landing stall flash

Only one ready Hex fires per landing; a second Hex at 0 stays in hand and keeps the primed mint flash until the next Spin.

## What to verify

- Two Hexes both at 0: first landing Defeats with only one Hex; the other stays on the hotbar at 0.
- The stalled Hex keeps the mint/ready flash (`hex_good`) while at 0.
- Next Spin onto a live monster (after Poison) spends that stalled Hex alone.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | two Hexes at `hex_n` 0 after countdown, before fire | both cards show primed mint flash; neither discarded yet | 01-both-primed.png |
| 02 | fight | after first Hex fires on a live landing | one Hex gone/spent; other still on hotbar at 0 with mint flash | 02-stalled-at-zero.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-hex-one-per-landing/`
