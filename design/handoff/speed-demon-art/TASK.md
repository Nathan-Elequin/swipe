# speed-demon-art — PixelLab Speed Demon + Enter keyword chips
Checkpoint: playtest/latest   Branch: art/speed-demon   Chat: fresh (Cursor art / PixelLab)
## Read
- `.cursor/rules/art-handoff.mdc`
- `design/handoff/CURSOR-AGENT/README.md` (Crypt Classic, PixelLab, palette)
- `design/paper-fight/done/2026-12-11-speed-demon.md`
- catalog card `speed_demon` in `data/catalog.json`
## Do
1. Generate unique Speed Demon art with PixelLab (`PIXELLAB_API_TOKEN`). Do not hand-draw a full sprite unless PixelLab fails twice.
2. Show: an arch-demon with sunglasses in a hot red convertible, exhaust puffing a cloud of green toxic smoke.
3. Ship: still at `assets/dungeon/extra/speed_demon.png` (16×16 native, store 4× nearest). Facing idle 4 frames if other pool-4 T3s have them (`assets/dungeon/anim/facing/speed_demon_facing_idle_f0..`).
4. Keyword chips: `assets/ui/keyword/kw_enter.png` and `kw_enter_card.png` matching `kw_move` / `kw_spin` size and Crypt Classic. Hover body is already in `data/keyword-defs.json`: "When the Monster joins the Wheel".
5. Wire `speed_demon` in `MONSTER_PNG` in `scripts/dungeon_art.gd`. Set catalog/board `flags.art` true. Nearest, lossless, no mipmaps. One contact sheet on the PR.
6. Branch `art/speed-demon` off `playtest/latest`, PR labeled `ready-to-test`. Do not edit `data/player-copy.json`. Do not show Tier/ATK/atk in new UI. Do not kill Nathan's Godot. Do not butler-push.
## Files you may touch
- `assets/dungeon/extra/speed_demon.png` + `.import`
- `assets/dungeon/anim/facing/speed_demon_*` + `.import`
- `assets/ui/keyword/kw_enter.png`, `kw_enter_card.png` + `.import`
- `scripts/dungeon_art.gd`
- `data/catalog.json` / `data/content-board.json` (`flags.art` only)
- `design/handoff/speed-demon-art/**`
## Acceptance
- Sprite reads as the named object (demon + red convertible + green exhaust), not a recolor of another monster.
- Contact sheet in the PR. Local QA later on Cherry.
## Do not
- Invent player-facing copy. Do not change Speed Demon's Ability/HP/ATK.
- Overwrite Nathan's uncommitted `.import` icon-audit files on `playtest/latest` — work on `art/speed-demon`.
