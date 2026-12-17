---
id: REQ-20261217-barkeep-toast
status: open
priority: normal
branch: cursor/barkeep-toast-ebff
created: 2026-12-17T03:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Dev Test (or Middle Progress) → seat Barkeep between two living monsters → Spin onto Barkeep
---

# Barkeep toast prompt

Cloud ship of the Barkeep Minion (Pool 5). Placeholder magenta PNG until Pixel delivers art. Verify the Merchant-style drink pick UI and that Silence skips it.

## What to verify

- Spinning onto Barkeep opens speech/cue plus two clickable drink tiles on the hotbar (Heal 3, Poison 3).
- No Decline / Done escape — must pick one.
- Heal path: player capped at 6; living Neighbors can overheal.
- Poison path: player Poison waits for next Spin; Neighbors keep stacks.
- Quiet Bell / silenced Barkeep: no prompt.
- Placeholder art is loud magenta "?"-style stand-in, not mistaken for finished art.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Barkeep facing after Spin, toast open | two drink tiles + speech/cue; wheel dimmed | 01-toast-prompt.png |
| 02 | fight | same fight, after Heal pick | player HP healed; Neighbors gained HP | 02-after-heal.png |

## Pass criteria

- Shots at 1680×1040.
- Prompt readable without guessing.
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261217-barkeep-toast/`
