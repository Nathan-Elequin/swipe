# speed-demon-art — report

## Status
BLOCKED — PixelLab subscription expired (0 generations, HTTP 402). No sprites shipped. `flags.art` left false. No `ready-to-test` label.

## Checkpoint
`origin/playtest/latest` at worktree start: `149bb488`
Isolated worktree: `C:\Users\Natha\Documents\boss-rush-wt\art-speed-demon`
Branch: `art/speed-demon`

## PixelLab
- Token present (`PIXELLAB_API_TOKEN`, length 36). Not written to any file.
- `GET /v2/balance` (200): `subscription.status=expired`, `plan=Tier 1: Pixel Apprentice`, `generations=0.0/2000.0`, `credits.usd=0.0`.
- Floor guard skipped the batch (balance 0 < 200).
- Probe `POST /v2/create-image-pixflux` 32×32: **402** `Insufficient generations and credits. Generations: 0.0/2000.0, Credits: 0.0`.
- Did **not** hand-draw a full Speed Demon or Enter chip. Handoff allows a hand fix only after PixelLab produces a bad piece twice, not when the account cannot generate.

## Commits
- This report + the generation script for the retry after renewal.

## Files changed
- `design/handoff/speed-demon-art/REPORT.md`
- `design/handoff/speed-demon-art/gen_pixellab.py` (retry script: still 3 seeds, facing 2 seeds, animate 4 frames, Enter chip 2 seeds)

## Files not shipped (blocked)
- `assets/dungeon/extra/speed_demon.png`
- `assets/dungeon/anim/facing/speed_demon_facing_idle_f0..f3.png`
- `assets/ui/keyword/kw_enter.png`, `kw_enter_card.png`
- `scripts/dungeon_art.gd` `MONSTER_PNG`
- catalog/board `flags.art`

## Shots
- Contact sheet: skip (no art)

## Audit
Skipped — no PNG/UI copy changes.

## Deviations
- Did not label the PR `ready-to-test` (nothing to playtest).
- Did not set `flags.art` true.
- Did not butler-push, did not edit `data/player-copy.json`, did not touch Nathan's `playtest/latest` checkout.

## Questions
- [Nathan] Renew PixelLab (nathan.elequin@gmail.com, Tier 1) so `/v2/balance` shows generations again. Then say continue in chat. Do not paste prompts.

## Nathan should look at
Nothing in-game yet. After renewal, the same script targets:
- Still: arch-demon with sunglasses in a hot red convertible, green toxic exhaust; 16 native, store 4× at `assets/dungeon/extra/speed_demon.png`
- Facing idle 4 frames (pool-4 T3 peers are 64×64 / 16×4) at `assets/dungeon/anim/facing/speed_demon_facing_idle_f0..`
- Enter chips matching `kw_move`/`kw_spin` (24 and 48) at `assets/ui/keyword/kw_enter.png` + `kw_enter_card.png`
