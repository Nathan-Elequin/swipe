---
id: REQ-20261224-journal-apothecary-cabinet
status: open
priority: high
branch: cursor/journal-apothecary-cabinet-cb0b
base: playtest/latest
created: 2026-12-24T22:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → cabin study → Grandpa's Journal
---

# Journal Apothecary / Cabinet Index (Visual Picker Option B)

Cloud ship of Nathan's locked Dec 24 design: Journal Items/Monsters restyled as a tactile Apothecary / Cabinet Index with distinct Item vs Monster themes and Option B keyword capsule pills. Memories / Outings / Friends stay on the book spread. Cloud agent cannot F5 — local Cursor shoots these on this PR branch.

## What to verify

- Items tab looks warm (parchment / brass-gold wood); Monsters tab looks cool (slate-obsidian / iron-crimson). Not identical cards.
- Index grid is readable; specimen detail shows Crimson Pro title, Nunito body, rank as Common/Uncommon/Rare or Minion/Elite/Boss (never "Tier", never Weak/Tough/Deadly).
- Keyword tags appear as tinted capsule pills (icon + bold colored word) in the filter bar and specimen pane.
- No overflow/clipping at 1680×1040; tabs stay on-screen.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | study / journal | Open Journal → Monsters (bestiary) index with several met monsters | Cool slate-obsidian cabinet; Minions/Elites/Bosses bands; copper/silver/gold cell rims; keyword filter capsules | 01-journal-monsters-cabinet.png |
| 02 | study / journal | Same session → click a monster sprite | Specimen pane: big portrait, Crimson Pro name, Minion/Elite/Boss rank, keyword pills, Nunito ability | 02-journal-monster-specimen.png |
| 03 | study / journal | Switch to Items tab | Warm apothecary parchment / brass frame; Commons/Uncommons/Rares bands; visually distinct from 01 | 03-journal-items-cabinet.png |
| 04 | study / journal | Items → click a card with Attack/Block/Keep | Specimen keyword capsules match Option B chips; no "Tier" anywhere | 04-journal-item-specimen-keywords.png |
| 05 | study / journal | Memories or Outings tab | Book spread still works (photos / postcard); cabinet hidden | 05-journal-book-tabs.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- Item vs Monster chrome is obviously different at a glance.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-journal-apothecary-cabinet/`
