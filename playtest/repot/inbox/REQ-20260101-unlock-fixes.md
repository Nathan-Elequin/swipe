---
id: REQ-20260101-unlock-fixes
status: open
priority: high
branch: cursor/unlock-will-fixes-34ae
created: 2027-01-01T18:50:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: Will unlock reveal (real notch path) + Pool 1 unlock settle
---

# Unlock Will bar / next-area / ability contrast

Cloud agent cannot F5. Verify three unlock issues after the harness vs real-path audit.

## What to verify

- Will road bar shows colored area stretches, studs/notches, and area labels (not blank parchment).
- Header next-area callout is never "until Verdant Hollow" at Unlock 1 (Verdant is the start).
- Item ability / keyword chips on Will + Pool 1 unlock cards read with bright contrast (Attack / Keep not dark brown on brown wood).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | will | real `_will_show_notch` first notch, skip to settled | colored road stretches + studs; next area ≠ Verdant Hollow; item ability readable | after_will_settled.png |
| 02 | will | same path, mid flip | bar already showing stretches while cards flip | after_will_mid_flip.png |
| 03 | pool1 | Pool 1 unlock settled | item keyword chips readable on dark plaques | after_pool1_settled.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- RESULT.md marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20260101-unlock-fixes/`
