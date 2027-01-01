---
id: REQ-20260101-unlock-trunk-sprite
status: staged
tip_sha: e90233c3b
branch: cursor/unlock-trunk-sprite-d3ea
---

# RESULT (cloud staged)

Cloud agent staged xvfb + opengl3 shots after wiring `assets/ui/unlock/trunk_open.png`. Local Cursor should still verify via godot-mcp on the live unlock path.

| id | status | evidence |
|----|--------|----------|
| 01 | staged | `01_pool1_first_page_staged.png` — trunk region uses pixel-art browns (no geometric `#a06a30` fill); nearest-block scaling |
| 02 | staged | `03_items_only_staged.png` — items-only trunk sprite |
| 03 | staged | `03_will_settled.png` — trunk under settled Will cards |

Selftests: `UNLOCK_REVEAL_LOCKED_OK`, `BUCKET_REVEAL_REDESIGN_OK`.
