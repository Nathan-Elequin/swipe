---
id: REQ-20261231-unlock-reveal-locked
status: staged
branch: cursor/unlock-reveal-locked-design-ffd9
viewport: 1680x1040
captured: 2026-12-31
agent: cloud
---

# RESULT — Unlock Reveal locked two-panel restore

## Summary

Staged headless (xvfb + opengl3) captures of the shared `UnlockRevealView`: Heirloom Trunk (items) + Looming Spotlight Stage (monsters). Biome Portal Ignition path left unchanged. Local Cursor should still shoot a fresh Brand New → post-tutorial path with godot-mcp for real-player QA.

## Shots

| id | file | result | notes |
|----|------|--------|-------|
| 01 | shots/01_pool1_first_page.png | pass | Trunk + stage, ~3 cards/side settled |
| 02 | shots/02_pool1_last_page.png | pass | Last page reachable |
| 03 | shots/03_will_mid.png | pass | Will `_lay_unlocks` mid/settle |
| 04 | shots/04_will_settled_hover.png | pass | Settled Will / mixed plate |
| 05 | shots/05_items_only.png | pass | Trunk only |
| 06 | shots/06_monsters_only.png | pass | Stage only, no trunk |
| 07 | shots/07_biome_portal.png | pass | Portal Ignition + Stirring Next |

Also kept `*_staged.png` twins from the shot script.

## Selftests

- `unlock_reveal_locked_selftest.gd` → UNLOCK_REVEAL_LOCKED_OK
- `bucket_reveal_redesign_selftest.gd` → BUCKET_REVEAL_REDESIGN_OK
- `dec24_visual_audit_batch3_selftest.gd` → DEC24_VISUAL_AUDIT_BATCH3_OK
- `wave3_batch3_selftest.gd` → WAVE3_BATCH3_OK
- `will_screen_selftest.gd` → WILL_SCREEN_OK
- `will_unlock_timing_selftest.gd` → WILL_UNLOCK_TIMING_OK
- `portal_end_reveal_selftest.gd` → PORTAL_END_REVEAL_OK

## Blockers for local QA

- Cloud cannot F5 / godot-mcp. Inbox request stays open for real-player shots.
