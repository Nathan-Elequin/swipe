---
id: REQ-20261224-wave2-visual-layout-bugs
status: open
branch: cursor/wave2-visual-layout-bugs-2f10
base: playtest/latest
entry: cabin main / trophy hall / Grandpa's Journal / Grandpa's Will / in-run pause / title
created: 2026-12-24
agent: cloud
viewport: 1680x1040
---

# Wave 2 visual layout bugs — Cherry verify

Cloud agent fixed layout / anchoring / modal hide / font wiring from the Cherry 1680×1040 pass. Headless selftests cover contracts; local Cursor shoots these at 1680×1040 on this PR branch.

## Screenshots required

| id | filename | setup | pass |
|----|----------|-------|------|
| 01 | `01-cabin-front-will-in.png` | Middle Progress → cabin front with Grandpa's Will strip docked | Will strip fully inside right edge; ≥36px breathing room; no clip on seal/icons |
| 02 | `02-trophy-hall-will-in.png` | Pan to Trophy Hall with Will strip docked | Same right-edge clear as 01 |
| 03 | `03-journal-index-gutter.png` | Open Journal → Monsters index with several Commons | Sprites stay on left or right page; none on the center fold; "Commons" label attached above its band |
| 04 | `04-journal-friends-tab.png` | Journal open, Designed with Friends tab visible | Tab fully on-screen; not clipped by right viewport edge |
| 05 | `05-journal-cover-clean.png` | Journal cover (before click-open) | No ghosted Will strip / What's new bleeding top-right |
| 06 | `06-will-scroll-clean.png` | Open Grandpa's Will scroll | No ghosted corner HUD; wax seal clear of "B. Snatchwick" / Witnessed lines |
| 07 | `07-pause-in-run-five.png` | Mid-fight Esc pause | Exactly Resume, How to play, Settings, Give up, Quit — no Play Latest / Roster / Script strip |
| 08 | `08-item-hand-wheel.png` | Ready phase, four-card hand | Wheel monsters still visible with the hand |
| 09 | `09-title-grenze.png` | Title hub primary buttons | Primary tags use Grenze Bold (not pixel fallback) |

## Notes

- Do not mark this request `done` from cloud.
- Selftest: `godot --headless --path . --script res://scripts/dev/wave2_visual_layout_selftest.gd` → `WAVE2_VISUAL_LAYOUT_OK`.
