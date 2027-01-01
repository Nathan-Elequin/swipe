---
id: REQ-20260101-unlock-strip
status: open
branch: cursor/unlock-strip-trunk-spotlight-34ae
created_by: cloud-agent
viewport: 1680x1040
---

# RESULT — Unlock strip (trunk / spotlights / caption)

Cloud xvfb + opengl3 capture at 1680×1040 with live Pool 1 catalog entries.
Local Cherry should confirm in F5 (this RESULT stays `open` until then).

## Shots

| id | file | notes |
|---|---|---|
| pass (cloud) | `shots/before_will_settled.png` | Base tip: trunk + beam + caption under cards |
| pass (cloud) | `shots/before_will_mid_flip.png` | Base tip mid-flip / summon |
| pass (cloud) | `shots/before_pool1_settled.png` | Base tip Pool 1 with trunk/spotlights era |
| pass (cloud) | `shots/after_will_settled.png` | No big trunk / beam / caption; Items counter small chest icon restored; bar+counters+Got it |
| pass (cloud) | `shots/after_will_mid_flip.png` | In-place swell/flip, no chest |
| pass (cloud) | `shots/after_pool1_settled.png` | Full Pool 1 board, no trunk / stage lights |

Also copied to `/opt/cursor/artifacts/unlock-strip/`.

## Selftests (cloud)

- `bucket_reveal_redesign_selftest` → OK
- `dec24_visual_audit_batch3_selftest` → OK
- `wave3_batch3_selftest` → OK
- `will_reveals_selftest` → OK
- `will_screen_selftest` → run after this RESULT lands
