---
id: REQ-20261224-picker-visual-fixes
status: open
priority: high
branch: cursor/picker-visual-fixes-efac
created: 2026-12-24T21:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New (goal picker) / Continue → Go deeper from pause; Rest Area portal for Boss Preview
---

# Goal picker + Boss Preview visual fixes

Five targeted visual fixes on the Goal / Commitment Picker and Rest Area Boss Preview. No copy rewrites. No "Tier" in player-facing text.

## What to verify

- Card titles wrap to 2 lines at 32 px Nunito Bold (Crystal / Abyss "Defeat the shadow…") with no horizontal clipping; biome / goal / face line sit below without overlapping Pick.
- Lich (Shadow Abyss) card shows the same 400×224 framed vignette at (20, 12) as Goblin / Gargoyle — skeleton-free cathedral scene, matching brightness.
- Boss Preview monster names use Crimson Pro Bold; header + ability lines have a 4 px dark outline; ability text is ~16 px.
- Go deeper mode: "✓ Done" on completed cards, "Current" on the active commitment.
- Verdant / Crystal designer lines stay at 17 px; Abyss may size its own narrower line independently.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title picker | Brand New → goal picker (choose) | Three framed vignettes; Crystal/Abyss titles wrap cleanly; Pick tags clear | 01-picker-choose.png |
| 02 | title picker | Pause → Go deeper with Quick done | Quick shows Current/Done badge; dimmed card; framed Lich vignette | 02-picker-go-deeper.png |
| 03 | rest area | Middle Progress → clear into Rest with portal open | Boss Preview names in Crimson; outlined ability text readable on stone | 03-boss-preview.png |

## Pass criteria

- All rows shot at 1680×1040.
- Title text is fully readable (no ellipsis / side clip) on cards 2 and 3.
- Lich vignette has a visible frame and no baked skeleton behind the live presenter.
- Badges visible in Go deeper mode only.
