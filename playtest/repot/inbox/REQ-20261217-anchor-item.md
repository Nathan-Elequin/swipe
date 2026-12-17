---
id: REQ-20261217-anchor-item
status: open
priority: normal
pr: 663
branch: cursor/anchor-item-6675
created: 2026-12-17T03:50:00Z
updated: 2026-12-17T04:05:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New or Middle Progress → Ashen Crypt delve (Pool 3) → draft Anchor, or stage via Roster/dev if needed
---

# Anchor item — Move / Petrify / stored Block + final art

Cloud ship of the Defense item **Anchor** (Pool 3 Ashen Crypt, tier 2) with Pixel's final icon, grow/cashout VFX, and SFX wired on PR #663.

## What to verify

- Hotbar shows the **Anchor** ice-blue steel icon (not the shield SVG placeholder); stored Block number sits in the face row **below** the sprite (starts at **0**, grey / unusable).
- Each wheel **Move** while Anchor is held: number grows by **+3**, card gets the **Petrify** stone look via the existing `set_petrified()` shader (same icon, not a swapped petrified PNG), and the grow VFX strip plays on the card.
- While Petrified, clicking Anchor does nothing useful (Unplayable until next Spin).
- After a **Spin**, Petrify clears; Use cashes the stored Block, plays cashout VFX + thunk SFX, and spends the card.
- **Spin** and **Flee** do not grow the number.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Anchor in hotbar at 0 Block, mid-fight | Anchor icon visible; face shows 0 / greyed unusable | 01-anchor-zero.png |
| 02 | fight | After 1–2 Moves with Anchor held | Number ≥3; Petrify stone shader on the same icon (not a different PNG) | 02-anchor-grown-petrified.png |
| 03 | fight | After Spin clears Petrify, before Use | Number still stored; stone look gone; card playable | 03-anchor-ready-cash.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-anchor-item/`
