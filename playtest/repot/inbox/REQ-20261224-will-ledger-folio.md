---
id: REQ-20261224-will-ledger-folio
status: open
priority: high
pr: 917
tip_sha: 133482032
branch: cursor/will-ledger-folio-ba22
created: 2026-12-24T22:20:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: cabin main (fireplace) via F5 playtest hub → Middle Progress → study desk Will (or cabin hotspot The Will)
---

# Grandpa's Will — Lawyer's Ledger Folio

Nathan's locked Visual Picker (Option B primary + Option C primer + Option A first-open cover). Restyles the cabin Will close-up as a warm parchment-and-mahogany metagame progress hub without changing unlock math or enabling Will by default.

## What to verify

- First open (unread Will): traditional formal Will parchment (title, clauses, signature, wax seal) shows first.
- Clicking the seal / parchment turns the page into the Lawyer's Ledger Folio (mahogany frame + parchment page).
- Folio shows unlock progress, next-biome distance, and endgame glance at the top.
- Compact "How it works" primer strip is present (uses existing `nib.lesson.will` / postcard Will lines — no new lore prose).
- Subsection buttons Unlocks / Biomes / Milestones / Rules are clickable and swap the detail panel.
- "Read Will" toggles back to the traditional cover; "Ledger" returns to the folio.
- Later opens (after `will_read`) land on the folio directly.
- No player-facing word "Tier". Crimson Pro Bold on document/page titles; Nunito on body/labels/buttons.
- Close ("Roll it up") still dismisses the modal.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | study / main | Middle Progress cabin; open Will on a save that has never read it (or Brand New → reach Will) | Traditional formal Will cover with unbroken wax seal; signature clear of seal | 01-will-cover-first-open.png |
| 02 | study / main | From 01, click seal or parchment to turn the page | Folio visible: mahogany frame, parchment page, title Grandpa's Will, summary + How it works primer | 02-will-folio-after-turn.png |
| 03 | study / main | On folio, click Biomes | Biomes subsection selected; detail lists open / upcoming areas without "Tier" | 03-will-folio-biomes.png |
| 04 | study / main | Click Read Will, then Ledger | Cover returns, then folio again; chrome labels only | 04-will-read-will-toggle.png |
| 05 | study / main | Re-open Will after it was already read | Lands on folio (not cover); Unlocks section readable | 05-will-folio-reopen.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the word "Tier".

## Outbox path

`playtest/repot/outbox/REQ-20261224-will-ledger-folio/`
