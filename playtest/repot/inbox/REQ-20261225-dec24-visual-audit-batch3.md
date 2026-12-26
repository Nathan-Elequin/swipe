---
id: REQ-20261225-dec24-visual-audit-batch3
status: needs_fix
priority: high
branch: cursor/dec24-visual-audit-batch3-37fc
base: playtest/latest
created: 2026-12-25T06:15:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New (opening cutscene) / Middle Progress → Will unlock boards / portal biome unlock / Journal Items+Monsters / workshop CodesignerDoor
---

# Dec 24 Visual Audit — Batch 3 (Unlock Boards, Opening Cutscene, Co-Designer, Journal)

Cloud fix for Cherry F5 screens 02, 08, 09, 12, 25, 26. Cloud agent cannot F5 — local Cursor shoots these on this PR branch. Does **not** cover Will first-open / Melodeon / Pause / Settings / Help / Goal Picker (Batch 2).

## What to verify

- Unlock boards (Items/Monsters): Common / Uncommon / Rare rows and Minion / Elite / Boss rows have **zero Rect2 overlap**; keyword chips never cover the row above; Stirring Next + Onward stay inside 1680×1040.
- Biome unlock uses **Portal Ignition** (cinemascope + Stirring Next) — **not** the Items/Monsters trunk+stage board.
- Opening cutscene multi-line dialogue (e.g. "I hear you're a biter.") fits fully inside the caption banner — no bottom slice.
- Co-Designer room: Nib dialogue wraps without mid-word clipping; shelves are populated with co-designed cards **and** credit/curio plaques (not one lonely mushroom).
- Journal: keyword filter strip fits inside the cabinet; monster bottom row not half-clipped; "Close the book" does not overlap Feedback; Abacus detail shows resolved numbers with **zero** raw `{1}` / `(1)` tokens.
- Nunito body / Crimson Pro Bold titles only; never "Tier".

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | unlock items/monsters | Trigger a Will / bucket unlock with Common+Uncommon+Rare and Minion+Elite+Boss | Rows separated; no Rare-over-Uncommon or Boss-over-Elite; Onward fully on-screen | 01-unlock-rows-no-overlap.png |
| 02 | unlock biome | Trigger a gold portal / biome unlock (Crystal / Cinder) | Portal Ignition cinemascope + Stirring Next; **no** Items/Monsters halves; Onward clear | 02-biome-portal-ignition.png |
| 03 | opening cutscene | Brand New → panel with "I hear you're a biter." | Full dialogue visible inside banner; no bottom clipping | 03-opening-cutscene-biter.png |
| 04 | codesigner | Middle Progress → workshop → CodesignerDoor | Full shelves with plaques/curios; Nib talk (if any) not mid-word clipped | 04-codesigner-shelves.png |
| 05 | journal items | Journal → Items → keyword filters + Abacus specimen | Keyword strip inside panel; Close clear of Feedback; Abacus text has no `{1}`/`(1)` | 05-journal-items-abacus.png |
| 06 | journal monsters | Journal → Monsters → scroll to bottom row | Bottom portraits fully visible; Close clear of Feedback | 06-journal-monsters-bottom.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-dec24-visual-audit-batch3/`

## Re-shoot notes (Dec 25 review)

Re-shoot missing/unproven only (godot-mcp, real player path):

- `02` — Portal Ignition (biome unlock cinemascope).
- `04` — Co-Designer workshop room (shelves + plaques).
- `05`–`06` — Journal Items (Abacus / keyword strip) and Journal Monsters (bottom row).
