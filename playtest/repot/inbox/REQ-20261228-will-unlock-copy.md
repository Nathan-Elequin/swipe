---
id: REQ-20261228-will-unlock-copy
status: open
priority: high
branch: cursor/will-unlock-copy-6e7c
created: 2026-12-28T06:55:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New or Continue into cabin; or Ctrl+F9 Will unlock Review Reel
---

# Grandpa's Will unlock copy (cabin / map / return)

When Grandpa's Will is on, cabin / map / return-home text should explain Will unlocks — not filling 5-item cabinets or pulling levers.

## What to verify

- Will parchment **cover** (not the ledger folio) paragraphs 3–4 talk about filling the Will and gold seals, not "Cabinet is full." Ctrl+F9 stop 1 must force cover even if the save already read the Will.
- After keys unlock rooms, Nib's continue-mission line names Grandpa's Will (not trophy-cabinet unlock).
- Held map with Crystal still locked: no lever/cabinet unlock tip; Endless sealed tip says clear Shadow Abyss.
- Rest locked arch is **actually shut** (no swirl); its real hover tip uses `rope.shut` / `rope.shut.sub` Will language — not a caption-only fake. No cabinet 2/5 chip and no floor loot shelf of boots.
- Will Hall board is rarity shelves (Commons / Uncommons / Rares), not five lights + lever — and Grandpa's Map from the prior stop must be closed so the board is visible.
- Ctrl+F9 Review Reel steps: Will cover → locked rest arch + live tip → locked map → Will Hall board → return-home continue-mission line. Each stop closes overlays from the previous one.


## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | cabin Will | Ctrl+F9 stop 1 or open Will from Front Room | paragraphs 3–4 mention Will / gold seals; no "Cabinet is full" | 01-will-parchment.png |
| 02 | rest | Ctrl+F9 stop 2 or locked arch below Verdant | tip says fill Grandpa's Will / bring new items home | 02-locked-arch.png |
| 03 | held map | Ctrl+F9 stop 3; only Verdant open | Crystal locked; Endless sealed tip = clear Abyss (not lever) | 03-map-locked.png |
| 04 | Will Hall | Ctrl+F9 stop 4 | rarity collection board, no lever teach | 04-will-hall.png |
| 05 | Front Room | Ctrl+F9 stop 5 (return mission) | Nib talk bar is open on screen with Grandpa's Will continue-mission line (not caption-only; not trophy cabinet) | 05-return-mission.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG.
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261228-will-unlock-copy/`
