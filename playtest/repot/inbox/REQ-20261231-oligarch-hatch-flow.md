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

Cloud already shot real OpenGL frames (xvfb + opengl3) into `design/visual/oligarch-hatch-flow-2026-12-31/` and `/opt/cursor/artifacts/`. Cherry can still F5 / godot-mcp re-shoot into the outbox.

Blight Flight stays clear because it is Rare — the top clickable rarity in the test hand.

## What to verify

- Before Spin: mixed-rarity hand, no Wealth Tax hatch.
- After Spin lands on Oligarch: lower-rarity seats show the shared gray diagonal hatch; Rare (top clickable) clear; Grandpa's Lantern (Unique) clear.
- Situational seats under the bar (Scary Mask off-lethal, Tesla Coil) still show the hatch.
- After Oligarch is silenced / defeated: tax hatch clears.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Mixed hand, before Spin onto Oligarch | no Wealth Tax hatch | 01-before-spin.png |
| 02 | fight | After Spin lands on Oligarch | below-bar hatched; Rare + Unique clear | 02-after-spin-hatch.png |
| 03 | fight | Oligarch silenced or defeated | tax hatch cleared | 03-cleared.png |

## Pass criteria

- Shot at 1680×1040 (or note if viewport differs).
- Hatch readable on lower-rarity seats without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261231-oligarch-hatch-flow/`
