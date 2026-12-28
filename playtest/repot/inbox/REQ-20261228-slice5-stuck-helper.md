---
id: REQ-20261228-slice5-stuck-helper
status: open
priority: normal
branch: cursor/slice5-stuck-helper-c657
created: 2026-12-28T09:45:00Z
updated: 2026-12-28T10:40:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Continue / Brand New; Ctrl+F9 for guided stops
---

# Slice 5 stuck helper + Help Level

Two-stage stuck help (silent pulse → opt-in Nib lamp) and Settings Help Level (Full / Minimal / Off).

Cherry live fail follow-up (same PR): silent pulse must land on visible Spin; hint must clear Copy my hand and wait for lamp click; Settings stop must open Video Preferences (not pause root).

## What to verify

- After ~15s idle in combat (Help: Full), Spin or the primary action pulses with no text.
- After ~28s idle, quiet Nib lamp appears bottom-right; click shows one factual line above the hotbar / clear of Copy my hand; never a forced popup.
- Video Settings → Preferences → Help Level cycles Full / Minimal / Off; Off suppresses both stages.
- Ctrl+F9: (1) silent pulse on visible Spin, (2) lamp only until you click, (3) Video Settings with Help Level visible.
- Reduce Motion: pulse becomes a static warm tint (no scale tween).
- No "tier" / "ATK" in the hint lines.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Ctrl+F9 Slice 5 silent pulse | Spin visible and pulsing; no stuck-helper caption | 01-silent-pulse.png |
| 02a | fight | Ctrl+F9 Slice 5 opt-in hint (before click) | Nib lamp only; hint text hidden | 02a-lamp-waiting.png |
| 02b | fight | same stop, click the lamp | one tactical line clear of Copy my hand / hotbar | 02b-hint-open.png |
| 03 | cabin | Ctrl+F9 Slice 5 Help Level | Video Settings open; Help Level row visible | 03-help-level.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261228-slice5-stuck-helper/`
