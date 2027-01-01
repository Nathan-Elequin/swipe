---
id: REQ-20260101-unlock-monster-layout-spotlights
status: open
priority: high
branch: cursor/unlock-monster-layout-spotlights-4890
tip_sha: 21e0f448d
created: 2026-01-01T09:40:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: Pool 1 unlock reveal (bucket_reveal) via Middle Progress / first unlock
---

# Pool 1 monsters: zero overlap + subtle per-card spotlights

Follow-up after #1098. Cloud agent cannot F5. xvfb/opengl3 shots are in
`playtest/repot/outbox/REQ-20260101-unlock-reveal-revert/shots/` and
`/opt/cursor/artifacts/unlock-revert/`.

## What to verify

- `02_pool1_settled`: Minion / Elite / Boss rows have clear gaps (no plaque overlap). Match the breathing room of `00_pre1093_pool1_settled` (taller revealed cards → larger row spacing, not overlap).
- Spotlights: one narrow cone per monster card, centered on that card, drawn behind it; small low-alpha floor ellipse ~card width. No concentric ring blobs; cards/stats stay readable.
- `01_pool1_mid_fly`: beams sit behind each card row (not bunched left of the panel).
- Will shots `04` / `05` unchanged from the prior good look.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | unlock Pool1 | mid item fly-out | trunk open, card-back ghosts arcing; monster cones centered per card | 01_pool1_mid_fly.png |
| 02 | unlock Pool1 | settled | zero row overlap; subtle per-card cones + floor ellipses | 02_pool1_settled.png |
| 00 | unlock Pool1 | pre-#1093 reference | spacing reference only | 00_pre1093_pool1_settled.png |

## Pass criteria

- All rows shot at 1680×1040.
- Geometric gaps between Minion/Elite/Boss plaques (no covering of tier labels).
- No huge overlapping floor blobs or left-offset beam stack.

## Outbox path

`playtest/repot/outbox/REQ-20260101-unlock-reveal-revert/`
