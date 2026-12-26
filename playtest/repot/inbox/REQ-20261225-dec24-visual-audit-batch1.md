---
id: REQ-20261225-dec24-visual-audit-batch1
status: needs_fix
priority: high
branch: cursor/dec24-visual-audit-batch1-31e5
created: 2026-12-25T06:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → enter a fight; open Pick-2 after a clear; use Net (or Knife/Magnet) for choice tray; hover a wheel monster; press Log [L] if the feed is hidden
---

# Dec 24 Visual Audit — Batch 1 (Combat Layout)

Cloud fix for Cherry F5 screens 17–21 + Nathan's combat screenshot: stacked dungeon deck shoe + crimson wax-seal, Pick-2 / Choice Tray clear of Combat Log with solid opaque panels, Option C log capsules with Nearest sprites + oak/brass scrollbar + richer expand, single hover inspect (no duplicate face+fly). Wheel layout locked. Nunito body / Crimson Pro titles only. No "Tier".

## What to verify

- Top-right dungeon deck reads as a **stacked card shoe** (receding edges) with a **glowing crimson wax-seal** count whenever cards remain; clear of the wheel and hover callout.
- Pick-2 floating relic slabs sit in the right / center-clear lane — **never** on the Combat Log or on top of Hide log / ?.
- Net / Knife / Magnet choice tray anchors near the hotbar / right lane — **never** covering the Combat Log or top-left buttons.
- Pick-2 host and choice tray are **solid opaque** dark-oak panels (no washed-out brick bleed-through); titles Crimson Pro Bold; body Nunito.
- Chakram-length draft text wraps / grows the slab with clear padding above rarity pips (no clip into pips).
- Combat log capsules show Nearest item/monster (or event) sprites; scrollbar is dark-oak/brass (not default gray); click expand shows richer Option A detail than the compact skim.
- Hovering a monster shows **one** inspect callout only (facing plate hidden while fly_tip is up).
- Wheel position/size unchanged when draft / tray / log / hover open.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Middle Progress → fight with deck remaining ≥3 | Stacked shoe + crimson wax-seal top-right; clear of wheel | 01-deck-shoe-wax.png |
| 02 | combat pick-2 | Clear into Pick-2 (or Challenge opening pick) | Two opaque relic slabs clear of Combat Log / Log+? / wheel / deck / hotbar | 02-pick2-clear-of-log.png |
| 03 | combat pick-2 | Offer includes Chakram (or any long explainer) | Multi-line body fits slab; no clip into rarity pips | 03-chakram-no-overflow.png |
| 04 | combat choice | Use Net (or Knife/Magnet) mid-fight | Opaque oak tray near hotbar; clear of Combat Log / Log+? | 04-choice-tray-clear.png |
| 05 | combat log | Fight with Log open; click a capsule + a short leaf event | Nearest sprites; oak/brass scrollbar; expand shows richer detail | 05-log-capsules.png |
| 06 | combat hover | Hover Goblin (or any seated monster) | One inspect plate only — no second smaller card under it | 06-single-hover-inspect.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-dec24-visual-audit-batch1/`

## Re-shoot notes (Dec 25 review)

Re-shoot missing/unproven only (godot-mcp, real player path):

- `03` — Chakram overflow: prior run never got Chakram in the Pick-2 offer.
- `06` — wheel hover inspect: hover never raised a single inspect plate.
