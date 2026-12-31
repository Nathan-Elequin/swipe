---
id: REQ-20261231-workshop-feedback-box
status: open
priority: normal
branch: cursor/workshop-feedback-box-f63a
tip_sha: 2765209e88204dfa04092a894d08853e2530db9d
created: 2026-12-31T04:20:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: cabin workshop via F5 playtest hub → Continue / Middle Progress → Study → Workshop
---

# Workshop Feedback Box

Small wooden Feedback Box on the upper-right workshop wall near the hanging lamp. Hover highlights it; always-on plaque reads "Feedback Box". Click opens the existing F2 feedback sheet with no card attached. Corner What's new / Feedback tags stay visible.

## What to verify

- Box hangs on the open upper-right wall near the lamp, clear of Study door, Dummy, Matchup table, Gazette, and lamp body.
- Always-on plaque "Feedback Box" overlaps nothing.
- Hover scales/highlights like other workshop objects.
- Click opens general Feedback (no attached card); Close returns to the workshop with input restored.
- Corner What's new and Feedback buttons remain visible in the workshop idle state.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | workshop | idle workshop | Feedback Box + plaque upper-right near lamp; corner What's new / Feedback visible | 01-workshop.png |
| 02 | workshop | hover the Feedback Box | hover highlight on the box; plaque still clear | 02-hover.png |
| 03 | workshop | click Feedback Box | F2 Feedback sheet open, no card attached | 03-sheet.png |
| 04 | workshop | close Feedback | workshop again; box + plaque; corner tags restored | 04-closed.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261231-workshop-feedback-box/`

## Agent-captured shots (headless / xvfb)

Cloud also wrote `/opt/cursor/artifacts/feedback-box-0{1-4}-*.png` from `scripts/dev/feedback_box_shots.gd` for PR review. Local Cherry should still fulfill this request with godot-mcp in-game shots into the outbox.
