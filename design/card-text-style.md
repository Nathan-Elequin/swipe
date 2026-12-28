# Spinheritance Card Text Style Guide

Locked with Slice 2 (Causal Clarity), Dec 28 2026. Nathan approved **Monster** as the canonical noun.

## Canonical verbs

| Phrase | Meaning |
|---|---|
| **Attack X** | Blockable hit. Prefer this over "Deal X Attack" or bare "Damage". |
| **Lose X HP** | Unblockable. Never call this Attack. |
| **Defeat** | Instant removal (or the Defeat check on Cheese items). Capitalized. |
| **Neighbor** / **Neighbors** | Always capitalized when naming wheel seats beside you. |
| **Monster** | The only player-facing noun for wheel creatures. Never "enemy" / "Enemy". |
| **On Spin:** | Trigger header when a monster fires as the Spin lands. |
| **Keep** | The item stays after use. |

## Voice

- Items speak in third person about the card ("this item", "Attack 8. If you lose HP, this splits in half.").
- Monsters may keep first-person callout voice ("I Attack twice.") — that is speech, not item copy.
- Never put **tier** in player-facing text. Use **rarity** for items and **rank** (Minion / Elite / Boss) for monsters.

## Exclusions

- **Warhorn** and **Oddjob** — leave data untouched (pending local edits).
- **Living Armor** `reminder` and `explainer` — author-locked; leave those two strings alone. Ability may still follow this guide.

## Lint

`python3 tools/qa/check_card_text_style.py` must pass before merge.
