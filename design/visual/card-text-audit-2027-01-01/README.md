# Card text audit — 2027-01-01

Audit-only frames for Nathan: every major place item/monster ability text appears, outlined by which catalog/script field filled it.

## How to regenerate

```bash
xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
  -s res://scripts/dev/card_text_audit_shots.gd
```

Dev-only. Never preload `scripts/dev/*` from runtime code.

## Friendly field names

| Friendly name | Source field | Color |
|---|---|---|
| The Sentence | `ability` | `#3ECF6E` |
| The Fine Print | `explainer` | `#FF9A3C` |
| The Shift Whisper | `reminder` | `#B070FF` |
| The Log Line | `log_hint` | `#4AA8FF` |
| The Echo | `special_text` | `#FF6FB5` |
| The Name Tag | `call_name` | `#FFD23C` |
| The Picture Row | hotbar icon/glyph plate | white dashed |
| The Starter Whisper | `scripts/item_words.gd` (often from `log_hint` / ops) | `#E8D48A` |
| The Keyword Tip | `keyword_defs` tip body | `#2FD4C4` |
| The Live Number | live Block/Attack/equation values | `#888888` |
| The Card Title | `name` | `#F0E6D8` |
| The Journal Tale | `lore.*.journal` | `#C4A574` |
| The Warning | hardcoded warn strings | `#FF4444` |
| ? | could not attribute | `#888888` |

## Cards shot

Items: `chakram`, `shield`, `throwing_knife`  
Monsters: `fairweather`, `skeleton`, `dragon` (Boss)

## Index

See `index.json` for every frame: `surface`, `subject`, and each outlined label (`field`, `color`, `text_shown`, `bbox`).

See `SUMMARY.md` for which surfaces are clean vs intentionally skipped after the retake.
