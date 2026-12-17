---
id: REQ-20261217-junkie-hoarder
status: open
priority: normal
tip_sha: 0eba3a54
branch: cursor/junkie-elite-monster-c852
created: 2026-12-17T03:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Junkie on the wheel
---

# Junkie (Hoarder) Elite — mark + Keep aura + On Spin transform

Cloud ship of Elite monster Junkie. Art is magenta placeholders. Verify hotbar mark, Keep on Commons, and On Spin transform VFX hook.

## What to verify

- Junkie portrait / wheel seat shows placeholder art (magenta) without crash
- After Using a Common (tier 1) item while Junkie is alive, that Common Keeps and Junkie marks a hotbar item
- Silencing Junkie hides the mark; Commons no longer Keep from his aura
- On Spin with a last Common Used: marked item flips into a copy of that Common (transform VFX)
- Two Junkies can mark different items

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Junkie on wheel, Use a Common | Common Kept; Junkie mark stamp on a hotbar item | 01-junkie-mark-keep.png |
| 02 | fight | After a Common Used, Spin | Marked item transforms into last Common | 02-junkie-spin-transform.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-junkie-hoarder/`
