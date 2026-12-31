---
id: REQ-20261231-unlock-reveal-locked
status: staged
branch: cursor/unlock-reveal-locked-design-ffd9
viewport: 1680x1040
captured: 2026-12-31
agent: cloud
---

# RESULT — Unlock Reveal locked two-panel restore (Pixel review pass)

## Summary

Staged xvfb + opengl3 captures of shared `UnlockRevealView` with **real Pool 1 catalog entries** (sprites, names, rarity badges, ability text). Items arc above a large open trunk; monsters stand as idle sprites on floor pools under spotlight beams with plates beneath. Will mid/settled/hover no longer black. Biome Portal Ignition unchanged.

**Trunk note:** `assets/dungeon/home/props/trunk_open.png` in-repo is marker-sparse (~7 opaque px / 168×112). The view draws opt_A-matched geometric open-trunk chrome at integer scale with Nearest filtering so the prop reads as a large open chest. Cabin `room_main.png` is similarly sparse; panel uses a warm plank wash fallback.

## Shots (VERIFY)

| id | file | result | notes |
|----|------|--------|-------|
| 01 | shots/01_pool1_first_page_staged.png | pass | Real Pool 1 page 1; trunk + stage; arc; beams + floor pools |
| 02 | shots/02_pool1_last_page_staged.png | pass | Last page reachable |
| 03a | shots/03_will_mid.png | pass | Will mid-reveal (silhouette → emerge) |
| 03b | shots/03_will_settled.png | pass | Settled two-panel Will; Got it; no black frame |
| 04 | shots/04_will_settled_hover.png | pass | Settled + hover |
| 05 | shots/03_items_only_staged.png | pass | Items-only full-width arc above trunk |
| 06 | shots/04_monsters_only_staged.png | pass | Stage only, no trunk |
| 07 | shots/05_biome_portal_staged.png | pass | Portal Ignition unchanged |
| mixed | shots/06_mixed_hover_ready_staged.png | pass | Mixed settled |

Also kept non-`_staged` twins from the shot script.

## Selftests

- `unlock_reveal_locked_selftest.gd` → UNLOCK_REVEAL_LOCKED_OK
- `bucket_reveal_redesign_selftest.gd` → BUCKET_REVEAL_REDESIGN_OK

## Blockers for local QA

- Cloud cannot F5 / godot-mcp. Inbox request stays open for real-player Brand New → post-tutorial shots.
- Trunk prop art: replace geometric chrome when PixelLab / art pass supplies a real opaque `trunk_open.png`.
