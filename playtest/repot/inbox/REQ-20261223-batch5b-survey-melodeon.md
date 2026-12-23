---
id: REQ-20261223-batch5b-survey-melodeon
status: open
priority: high
branch: playtest/latest
created: 2026-12-23T08:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → cabin fireplace; force a quick/deeper offramp or finish a first run
---

# Batch 5b — 4-page playtest survey + Snatchwick Melodeon polish

End-of-run offramp is a 4-page wizard (no "Page X of 4"). Melodeon close-up drops Ambience, shows 0–100 volumes, Left/Right station arrows, and seats Gloria in the tube.

## What to verify

- Offramp page 1: "How fun was it?" with 1–10 buttons; no page counter.
- Page 2: 2×2 grid Most fun / Confused / Want more of / Anything else (no "expect to see" / "pick over other games").
- Page 3: Would you buy it? + Recommend to a friend?
- Page 4: optional email, Send, Go deeper (no Keep playing on the form).
- Melodeon: Gloria centered in the top tube; "Station" caption above the dial; station name below; Master/Music/SFX dials only (no Ambience); numbers 0–100; large Left/Right arrows change stations.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | offramp | open quick offramp, stay on page 1 | 1–10 rating row; no "Page 1 of 4" | 01-survey-p1-fun.png |
| 02 | offramp | Next to page 2 | 2×2 text grid with the four short labels | 02-survey-p2-grid.png |
| 03 | offramp | Next to page 3 | Buy + friend choice rows | 03-survey-p3-buy.png |
| 04 | offramp | Next to page 4 | Email + Send + Go deeper; no Keep playing | 04-survey-p4-send.png |
| 05 | cabin radio | open Snatchwick Melodeon | Gloria in tube; Station above dial; Left/Right arrows; three volume dials 0–100; no Ambience | 05-melodeon-close.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261223-batch5b-survey-melodeon/`
