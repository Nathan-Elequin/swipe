---
id: REQ-20261228-smooth-easing
status: open
priority: normal
pr: 1047
tip_sha: af51070e5
branch: cursor/smooth-easing-motion-bc84
created: 2026-12-28T09:50:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue; Ctrl+F9 for guided reel after Will stops
---

# Smooth easing — loot, Will tally, Rest soup/rope

Cloud ship of Nathan's approved Dec 28 feel change: remaining linear travel on loot flyers, Will point tallies, and Rest Area soup/rope transitions uses cubic/quad/sine easing. Durations and commit timing unchanged. Reduce Motion still snaps. Will tally review stop restages from a clean known Will notch and uses real `bring_home` + shelf prepare/burst/finish (play and R each advance +16, fill diamonds, update Rares, clear floats). Cloud cannot F5 — local Cursor shoots on this PR branch (or `playtest/latest` after merge).

## What to verify

- Loot deal / pick fly arcs feel weighty (ease in-out), not constant-speed.
- Will +N float and gold sparks ease into Grandpa's Will; bar fill still cubic.
- Will tally stop: one +16 on screen; diamonds fill by 16; Rares count moves; R replays cleanly with no ghost +16 and no "did not advance" error.
- Rest room open fade, deeper walk, climb wipe, and soup toss arcs are soft — not linear pops.
- Reduce Motion: loot snaps into the hotbar (no flight); Will/rest still snap/short-fade.
- Ctrl+F9 after Will unlock stops: Smooth Easing captions; Space advances; Esc/F9 exits.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Ctrl+F9 → Space to "Loot flyer easing"; R replay | Shield flying on a curved arc into hotbar; soft land | 01-loot-flyer.png |
| 02 | will_hall | Space to "Will tally easing"; watch enter burst, then R | One visible +16; diamonds fill upward; Rares count > 0; R replays the same without error or ghost float | 02-will-tally.png |
| 03 | rest | Space to "Rest soup and rope easing"; R to soup burst | Soup toss / score sparks in flight; room readable | 03-rest-soup.png |
| 04 | fight | Space to "Reduce Motion"; R replay | Net snaps / short fade into hotbar — no flight across the board | 04-reduce-motion.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261228-smooth-easing/`
