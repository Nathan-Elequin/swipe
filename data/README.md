# The data folder: who writes each file, and who reads it

The game reads these files at start-up. Most are written by the in-game editors (through
`scripts/stable_json.gd`, so a save with no change is no diff) or by hand.
If two files disagree about a card, `catalog.json` is right.

## What the game reads

| File | What it holds | Written by | Read by |
|---|---|---|---|
| `catalog.json` | Every card: name, rank, stats, card text, ability data | The in-game card editor; agents by hand | The game, the editors, the play-test bot, the audits |
| `runtime.json` | Which cards are live, and in which pool | The roster editor | The game |
| `campaign.json` | Areas, dungeon layout, unlock rules | By hand | The campaign |
| `will-order.json` | Numbered unlock line: each packet is one item and one monster. Packets 1–starter_count are Verdant Hollow (all open after the tutorial); the rest drip through Grandpa's Will. Checkpoints open areas. Edited at `design/pools.html` Unlock line | The pools page Save unlock line; `tools/propose_will_line.py` | The campaign |
| `will-desk-last-save.json` | Timestamp of the last Unlock line Save | The pools page | Cursor (will-desk.mdc) |
| `player-copy.json` | Every line of text a player reads, tutorial included | The script editor. **Author-locked:** existing lines change only with Nathan's say-so; new lines go in under new keys | The game |
| `player-copy.csv` | The same lines as a spreadsheet | Exported from the script editor | The script desk tool and the pre-commit check. Not the game |
| `script-names.json` | Names that text can refer to by tag (Nib, Grandpa, the village...) | By hand | The game's text filler |
| `lore.json` | Grandpa's journal entries, monster entries, letters | By hand (Jam and Nathan) | The journal and the trophy hall |
| `keyword-defs.json` | Keyword pop-ups | The keyword editor | The game, the rules card |
| `cheers.json` | The "off" list for cheers, the gold banners for clever plays. Every cheer is on unless its id is listed. The ids are in `scripts/cheer_rules.gd`, the words are the `moment.*` lines in `player-copy.json` | By hand | The game |
| `whats-new.json` | The "What's new" note at the cabin. Add a note with a new id at the top; every line must be true of the build. Optional `you_asked`: changes that came from feedback, each `{"change", "from"}` | By hand | The cabin |
| `sfx-map.json` | Which sound plays for which event or card | Audio tools; by hand | The sound player |
| `cabin-layout.json` | Where things sit in the cabin rooms | The cabin layout editor | The cabin |
| `tutorial-desk.json` | Tutorial desk settings | The tutorial desk tool | The tutorial |
| `content-board.json`, `author-locks.json`, `recent-edits.json`, `editor-pending.json` | The editors' own bookkeeping: card board, which text is locked, the recent-edits list, unsaved work | The in-game editors | The in-game editors |
| `handout-codes.json` | Lockbox codes Nathan hands out (a card early), as fingerprints only | `tools/codes/add_handout_code.py` | The cabin lockbox |
| `playtest-links.json`, `playtest-inbox.json` | Where feedback goes; the local inbox | By hand; the feedback tools | The feedback button and tools |
| `playtested-by.json` | The names under "Playtested by" on the title screen's Credits card. Empty until Nathan fills it | By hand (Nathan) | The Credits card |
| `build_stamp.txt` | The build number. Not tracked; written at export | The export step | The corner stamp, feedback, the "What's new" card |

## Not read by the game

| File | What it is | Status |
|---|---|---|
| `player-copy.additions.json` | Lines once queued to be merged into `player-copy.json` | All 208 are merged. Still an input to the cabin merge and verify tools, so it stays |
| `sfx-map.additions.json` | Sound cues queued to be merged into `sfx-map.json` | Partly merged (the radio and music-bed parts are not) |
| `playtest-ledger.json` | A ledger of playtest requests | Read by one developer script only |
| `catalog.js` | A frozen 2022 spreadsheet export of the cards | Old. Only some design pages read it. Never trust it over `catalog.json` |
| `radio-stations.patch.json` | A proposed change to the radio stations | No reader. Described in the radio swap note under `design/audio/` |
| `defeat-journal-quips-LOCKED-2026-11-02.txt` | Nathan's locked wording for the defeat quotes | Reference only. The live lines are in `player-copy.json` |
| `player-copy.csv.import` | A side file the engine makes because it sees a spreadsheet | Harmless |

## Rules of thumb

- A new card touches `catalog.json`, `runtime.json`, `sfx-map.json` and usually `lore.json`. See `docs/adding-a-card.md`.
- Never hand-edit the editors' bookkeeping files unless you are adding a card and following the recipe.
- Running the game or its tests can rewrite `keyword-defs.json` and other tracked files. Commit by explicit path.
