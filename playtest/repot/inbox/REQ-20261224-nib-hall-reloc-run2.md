---
id: REQ-20261224-nib-hall-reloc-run2
status: open
priority: high
branch: cursor/nib-hall-reloc-no-run2-d0b2
created: 2026-12-24T22:20:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New → finish Run 1 key-ring beat in cabin → Front Room with map
---

# Nib Trophy Hall relocate — not on Run 2 start

After the key-ring unlock, Nib's `"I'll keep watch in here from now on…"` (`nib.board.move.2`) must wait until the player enters the Trophy Hall. Starting Run 2 from the map must never fire that cabin dialogue over combat.

## What to verify

- After `key_ring_seen`, opening the map / starting Run 2 does **not** show `nib.board.move.1` / `nib.board.move.2` over the wheel.
- Entering Trophy Hall (`hall`) while `key_ring_seen` and `nib_in_hall` is still false plays Nib's hall walk-in once and sets `nib_in_hall`.
- Returning from a run into the Trophy Hall with the same flags also plays it once (if it has not already).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | After key ring, start Run 2 quickly from the map | Combat wheel only — no Nib cabin bubble / "I'll keep watch…" | 01-run2-no-cabin-dialog.png |
| 02 | hall | After key ring, pan/click into Trophy Hall before Run 2 (or land in hall after a run if 01 path skipped hall) | Nib hall relocate beat plays; idle in hall afterward | 02-hall-reloc-once.png |

## Pass criteria

- Row 01 has no cabin dialogue over combat.
- Row 02 shows the hall beat once; `nib_in_hall` sticks afterward.
- Shots at 1680×1040.

## Outbox path

`playtest/repot/outbox/REQ-20261224-nib-hall-reloc-run2/`
