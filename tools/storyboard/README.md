# Spinheritance Cutscene Storyboard

Phone-first web editor for Spinheritance cutscenes: flowchart of every story moment, editable storyboard panels with mock frames, threaded comments, and Figma-like frame markup (pen, shapes, pins, labels).

## Run locally

```bash
cd tools/storyboard
npm install
env -u DATABASE_URL npm run dev
```

Open http://127.0.0.1:3456

Local persistence uses PGlite (`.pglite/`). Published app uses Postgres via `cursor-app.json`.

## Inventory sources

Seeded from `scripts/cabin/cutscene_player.gd`, biome splashes, portal sequences, gazette/lore letters, and the Grandpa's Lantern + Finale pitches — with exact lines from `data/player-copy.json` where they exist.
