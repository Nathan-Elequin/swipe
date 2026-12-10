---
id: REQ-20261210-pack-polish
status: open
priority: high
branch: cursor/pack-screen-polish-fix-3d9e
created: 2026-12-10T22:20:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New (fresh save) → play until a clear leaves you with more than 3 items → rope exit room → open the Carry-3 pack bag (room bag hotspot or portal reminder → Open bag). Input only via godot-mcp injected events — never OS-level control, no dev hooks, no jump-to-screen, no console cheats.
---

# Pack screen polish — hover containment + 3-col fill (fix)

Follow-up after #609. Hover must stay fully inside the gold cell (≤1.03 center bump or rim/brightness only — no slide). Bag mini card fits entirely inside the slot. Pool uses 3 columns that fill the plate. Item sprites visible. Scrollbar at pool right edge or hidden when nothing overflows.

## What to verify

- Hovering Boot (or any middle pool card) does **not** slide past the cell edge; rim/lift stays inside the cell.
- Bag Crossbow (or any packed mini) is fully inside its slot — bottom + number not clipped, no overlap of the slot frame.
- Pool uses **3 columns** (or wider cards) so the plate middle is not empty.
- Item sprites show on pool + bag cards (not blank plates).
- Scrollbar sits on the pool's right edge, or is hidden when the haul fits.
- Ability text on every visible pool card is fully readable.
- No tiny "leave" chips; packed cards are dim + gold keep rim + keep pip; NEW star only on unclaimed.
- "n / 3 READY" under Delve is large, gold, outlined; both counts stay as Nathan wrote them.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | rope exit / pack | fresh save → clear with >3 items → open pack with 0 picked | title/hint/keeping above plate; pool **3-col** fills well; empty bag slots; sprites visible; no leave chips | 01-pack-0-picked.png |
| 02 | rope exit / pack | click one pool card into the bag | bag mini fully inside slot; pool card dim + keep rim/pip; keeping 1 of 3 | 02-pack-1-picked.png |
| 03 | rope exit / pack | pick until 3 / 3 READY | three bag cards fully in slots; Delve enabled; READY caption thick/gold | 03-pack-3-picked.png |
| 04 | rope exit / pack | hover a **middle** pool card (Boot) | hover stays inside that cell — no down/right slide past the gold rim | 04-pack-hover-middle.png |
| 05 | rope exit / pack | click a bag card to unpack, then re-pack | click in/out of bag works; sprites still there; NEW star only on unclaimed | 05-pack-bag-toggle-star.png |

## Pass criteria

- All rows shot at 1680×1040 via real-player godot-mcp input only.
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261210-pack-polish/`
