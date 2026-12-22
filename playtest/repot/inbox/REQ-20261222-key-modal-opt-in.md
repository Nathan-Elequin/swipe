---
id: REQ-20261222-key-modal-opt-in
status: open
priority: high
branch: cursor/key-modal-opt-in-2121
tip_sha: 9907490ba
created: 2026-12-22T04:55:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Continue into a fight (or tutorial B10.2 Sai hand beat)
---

# REQ-20261222-key-modal-opt-in

**Screen:** Combat hotbar key badges + Nathan welcome modal  
**What shipped:** Replaced the large `MOUSE_FILTER_STOP` Control heuristic in `key_scan.blocking_root()` with an explicit `key_modal` group opt-in. Playfield Controls (Main, play-area) and tutorial click-shields no longer clear fight-board keys. Real modals (welcome, settings, feedback, mode choice, Will, commitment picker) are marked.  
**Viewport:** 1680×1040 · Nearest · no player-facing copy edits

## Outbox
`playtest/repot/outbox/REQ-20261222-key-modal-opt-in/shots/`

## What to verify

- In an open fight (no modal): hand cards show numbered key badges `1`–`5`.
- Tutorial click-shields over the hand do not strip those badges.
- Nathan welcome open: only Skip / Next show `1` / `2`; no floating badges in empty black space; hand badges are gone while the welcome is up.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Staged/open fight, hotbar with ≥5 items, no modal | Hand cards show `1`–`5` key badges | 01-fight-hand-badges.png |
| 02 | fight | Same fight with tutorial item-wait shields if available, else note N/A | Hand badges still visible under shields | 02-tutorial-shields-badges.png |
| 03 | hub/welcome | Open Nathan playtest welcome (first-open or force open_intro) | Only Skip=`1` and Next=`2` near the talk box; no badges floating in black | 03-welcome-skip-next-only.png |

## Pass criteria

- All shot PNGs at 1680×1040.
- 01: five hand numbers readable.
- 03: Skip and Next numbered; nothing behind the dimmer numbered.

## Notes for local Cursor

Cloud headless cause7 boots real `main.tscn` and asserts this; Cherry F5 shots are the visual proof.
