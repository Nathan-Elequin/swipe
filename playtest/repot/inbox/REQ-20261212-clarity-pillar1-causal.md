---
id: REQ-20261212-clarity-pillar1-causal
status: open
priority: high
branch: cursor/causal-resolution-pillar1-1385
tip_sha: bf7c26a0
pr: 630
created: 2026-12-12T00:40:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Tier A monsters/items
---

# Pillar 1 — Causal Resolution & Pacing (Tier A)

Readable cause → beam → effect beats (~0.9s) for high-impact monsters/items. Cloud cannot F5 — Cherry shoots after sync. Wheel spin timing and size must stay unchanged.

## What to verify

- Speed Demon Enter (Challenge **and** Adventure) wipes Moves: full slash → drain beam to Move counter → snap to 0.
- Speed Demon On Spin: portrait → poison beam (if Moves > 0) → crab-style +2 Moves beam/pop (not dumped under the portrait).
- Minotaur full Block only: full-speed slash → beam from shield/Block pip to Minotaur → ATK count-up + uptick SFX.
- Lurker / Snitch: full-speed portraits; Exhaustion→Lurker beams + stat count; Snitch→neighbor beams + ATK count.
- Glass Asp / Poison Frog / Wraith / Amalgam / Eel / Twins / Cube / Bodyguard / Fungal: causal beams (not sound-only).
- Exhaustion: HP drain beat first, then separate +1 Move beam/pop.
- Captain's Wheel: Move-Left arrow → card beam, then Block pop.
- Reduce Motion: beams skipped/shortened; numbers still update. Shift still 3× fast-forwards.
- Wheel never moves/resizes; SPIN_DURATION still 1.56s cubic in-out.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Challenge or Adventure, Speed Demon enters with Moves > 0 | slash + drain beam to Moves + snap to 0 | 01-speed-demon-enter-wipe.png |
| 02 | fight | Spin onto Speed Demon with Moves ≥ 1 | poison beam then +2 Moves crab beam/pop | 02-speed-demon-spin.png |
| 03 | fight | Full-block a Minotaur hit | shield→Minotaur beam + ATK count-up | 03-minotaur-full-block.png |
| 04 | fight | Snitch attacks with living neighbors | portrait then beams to neighbors + ATK ticks | 04-snitch-neighbors.png |
| 05 | fight | Lurker On Spin with Exhaustion in hand | Exhaustion→Lurker beams + HP/ATK count | 05-lurker-on-spin.png |
| 06 | fight | Use Exhaustion | HP drain first, then separate Move +1 pop | 06-exhaustion-two-beats.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request done from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261212-clarity-pillar1-causal/`
