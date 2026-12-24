---
id: REQ-20261224-title-storybook-vista
status: open
priority: high
branch: cursor/title-storybook-vista-fabe
created: 2026-12-24T23:45:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → title (Continue or Brand New); Brand New → opening cutscene panels
---

# Title Screen & Opening Cutscene — Storybook Framed Vista (Option A)

Nathan's locked Visual Picker redesign. Ornate warm storybook matte + gilt-framed living vista on the title; matching caption/frame chrome on the opening cutscene. Crimson Pro for "Spinheritance" only; Nunito elsewhere. Save loading / fresh-save / cutscene triggers unchanged.

## What to verify

- Title at 1680×1040 shows a warm storybook matte with an ornate gilt frame around the Kettle Hill living vista (not full-bleed chrome-free).
- Crisp **"Spinheritance"** title (Crimson Pro) — never "Swipe" or "boss-rush".
- Right-side parchment/gilt button stack (Continue / New Game / Settings / Feedback) so the vista breathes; Credits / Start over still work.
- Opening cutscene (and road) captions sit on matching gilt storybook plates with Nunito text, legible contrast, no clipping into the frame.
- Skip / Autoplay use parchment chrome; panel advance / skip / save flow unchanged.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title | F5 hub, no save (or Brand New preview) | Storybook matte + framed vista; Spinheritance title; parchment New Game / Settings / Feedback | 01-title-nosave.png |
| 02 | title | F5 hub with save | Continue row visible; Start over under the stack; framed vista still clear | 02-title-save.png |
| 03 | intro | Brand New → first intro panel | Storybook matte behind frame; gilt caption bar; Nunito caption readable, not clipped | 03-intro-p1.png |
| 04 | intro | Advance to a Nib line | Caption plate + bust; Skip/Autoplay parchment; no overflow | 04-intro-caption.png |
| 05 | road | Reach road approach | Matching storybook caption chrome under the framed plate | 05-road-caption.png |

## Pass criteria

- All rows shot at 1680×1040.
- Title word reads Spinheritance; no "Tier" / "Swipe" / "boss-rush" in shots.
- Vista is framed; menu does not cover the center of the hill.
- Captions fully inside the gilt bar.

## Outbox path

`playtest/repot/outbox/REQ-20261224-title-storybook-vista/`
