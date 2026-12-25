---
id: REQ-20261224-dark-oak-postcard
status: open
priority: high
branch: cursor/dark-oak-postcard-4808
base: playtest/latest
created: 2026-12-25T02:20:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → finish an outing (home or loss) so the Postcard opens (cabin Postcard tag, or auto after homecoming)
---

# Run Postcard — Dark-Oak Heirloom Keepsake (Option B, core-only)

Nathan's locked Batch 5 (6/6) Visual Picker redesign. Restyles the Run Postcard as a framed **dark-oak & brass** heirloom keepsake: panoramic biome vista across the top half, centered glowing gold score plaque on the vista seam, clean 2-column Bosses beaten / Left Behind (desaturated + diagonal slash) split, core highlight chips, and functional Copy / Save picture / Close. Silly extras (wish-you-were-here quotes, Sprout celebration, cheeky sign-off) are tabled — not shown. Haul math, victory codes, unlocks, and saves unchanged. Cloud agent cannot F5 — local Cursor shoots these on this PR branch.

## What to verify

- Postcard opens in a dark-oak plate with a brass rim (keepsake frame), not the old parchment dialog alone.
- Panoramic biome splash fills the top half of the card (Nearest / pixel framing; no postage-stamp clutter).
- Centered gold score plaque sits on / just under the vista seam with a large Nunito score numeral and existing Haul / Delve / Will caption (never "Tier").
- Left column shows Bosses beaten mounts with crisp Nearest sprites and Crimson Pro Bold titles.
- Right column shows Left Behind (loss) or Items home (homecoming); lost items are gray with a clean diagonal slash.
- Core highlight chips (moment / bests / dungeon count / biome) are tinted rounded Option B chips — scannable, no novelty fluff.
- Copy and Save picture buttons remain on postcard chrome and still work.
- No "Wish you were here!", no "Missing you already" sign-off, no Sprout victory pose on the card.
- Title uses Nunito; boss titles use Crimson Pro Bold. Player-facing name stays Spinheritance.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | cabin | Open Postcard after a home outing with items + a Boss | Dark-oak brass frame; panoramic vista; gold score plaque; 2-col Bosses / Items home; highlight chips; Copy/Save/Close; no Sprout / sign-off | 01-postcard-home-keepsake.png |
| 02 | cabin | Open Postcard after a loss outing with items left behind | Left Behind gray-slashed items; score plaque still prominent; no wish-you-were-here / sign-off | 02-postcard-lost-keepsake.png |
| 03 | cabin | From a home postcard, click Copy then Save picture | Copy button flips to Copied; Save picture succeeds (or shows Saved to Pictures / downloads) | 03-postcard-copy-save.png |

## Pass criteria

- All rows shot at 1680×1040.
- Score plaque is the visual centerpiece on the vista seam.
- No "Tier", no Sprout celebration, no sign-off / wish-you-were-here flavor in any shot.
- Boss titles read as Crimson Pro; scores / chips / buttons as Nunito.

## Outbox path

`playtest/repot/outbox/REQ-20261224-dark-oak-postcard/`
