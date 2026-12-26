---
id: REQ-20261225-freeze-ray
status: needs_fix
priority: normal
branch: cursor/freeze-ray-946f
tip_sha: b30e2c077
created: 2026-12-25T00:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Freeze Ray in hand
---

# Freeze Ray item

Pool 2 Tier 2 Defense. On Spin Freezes half of other playable items for that much Block; On Use Unfreezes all and Discards itself. Art is Pixel's approved PNG.

## What to verify

- Freeze Ray art reads on the hotbar (icy ray gun, Crypt Classic).
- On a real Spin with 4+ other playable items: multi-beam VFX fires at once, half freeze, Block gains that count.
- Unplayable passives (Hex / Nebula / Boulder / Recycler) are never chosen.
- Use is greyed with 0 Frozen items; playable with ≥1; Use shatters all Freezes and Discards Freeze Ray.
- Ice Queen after Freeze Ray skips already-Frozen Attacks.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | hand has Freeze Ray + 4 playables; after Spin | half the playables show Frozen; Block gained; Freeze Ray art readable | 01-spin-freeze.png |
| 02 | combat | ≥1 Frozen; click Freeze Ray | all thawed; Freeze Ray discarded | 02-use-unfreeze.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-freeze-ray/`
