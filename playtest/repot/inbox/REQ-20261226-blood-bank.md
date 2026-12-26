---
id: REQ-20261226-blood-bank
status: open
priority: normal
branch: playtest/latest
created: 2026-12-26T04:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → enter a dungeon fight with Blood Bank in hand (Roster grant or draft once live)
---

# Blood Bank item

New Pool 2 T2 Defeat item: bank of HP you've lost; Defeat when facing HP is strictly less than the bank. Pixel PNG may still be landing (`assets/dungeon/items/blood_bank.png`); until then the droplet icon fallback is fine.

## What to verify

- Card shows a live number starting at 0; number grows when you lose real HP (not fully Blocked hits).
- Number still grows while the card is Frozen (Frozen only greys play).
- Greyed / unplayable when facing HP ≥ bank; playable when facing HP < bank.
- Successful Use Defeats and Discards (Boot-style).
- Counter resets to 0 at the start of a new dungeon.
- Auto-trigger pulse + deposit SFX when the bank grows; vault-slam SFX on Defeat Use.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Blood Bank in hotbar at 0, face any living enemy | card shows 0 / greyed unplayable; name Blood Bank | 01-bank-zero.png |
| 02 | combat | Lose 3+ HP with Blood Bank held (Freeze it first if easy) | bank number rose; pulse/ticker readable even if Frozen | 02-bank-grew.png |
| 03 | combat | Bank high enough that facing HP < bank | card playable (not greyed); after Use, enemy Defeated and card gone | 03-bank-defeat.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261226-blood-bank/`
