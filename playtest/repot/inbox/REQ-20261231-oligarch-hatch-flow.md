---
id: REQ-20261231-oligarch-hatch-flow
status: open
priority: high
branch: cursor/oligarch-hatch-wiring-3329
created: 2026-12-31T22:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Ashen Crypt → fight with Oligarch on the wheel, mixed-rarity hand → finish Enter upgrades if prompted → Spin onto Oligarch
---

# Oligarch Wealth Tax hatch after Spin

Cloud fix: Wealth Tax On Spin now `_sync_hotbar()` at the tax beat, and hatch greying covers every seat under the highest currently-clickable rarity (not only seats that are `can_use` this click). Click blocking stays narrow via `_oligarch_locks_item`.

Evidence PNG (lock-flag paint): `design/visual/oligarch-hatch-flow-2026-12-31/after_spin_oligarch_hatch.png`.

## What to verify

- After Spin lands on Oligarch, lower-rarity hotbar seats show the shared gray diagonal hatch.
- Situational seats that are not currently usable (e.g. Scary Mask off-lethal, Tesla Coil without full Block Across) still show the hatch when they sit under the tax bar.
- The highest currently-clickable rarity seat stays clear; Grandpa's Lantern (Unique) stays clear.
- Frozen seats still show frost + hatch.
- Hatch clears when Oligarch dies / is silenced / the bar drops.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Oligarch facing; mixed rarities in hand after Spin | lower-rarity seats hatched; top clickable rarity clear; Unique clear | 01-oligarch-wealth-tax-hatch.png |

## Pass criteria

- Shot at 1680×1040 (or note if viewport differs).
- Hatch readable on lower-rarity seats without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261231-oligarch-hatch-flow/`
