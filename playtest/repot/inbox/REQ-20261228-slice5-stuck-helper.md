---
id: REQ-20261228-slice5-stuck-helper
status: open
priority: normal
branch: cursor/slice5-stuck-helper-c657
created: 2026-12-28T09:45:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Continue / Brand New; Ctrl+F9 for guided stops
---

# Slice 5 stuck helper + Help Level

Two-stage stuck help (silent pulse → opt-in Nib lamp) and Settings Help Level (Full / Minimal / Off).

## What to verify

- After ~15s idle in combat (Help: Full), Spin or the primary action pulses with no text.
- After ~28s idle, quiet Nib lamp appears bottom-right; click shows one factual line; never a forced popup.
- Video Settings → Preferences → Help Level cycles Full / Minimal / Off; Off suppresses both stages.
- Ctrl+F9 stops 1–3: silent pulse, opt-in hint on a lethal board, Help Level settings.
- Reduce Motion: pulse becomes a static warm tint (no scale tween).
- No "tier" / "ATK" in the hint lines.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Ctrl+F9 stop 1 (or idle 15s on Spin-ready board) | silent pulse on Spin; no caption from stuck helper | 01-silent-pulse.png |
| 02 | fight | Ctrl+F9 stop 2 (1 HP vs Dragon) | Nib lamp + one tactical line visible; not a modal | 02-optin-hint.png |
| 03 | cabin | Ctrl+F9 stop 3 / Esc Settings → Video | Help Level row shows Full / Minimal / Off | 03-help-level.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261228-slice5-stuck-helper/`
