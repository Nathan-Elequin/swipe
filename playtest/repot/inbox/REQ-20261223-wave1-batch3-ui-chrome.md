---
id: REQ-20261223-wave1-batch3-ui-chrome
status: open
priority: high
branch: cursor/wave1-batch3-ui-chrome-74c4
created: 2026-12-23T08:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → cabin / fight (Verdant Hollow)
---

# Wave 1 Batch 3 — Global UI chrome

Fonts (EB Garamond + Open Sans), Goal badge top-left (circle + hover words), Slain/F2 overlays gone, Feedback modal polish, unified Nib dialog paint + aspect, padlock Keep, non-breaking keyword chips, Poison Flask ability text, wheel no longer advances dialogue.

## What to verify

- Labels like "Your progress" / "What happened?" / "Elite" are not sliced horizontally across the baseline.
- Settings / banners / body use the curated Open Sans + Garamond pair (not default system face).
- Top-left shows only the circular Playtest Goal ring; hover reveals "Your goal: …" with motion + SFX; no Slain counter.
- Bottom-left F2 reminder overlay is gone; Feedback modal shows that reminder and plank-styled Tier List / Send / Close; title does not overlap Tier List; Nib talk yields while Feedback is open.
- Cabin / rest / key-finding Nib dialog uses the framed talk box; Nib bust is not stretched; nameplate text is large; slash portraits sit under the dialog.
- Inline Keep / Defeat / Attack icons never wrap away from their words; Keep is the padlock on hotbar (Breastplate).
- Mouse wheel does not advance intro / cabin / cutscene / biome splash dialogue (Click or Space only).
- Keywords panel has no Loaded / Marked; Poison Flask Ability reads "Give a neighbor 4 Poison".

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress → Verdant fight, goal tier active | Goal circle top-left only; no Slain; no bottom-left F2 chip | 01-goal-top-left.png |
| 02 | fight | Hover the goal ring | "Your goal: …" words visible beside / near the ring | 02-goal-hover.png |
| 03 | fight | Open Feedback (F2) | Reminder line under Feedback title; plank Send/Close; no Nib talk over modal | 03-feedback-modal.png |
| 04 | cabin | Fireplace Nib talk | Framed dialog; Nib aspect OK; larger nameplate; painted keywords | 04-nib-cabin.png |
| 05 | fight | Inspect Breastplate / Keep item on hotbar | Padlock Keep icon; icon+Keep stay on one line | 05-keep-padlock.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261223-wave1-batch3-ui-chrome/`
