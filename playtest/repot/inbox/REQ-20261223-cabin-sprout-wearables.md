---
id: REQ-20261223-cabin-sprout-wearables
status: open
priority: high
branch: playtest/latest
created: 2026-12-23T19:20:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → cabin Front Room fireplace (rocking Sprout)
---

# Cabin Sprout wearables on rock frames

`WEARABLES_ON` is true again. Dented Helm, Brass Goggles, Lucky Cap, Coil of Rope, and Lucky Cat (lap) use measured 128×128 anchors on `hero_rock_f0..f3` with per-frame rock deltas.

## What to verify

- Peg gear (helm / cap / goggles / rope) can be worn; worn pieces dim on the rack.
- On the rocking Sprout: helm rests on the teal hood crown (~48px wide), goggles sit on the eye/brow (~34px), cat sits on the lap between hands and knees (~34px tall).
- Cap and rope also stay planted on head/hip (no floating old-Sprout offsets).
- Overlays rock in sync with `hero_rock_f1 → f2 → f3 → f0` at 4 fps (deltas (−2,−2), (0,0), (+2,+8), (0,0)).
- Nearest filter; no soft float or sub-pixel shimmer.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | cabin main | Wear Dented Helm + Brass Goggles; rock loop mid-frame | Helm on hood crown; goggles on brow; both track the rock | 01-helm-goggles-rock.png |
| 02 | cabin main | Wear Lucky Cap + Coil of Rope; rock loop | Cap on crown; rope on hip; no float | 02-cap-rope-rock.png |
| 03 | cabin main | Full loadout + lap cat visible while rocking | Cat seated on lap/knees, clear of face/scarf; rocks with chair | 03-lap-cat-rock.png |
| 04 | cabin main | Hang all gear back on pegs; keep rocking | Sprout clean (no leftover overlays); pegs full again | 04-pegs-empty-hero.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261223-cabin-sprout-wearables/`
