---
id: REQ-20260101-dec31-reversions
status: open
priority: high
tip_sha: 25c7b2a04
branch: cursor/restore-dec31-reversions-dede
created: 2027-01-01T09:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → start a fight with Fairweather; then clear a run and watch Sprout return through clear parade / Rope Exit / cabin exterior
---

# Dec 31 unintended reversion restore

Restores Fairweather grow/shrink Ability wiring + catalog flow, Powder Keg Attack-damage Short Fuse (tip-smoke had forced On-Spin text), story caption bar trim 28, Freeze Ray board pool 2, and Sprout run-home side-run + hub-scale handoff after a dungeon clear.

## What to verify

- Fairweather inspect Ability matches grow/shrink (not Heal-1). After a real Spin her HP/Attack climb by 2. After you Lose HP she drops by 3.
- Powder Keg Ability is Attack-damage Short Fuse (not On Spin Lose 1 HP).
- Cabin story opening multi-line captions are not clipped.
- After dungeon clear → Rope Exit / cabin exterior, Sprout uses side-run frames and stays ~137px (hub size), not a shrunk front-facing run.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | dungeon wheel | Fairweather facing, inspect open | Ability shows Spin +2 / Lose HP −3 (not Heal) | 01-fairweather-inspect.png |
| 02 | dungeon wheel | Spin once with Fairweather alive | Face plate HP/Attack each +2 from start | 02-fairweather-after-spin.png |
| 03 | dungeon wheel | Take real HP loss while Fairweather alive | Face plate HP/Attack each −3 (floor 0) | 03-fairweather-after-lose-hp.png |
| 04 | clear parade / Rope Exit | Finish a run; watch return | Sprout side-profile run, hub-sized (~137px), no shrink handoff | 04-sprout-run-home.png |
| 05 | cabin exterior | Walk into cabin after return | Side-run frames (not front camera run) | 05-cabin-exterior-side-run.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- Cloud headless contact strips under `design/audit-shots/cursor/dec31_reversion/` are supporting only — local F5 shots are the pass/fail source.

## Outbox path

`playtest/repot/outbox/REQ-20260101-dec31-reversions/`
