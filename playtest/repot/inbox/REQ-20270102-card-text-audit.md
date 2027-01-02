---
id: REQ-20270102-card-text-audit
status: open
priority: normal
branch: cursor/card-text-audit-8062
created: 2027-01-02T00:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: combat hotbar / draft / journal / unlock reveal via F5 on this branch
---

# Card text audit frames

Audit-only PR: annotated screenshots of every major item/monster ability text surface, color-coded by catalog/script field. No runtime behavior change.

## What to verify

- Frames under `design/visual/card-text-audit-2027-01-01/` open and show colored outlines + legend.
- Hotbar default = Picture Row; starter words = Starter Whisper; hover = Sentence; soup draft = Fine Print when explainer exists.
- Monster Shift frames mark The Shift Whisper (canvas-drawn reminder).
- `index.json` / `SUMMARY.md` match what you see.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | hotbar chakram default | Picture Row + Card Title | item_chakram_01_hotbar_default.png |
| 02 | fight | throwing knife starter words on | Starter Whisper under icon | item_throwing_knife_02_hotbar_starter_words.png |
| 03 | fight | chakram hover | Sentence on fly tip | item_chakram_04_hotbar_hover.png |
| 04 | fight | chakram soup/relic slab | Fine Print body | item_chakram_06_draft_soup.png |
| 05 | fight | fairweather Shift | Shift Whisper on wheel | monster_fairweather_03_wheel_hover_shift.png |
| 06 | unlock | shield Will reveal | Sentence / title on face-up card | item_shield_09_unlock_reveal.png |

## Pass criteria

- Outlines are readable; legend names match README friendly names.
- No gameplay regression (audit scripts only under `scripts/dev/`).

## Outbox path

`playtest/repot/outbox/REQ-20270102-card-text-audit/`
