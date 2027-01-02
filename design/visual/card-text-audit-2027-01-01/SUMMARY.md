# Card-text audit retake (PR #1114)

69 frames · 1 skipped · 0 rejected · no Nib overlay on captured frames.

## Clean surfaces (usable frames)

| Surface | Notes |
|---|---|
| `item.hotbar_default` | Icon-only hotbar; white dashed Picture Row + title |
| `item.hotbar_starter_words` | Starter Whisper on; no Nib |
| `item.hotbar_shift` | Shift held (Main process paused so show_shift sticks) |
| `item.hotbar_hover` | Item fly tip with Sentence |
| `item.draft_core` | Real delve pick-two (both cards) |
| `item.draft_soup` | Real soup item picker |
| `item.journal` | Grandpa's Journal Curiosities specimen |
| `item.trophy_hover` | Trophy Hall Uncommons; name tip |
| `item.trophy_click` | Parchment ability tag on board |
| `item.unlock_reveal` | Will reveal item card |
| `item.log_hover` | Log name + Log Line (`log_hint`) bbox |
| `monster.wheel_slice` | Facing callout |
| `monster.wheel_hover` | Inspect plate |
| `monster.wheel_hover_shift` | Shift Whisper = catalog `reminder` (Fairweather/Skeleton); Dragon falls back to ability |
| `monster.boss_preview` | Dragon faced + inspect |
| `monster.log_hover` | Log Call-name + Log Line |
| `monster.unlock_reveal` | Will reveal monster card |
| `monster.postcard` | Outing postcard (names; little ability) |
| `monster.journal` | Bestiary specimen |
| `monster.trophy_hover` / `trophy_click` | Journal specimen path (minions have no hall boss mount; Dragon may use crest/mount + journal) |
| `monster.rest_card` | Rest-room mount hover plate (rest_mount oak tip) |
| `monster.soup_picker` | Real Boss/Elite soup downgrade picker |

## Intentionally skipped / impossible

| Surface | Reason |
|---|---|
| `monster.*.held_map` | Held map shows no ability text — dropped per retake brief |
| Live keyword-tip chrome on some log rows | `log_hint` is attributed (The Log Line); the live KeywordStack card is not always painted when the pointer is forced in headless capture |
| Hall boss-mount hover for Fairweather / Skeleton | Those are Minions; Trophy Hall only mounts Bosses. Journal is the inspect path |

## Attribution colors (source fields)

- ability → The Sentence `#3ECF6E`
- explainer → The Fine Print `#FF9A3C`
- reminder → The Shift Whisper `#B070FF`
- log_hint → The Log Line `#4AA8FF`
- special_text → The Echo `#FF6FB5` (only when it differs from ability)
- call_name → The Name Tag `#FFD23C`
- hotbar icons → The Picture Row white dashed
- keyword tip → The Keyword Tip `#2FD4C4`
- live numbers → The Live Number grey
- card title → The Card Title

## How frames were taken

`scripts/dev/card_text_audit_shots.gd` · Godot 4 + xvfb · `--rendering-driver opengl3` · tester flags via `fill_complete_save` + Everything cheat (15474) · never preloaded at runtime.
