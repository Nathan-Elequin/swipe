---
id: REQ-20261217-brainiac-countdown
status: open
priority: normal
branch: cursor/brainiac-countdown-c246
created: 2026-12-17T23:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → Shadow Abyss fight with Brainiac on the wheel (Developer Test spawn if needed)
---

# Brainiac Countdown + Abacus per-card + Oligarch speech hold

Pool 5 Elite Brainiac enters with readable speech and an Abacus gift; On Spin he loses HP equal to highest hotbar Block. Oligarch enter speech also holds through gifts. Pixel art + SFX are wired (`flags.art=true`).

## What to verify

- Brainiac enter (not Silenced): speech "Let's see who's smartest" stays readable through the Abacus fly-in, then clears. New Abacus face shows **1**.
- With an older Abacus already at 3+, the gifted Abacus still shows **1** (independent counters).
- Spin onto Brainiac with a high Block face in hotbar: his HP drops by that number (direct chip). Bag of Holding contents do not count. No Block items → no HP change / no chip pop.
- Lethal Spin Defeats him (slay / loot). Silence skips enter gift and Spin loss.
- Oligarch enter: "Here, I bought you something nice" stays readable through both gifts (not missing / frame-0 clear).
- Brainiac shows Pixel wheel / facing / slash art; enter plays vat-bubble SFX; Spin plays psychic zap + countdown VFX.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Brainiac seats / enters | Speech line visible during Abacus gift; Abacus lands showing 1 | 01-brainiac-enter-abacus.png |
| 02 | fight | Older Abacus at 3+ in hand, Brainiac enters | Two Abacus faces: one high step, new one at 1 | 02-abacus-per-card.png |
| 03 | fight | Spin onto Brainiac with a Block item | HP drops by highest Block; intent/plate updates | 03-countdown-spin.png |
| 04 | fight | Oligarch enters | Speech holds through gift fly-ins | 04-oligarch-speech-hold.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-brainiac-countdown/`
