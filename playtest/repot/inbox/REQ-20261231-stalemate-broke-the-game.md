---
id: REQ-20261231-stalemate-broke-the-game
status: open
priority: normal
branch: cursor/stalemate-broke-the-game-7072
created: 2026-12-31T21:50:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: playtest hub → Middle Progress → any dungeon with Freeze Ray + last Scurry Mouse (or force via selftest shots)
---

# Soft-lock secret ending — ribbon + parchment

Spin-10 stalemate ending UI: ribbon banner and scrawled parchment over the fight.

## What to verify

- After 10 consecutive no-HP-loss spins on the same Monster, a ribbon lowers from the top reading exactly: `Congratulations, you broke the game!`
- Parchment under it reads exactly: `You deserve a prize: Here, how about you just win this dungeon?`
- Fanfare plays (confirm_big placeholder if no trumpet asset).
- Every living Monster is then defeated with Grandpa's Lantern sweep visuals.
- Normal dungeon clear / rewards follow.
- Journal → Bests shows **Broke the game** once the badge is set.
- Game speed returns to normal after the ending (and after any mid-streak HP loss).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | spin-10 stalemate ending settled | ribbon + parchment both readable | 01-ribbon-parchment.png |
| 02 | cabin journal | Bests page after badge earned | "Broke the game" line visible | 02-journal-badge.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261231-stalemate-broke-the-game/`
