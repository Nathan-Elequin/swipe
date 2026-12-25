# Visual audit re-shoot — 2026-12-25

In-game captures from `C:\Users\Natha\Documents\boss-rush` on `playtest/latest` at `b7b33f71` (includes `de9585a4` plus Pincushion). Viewport 1680×1040. Godot MCP `Viewport.push_input` + keys only. Fresh save: Start over → Wipe it → New Game. No `_dev_*`, Grant, DevChrome, or forced poses.

PNGs live here for Pixel and Spin. Matching outbox copies are under `playtest/repot/outbox/REQ-20261225-*`.

## Captured

| File | Ticket row | Notes |
|---|---|---|
| `01-deck-shoe-wax.png` | B1-01 | Combat, stacked shoe + crimson 4, Needleback in the deck. Nib tip was still up. |
| `02-pick2-clear-of-log.png` | B1-02 | Loot pick after Golem. Two opaque slabs, right lane, log closed. Arrow Head / Fangs. |
| `03-chakram-no-overflow.png` | B1-03 | Same pick after one Reroll. Poison Flask + Fangs (long explainer, not Chakram). |
| `04-choice-tray-clear.png` | B1-04 | Throwing Knife target tray, oak panel above hotbar, log closed. |
| `05-log-capsules.png` | B1-05 | Log open, sprites on rows, Berserker expanded at the bottom. |
| `06-single-hover-inspect.png` | B1-06 | Facing Golem plate only. Wheel hover fly-tip did not appear in this pass. |
| `13-goal-picker-clear.png` | B2-13 | New Game picker. No Nib banner over cards. Card 3 title/biome gap is clean. |
| `14-pause-centered.png` | B2-14 | Mid-fight Esc. Cream Settings-style menu with Give Up, not the carved crest. |
| `15-keys-single-ad.png` | B2-15 | One Key Bindings drawer, live wheel, A/D on arrows. No Developer Mode, no "lic". |
| `16-help-close-spin.png` | B2-16 | Keywords Core tab. Close in the footer. Spin is not a Core row (On Spin is last). |
| `01-unlock-rows-no-overlap.png` | B3-01 | Items/Monsters unlock after skipping tutorial. Onward on-screen. |
| `03-opening-cutscene-biter.png` | B3-03 | Full "I hear you're a biter." line inside the caption banner. |
| `03-trophy-wall.png` | B4-03 | Trophy hall Commons, 3/35 skull chip. Shot before the wipe, from the prior Continue session. |
| `05-biome-splash-plaque.png` | B4-05 | Verdant Hollow enter. Opaque top-left plaques. |
| `07-defeat-scorecard.png` | B4-07 | Vampire lethal Take. Fight log top-left, Vampire last-hit top-right. |

## Not reached on a fresh save (no debug jumps)

| File | Ticket row | Why |
|---|---|---|
| `05-will-opaque.png` | B2-05 | Study door stays locked until a homecoming. Will HUD strip is not clickable. |
| `11-melodeon-opaque.png` | B2-11 | Radio click hit the wall map instead; did not reopen before the run. |
| `02-biome-portal-ignition.png` | B3-02 | No gold portal / biome unlock after the items-monsters board. |
| `04-codesigner-shelves.png` | B3-04 | Workshop still locked. |
| `05-journal-items-abacus.png` | B3-05 | Journal not opened on this path. |
| `06-journal-monsters-bottom.png` | B3-06 | Journal not opened on this path. |
| `01-will-ledger.png` | B4-01 | Same as Will first-open. |
| `02-net-draft.png` | B4-02 | Pick-2 never offered Net. |
| `04-rest-portal-mounts.png` | B4-04 | Died in dungeon 1; never reached Rest. |
| `06-victory-postcard.png` | B4-06 | Died; no homecoming postcard. |

## Method

- Hub: Skip Nathan welcome → Start over / Wipe it → New Game → first goal → opening cutscene → skip tutorial.
- Combat: map Verdant Hollow, real Spin/Take, Knife tray, loot pick, lethal Vampire confirm.
- Input: `Viewport.push_input` mouse and `godot_input` keys. Native PNGs via `Viewport.get_texture().get_image().save_png` to `user://` then copied here.
