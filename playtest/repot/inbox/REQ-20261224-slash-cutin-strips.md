---
id: REQ-20261224-slash-cutin-strips
status: open
priority: high
branch: cursor/slash-cutin-strips-62a8
created: 2026-12-25T01:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → start a fight (or Continue into a fight) → Spin so a Minion / Elite / Boss slash cut-in fires
---

# Slash Cut-In Strips — Option B Dramatic Rank-Color Portraits

Nathan's locked Batch 5 Visual Picker redesign. Combat slash portraits are pure rank-color identity: Minion copper-brown / Elite sapphire steel-blue / Boss pulsing blood-crimson angled cut-in strips. Side ability glyph and ability-family band tint are gone. Cloud agent cannot F5 — local Cursor shoots these on this PR branch.

## What to verify

- Monster slash cut-in is a high-energy angled parallelogram strip with horizontal speed-line accents and a snappy slide-in/out.
- **Minion**: warm copper-brown strip + clean `MINION` badge; subtle speed streaks.
- **Elite**: sapphire steel-blue strip + `ELITE` badge; crisp speed streaks.
- **Boss**: pulsing blood-red / crimson strip + glowing red halo + floating ember sparks + `BOSS` badge.
- Monster pixel sprite is crisp (Nearest) on the left of the strip — **no side icon** clutter.
- Monster title uses **Crimson Pro Bold**; ability shows as an Option B tinted rounded chip (icon + bold colored call name) when the monster has an ability; badges/UI use Nunito.
- Band / flash / edges never pick ability-family hues — rank only.
- Combat wheel position and size do not change when a slash cut-in plays (only a real window resize may move it).
- Never show the word "Tier" on the cut-in.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress; Spin onto a Minion (e.g. Goblin) ability | Copper-brown strip; `MINION` badge; Crimson title; no side glyph | 01-slash-minion.png |
| 02 | fight | Spin / trigger an Elite ability (e.g. Hornet Swarm) | Steel-blue strip; `ELITE` badge; Option B ability chip; crisp streaks | 02-slash-elite.png |
| 03 | fight | Trigger a Boss ability (e.g. Vampire / Dragon) | Crimson strip; pulsing halo; ember sparks; `BOSS` badge | 03-slash-boss.png |
| 04 | fight | Same fight frame before/after a slash (or pause mid-cut-in) | Wheel rect unchanged vs idle fight | 04-slash-wheel-lock.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the word "Tier".

## Outbox path

`playtest/repot/outbox/REQ-20261224-slash-cutin-strips/`
