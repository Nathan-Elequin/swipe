---
id: REQ-20261224-wave2-batch-b-cabin-journal
status: open
branch: cursor/wave2-batch-b-cabin-journal-6391
base: playtest/latest
entry: cabin main / Melodeon / study / Grandpa's Journal / trophy hall
created: 2026-12-24
agent: cloud
---

# Wave 2 Batch B — cabin / Melodeon / study / journal / trophy wall

Cloud agent cannot F5. Local Cursor: shoot these in boss-rush on this PR branch, write `playtest/repot/outbox/REQ-20261224-wave2-batch-b-cabin-journal/RESULT.md`.

## Screenshots required

| id | filename | setup | pass |
|----|----------|-------|------|
| 01 | `01-cabin-intro-talk-clear.png` | Brand New / first cabin speech | Talk bar sits right of Nib; does not cover Nib near Melodeon |
| 02 | `02-sprout-on-rug-after-return.png` | Finish a run, land in trophy hall, pan Left to main | Sprout rocking on chair/rug seat |
| 03 | `03-melodeon-arrows-plaque.png` | Open Melodeon | Left arrow points left, Right points right; plaque chrome; no tiny "Station" word; Gloria hover readable on top |
| 04 | `04-study-hovers-on-screen.png` | Study: hover Will, portrait, lockbox | Labels sit just above each object, fully on-screen |
| 05 | `05-journal-index-and-entry.png` | Open Journal → Monsters index, click a sprite | Index by pool then A–Z; entry spread with big sprite + large text |
| 06 | `06-journal-memories-outings-friends.png` | Memories / Outings / Designed with Friends tabs | Right photo on right page; one outing postcard per page; Fungal Colony dome "by Logan" |
| 07 | `07-trophy-hover-click-count.png` | Trophy hall rank face | Hover title above item; click opens journal; big `N / total` (no "brought home"); Commons/Uncommons/Rares sign styling |

## Notes

- Wearables stay on (`WEARABLES_ON := true`). Front/trophy room signs untouched.
- Cabin scale consts parameterized on `CabinKit` for Pixel mock-up drop-in.
