---
id: REQ-20261223-wave1-batch4-intro-title
status: open
priority: high
branch: cursor/wave1-batch4-intro-title-settings-fcf7
tip_sha: 7173d8061c9c3f4792f501cdcafdbd8c579aed88
created: 2026-12-23T08:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub (Brand New for intro; Continue for title with save)
---

# Wave 1 Batch 4 — Intro / Title / Settings / Goal

Cloud ship of Batch 4 UI polish. Local Cursor: load this branch, F5, shoot the rows below.

## What to verify

- Intro talk box ~2× landscape with large Nib bust and thin Skip/Back/Next borders
- Title intro beat shows New Game (not Continue-only mismatch); preview left / dialog right
- No "Starting fresh" beat
- Feedback beat has gold arrow; thank-you points at Feedback tab
- No Middle Progress on title
- 5-biome strip uses Will pips / lock (no %); click crossfades preview + music snippet
- Settings: Nib feet on porch; Mute beside Master; no UI/Ambience sliders; 0–100
- Goal selector Crystal/Abyss copy clear; Abyss has no duplicate skeleton arms; pick has lock-in SFX/particles

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | intro | Brand New first open | large landscape talk + Nib bust | 01-intro-dialog.png |
| 02 | intro | advance to title beat | preview left, New Game wording | 02-intro-title.png |
| 03 | intro | Feedback beat | gold arrow on Feedback | 03-intro-feedback.png |
| 04 | title | hub open | logo centered; big menu tags; no Middle Progress | 04-title-logo.png |
| 05 | title | click Crystal strip | Will pips; backdrop crossfade; music snippet | 05-biome-pips.png |
| 06 | settings | Sound page | Master+Mute, Music, SFX only | 06-settings-sound.png |
| 07 | settings | main settings | Nib feet on porch | 07-settings-nib.png |
| 08 | goal | New Game → goal picker | Crystal/Abyss copy; Abyss no arms | 08-goal-selector.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261223-wave1-batch4-intro-title/`
