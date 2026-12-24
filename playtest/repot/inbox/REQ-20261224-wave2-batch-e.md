---
id: REQ-20261224-wave2-batch-e
status: open
priority: normal
branch: cursor/wave2-batch-e-e50a
created: 2026-12-24T08:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → Start a fight (or Continue mid-dungeon)
---

# Wave 2 Batch E — Fast Mode, lethal telegraph, Settings SFX

Cloud ship: Animation Speed / Fast Mode labels, lethal Take + hub HP telegraph, Settings/Pause click SFX, Journal Esc/keyboard. Local Cherry must shoot in Godot — cloud cannot F5.

## What to verify

- Settings → Video (or sound/video row) shows **Animation speed: Normal 1x / Fast 1.5x / Turbo 2x** and cycles on click.
- In a fight with incoming damage ≥ Sprout HP, End Combat / Take button shows a crimson lethal warn (skull pulse) and the hub HP bar stays in lethal telegraph without needing hover.
- Scary Mask face shows −1 HP when that same lethal condition is true.
- Pause / Settings buttons play click2 on press; hover plays soft menu hover.
- Grandpa's Journal closes with Esc and advances/closes with Space/Enter; arrows move focus.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | settings | Open Pause → Settings, show Animation speed row | Label reads Animation speed with Normal/Fast/Turbo | 01-settings-speed.png |
| 02 | combat | Fight with lethal incoming (hit ≥ HP), Take arc visible | Take arc crimson lethal warn; hub hearts lethal pulse | 02-lethal-take.png |
| 03 | combat | Same lethal state, Scary Mask in hand | Mask −1 HP face readable with Take lethal | 03-scary-mask-lethal.png |
| 04 | cabin | Open Grandpa's Journal from cabin | Journal open; note Esc closes (caption ok) | 04-journal-keys.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-wave2-batch-e/`
