---
id: REQ-20261217-anchor-item
status: open
priority: normal
branch: cursor/anchor-item-6675
created: 2026-12-17T03:50:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New or Middle Progress → Ashen Crypt delve (Pool 3) → draft Anchor, or stage via Roster/dev if needed
---

# Anchor item — Move / Petrify / stored Block

Cloud ship of the new Defense item **Anchor** (Pool 3 Ashen Crypt, tier 2). Placeholder art (`?` stand-in) until Pixel's pack lands in `/cursor/stores/bot/anchor-art/`.

## What to verify

- Hotbar shows stored Block starting at **0** (grey / unusable).
- Each wheel **Move** while Anchor is held: number grows by **+3** and the card gets the **Petrify** stone look.
- While Petrified, clicking Anchor does nothing useful (Unplayable until next Spin).
- After a **Spin**, Petrify clears; Use cashes the stored Block and spends the card.
- **Spin** and **Flee** do not grow the number.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Anchor in hotbar at 0 Block, mid-fight | Face shows 0 / greyed unusable | 01-anchor-zero.png |
| 02 | fight | After 1–2 Moves with Anchor held | Number ≥3; Petrify stone look on the card | 02-anchor-grown-petrified.png |
| 03 | fight | After Spin clears Petrify, before Use | Number still stored; stone look gone; card playable | 03-anchor-ready-cash.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-anchor-item/`
