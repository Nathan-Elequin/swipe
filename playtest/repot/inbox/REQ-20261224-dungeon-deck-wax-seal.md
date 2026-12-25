---
id: REQ-20261224-dungeon-deck-wax-seal
status: open
priority: high
branch: cursor/dungeon-deck-wax-seal-ef8b
created: 2026-12-25T00:55:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → enter a dungeon fight (or Brand New Adventure into first biome)
---

# Dungeon Deck — Stacked Card Shoe + Glowing Wax-Seal Counter (Batch 5 Option B)

Cloud ship of Nathan's locked Dec 25 Visual Picker redesign. Renders the dungeon deck as a tactile stacked card shoe with callout-matched Minion / Elite / Boss chrome, and anchors a glowing crimson wax-seal remaining-cards badge on top with a crisp tick-down pop. Cloud agent cannot F5 — local Cursor shoots these on this PR branch.

## What to verify

- The dungeon deck reads as a stacked card shoe; thickness visibly shrinks as monsters are drawn (thick early, thin near the Boss).
- The face-up top card's border / wash matches the monster callout rank: copper-brown Minion, silver/steel-blue Elite, glowing crimson Boss.
- Rank plate still says Minion / Elite / Boss — never the word "Tier".
- Monster name on the deck card uses Crimson Pro Bold; the wax-seal numeral uses Nunito.
- Glowing crimson circular wax-seal count badge sits on top of / stamped onto the shoe (not under it, not beside a reroll icon).
- When a card is drawn, the wax-seal count ticks down with an expanding pop-ring / scale pulse + gleam.
- No reroll icon appears beside the dungeon deck.
- Combat wheel size and position do not jump when the deck updates (only a real window resize may move it).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress → first fight with a full-ish dungeon deck | Stacked shoe with thick under-cards; crimson wax-seal count on top; no reroll beside deck | 01-deck-shoe-full.png |
| 02 | fight | Face-up top card is an Elite (or hover / peek Elite) | Steel-blue callout-matched rim/wash; Elite plate; Crimson Pro name | 02-deck-elite-chrome.png |
| 03 | fight | Face-up top card is a Boss (or peek Boss) | Glowing crimson rim/wash; Boss plate; wax seal still on top | 03-deck-boss-chrome.png |
| 04 | fight | Draw / defeat until deck count ticks down once | Wax-seal numeral decreases; pop-ring / gleam readable; stack thinner | 04-deck-wax-tickdown.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- Wheel rect unchanged vs a still before the deck tick (or note nest tween only).
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-dungeon-deck-wax-seal/`
