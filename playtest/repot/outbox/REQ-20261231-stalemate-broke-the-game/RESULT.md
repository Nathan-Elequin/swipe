---
id: REQ-20261231-stalemate-broke-the-game
status: pass
branch: cursor/stalemate-broke-the-game-7072
captured: 2026-12-31T21:55:00Z
machine: cloud-xvfb
godot: xvfb-run Godot 4.8 + --rendering-driver opengl3 (Mesa llvmpipe)
viewport: 1680x1040
script: res://scripts/dev/stalemate_break_shots.gd
---

# Soft-lock secret ending — capture result

## Pass/fail

| id | filename | result | evidence |
|----|----------|--------|----------|
| a | a-mid-streak-spin5.png | pass | Real dungeon fight, wheel + Mouse/Freeze Ray visible mid-streak |
| b | b-ribbon-lowered.png | pass | Red folded-tail ribbon, gold trim, "Congratulations, you broke the game!" legible over dungeon |
| c | c-parchment-unfolded.png | pass | Parchment panel + prize line legible under the ribbon |
| d | d-monsters-defeated.png | pass | Lantern-style defeat path; log shows "Broke the game" / defeats |
| e | e-post-clear.png | pass | Rest-area / dungeon cleared chrome after the ending |
| f | f-journal-bests.png | pass | Journal Outings → Bests shows **Broke the game** |

## Runtime checks (same script)

- `FANFARE_CUE=confirm_big` (trumpet asset absent; stand-in fires)
- `SPEED_AFTER_CLEAR=1.0` (streak mult restored)
- `ENGINE_SCALE_AFTER=0.675` (normal fight anim scale)

## Note

Cherry F5 re-shoot welcome if llvmpipe softens nearest-neighbor art. Warhorn is out of scope for this request.
