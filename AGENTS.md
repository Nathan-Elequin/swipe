# Spinheritance: start here

This page is a map. It tells you what is true today and where to look. If another doc in
this repo disagrees with it, this page wins; fix the other doc.

## The game in three sentences

Grandpa Bartleby Snatchwick died inside the mountain, and you go down to bring his items
back. Monsters sit on a wheel; you spin to face one and use items to attack or block.
Every item you do not use can be taken home, so each fight is "spend it or take it home".

Engine: Godot **4.7.2**, GDScript. Friends play a web build on itch.io.

## What is true today

- **One game mode: the campaign.** "Challenge mode", "Adventure mode" and "Classic" are
  retired. Code and docs that mention them are leftovers, not features. **Endless stays**
  (Nathan, 2026-12-13): it is part of the campaign, not one of the retired modes.
- **When a card's text and the game disagree, the game is right** and the text gets
  corrected (Nathan, 2026-12-13, about Medallion and Bandit).
- **You hold at most 10 items.** Going over forces a discard. Any "50" is old.
- **Nothing is carried between dungeons: it all goes in the soup pot** (Nathan,
  2026-12-15; `scripts/soup_rules.gd`). Going deeper tips the whole hand in, except
  Grandpa's Lantern. Common 2 / Uncommon 4 / Rare 6 pips, anything with Keep 1, tokens and
  curses 0. The pot spends every pip by itself: +1 HP or +1 Move (1 pip), +1 Reroll (2 pips), a pick of two
  items (2/4/6 by rank), a utility pick (4), or one Elite (4) or Boss (6) turned into a
  monster one rank lower. Items are always picked before monsters. Nothing is
  saved. Climbing home still takes everything home, but not once the soup is made. The old
  pip purse, packing screen and "last trip" are gone. It looks like a cauldron; Grandpa
  insists it is soup, and the text must never admit otherwise.
- **Five areas:** Verdant Hollow, Crystal Cavern, Ashen Crypt, Cinder Forge, Shadow Abyss
  (`data/campaign.json`). Difficulty rises only through the mix of monster ranks.
- **HP and Moves carry over between dungeons** (Nathan, 2026-12-15): 6 HP and 4 Moves at
  the start of an outing, then only what is left plus what the soup gives.
  Every rest room first tops you up for free to half, 3 HP and 2 Moves, before the pot
  can be used (Nathan, 2026-12-19); above half, nothing happens. The rest room shows that
  half as a soup-green bowl behind the first 3 hearts and 2 feet; more Moves than fit
  become one foot and a count.
- **Rerolls are a run resource like Moves** (Nathan, 2026-12-20): an outing starts with 1,
  unspent ones carry over, the soup sells them, and one swaps any item offer in the campaign
  (opening picks and the loot pick when a monster enters) for a fresh pair. The count is a
  small badge on the fight screen beside Undo (Wave 1; it used to sit on the right Move
  arrow), and a round badge on the loot pick's Reroll button.
- **Fully blocking a monster counts as beating it.** On purpose.

## Words

| Say | Never say |
|---|---|
| monster (any on the wheel), enemy (the one facing you) | the old "stolen items" word for monsters |
| Minion / Elite / Boss (monster ranks) | Tier, Weak, Tough, Deadly |
| Common / Uncommon / Rare (item ranks) | Tier, starter |
| the campaign | Adventure Mode, Challenge Mode |
| Spinheritance | Swipe, Boss Rush |

The data still stores rank as `tier` 1 to 3 and the repo on GitHub is still named `swipe`.
Those are internal names; players never see them. `tools/qa/check_banned_words.py` fails
the build when a retired word is added to text a player can read.

Write anything Nathan will read (reports, proposals, PR descriptions) the way a game
reviewer would: plain gameplay words, no file paths or ids in the prose.

## Branches and shipping

- **`playtest/latest` is the live branch.** PRs target it. `main` stopped in November; do
  not commit there.
- Nathan edits data in the in-game editors on his own machine and syncs with
  `tools/playtest-sync.sh` (see `tools/PLAYTEST.md`).
- The playtest page is `nathan-elequin/spinheritance-playtest` on itch.io. **Nothing is
  pushed to itch unless Nathan says so.** Never push the frozen public page
  `nathan-elequin/swipe`.

## Where things live

| What | Where |
|---|---|
| Almost all game logic (fights, items, monsters, tutorial rails, telemetry calls) | `scripts/main.gd`, about 39,000 lines. Two agents must not edit it at the same time. |
| The wheel | `scripts/boss_wheel.gd` |
| Playing by keyboard | `scripts/keys/`. `key_fight.gd` holds the fixed fight keys; `key_scan.gd` finds and letters everything clickable on any other screen, so a new screen needs no code (the optional `key_*` metas are listed at its top). Check: `key_play_selftest.gd`; `key_play_bot.gd` plays a whole outing and `key_play_tutorial_bot.gd` the whole tutorial by key presses only |
| Campaign flow, saves, dealing monsters | `scripts/campaign_shell.gd` |
| Home cabin, trophy boards, journal, map, rest room between dungeons | `scripts/home_cabin.gd`, `scripts/cabin/` |
| Animation and feedback | `scripts/fx/` |
| How a monster's ability looks and sounds: its family's flash colour, wheel medallion, cut-in movement and sound, and which family each monster is in | `scripts/fx/ability_families.gd` (one table). A new monster goes in a family there; `ability_families_selftest` fails until it does |
| Cards: stats, text, ability data | `data/catalog.json` (the game reads this; the in-game editor writes it) |
| Saving any file under `data/` from the game | `scripts/stable_json.gd` (whole numbers stay whole, so a Save with no change is no diff) |
| Which cards are live, and in which pool | `data/runtime.json` |
| Every line of player-facing text, tutorial lines included | `data/player-copy.json` |
| Grandpa's Will, the bar that reveals new cards | Rules: `scripts/will_rules.gd`. Points in play: the `_will_*` functions in `scripts/main.gd`; the outing holds the working copy, so Undo covers it. Count-up: `scripts/will_tally.gd`. On screen: `scripts/ui/will_strip.gd`, `scripts/ui/will_reveal_card.gd`; pictures of every state: `scripts/dev/will_shots.gd`. Reveal order: numbered packets in `data/will-order.json` (edit at `http://127.0.0.1:8767/pools.html` Unlock line). Save: `state.will` in `scripts/campaign_shell.gd` |
| Journal and letters | `data/lore.json` |
| Keyword pop-ups | `data/keyword-defs.json` |
| Campaign layout and unlock rules | `data/campaign.json` |
| Nib's one-time lessons during a run (which hint is due, and its words) | `scripts/run_coach.gd`. `main.gd` gathers the facts and shows the line; the cabin save remembers what was said |
| The "?" rules card (how a fight works, keyword list) | `scripts/ui/rules_card.gd` |
| What the next Spin does for certain (the Spin hover's marks, and the wheel waiting when that Spin alone would take the last HP). The "Next Spin" strip beside the wheel was removed on 2026-12-26 | Rules: `scripts/next_spin.gd` (pure). `_sync_next_spin` and `_next_spin_hold` in `main.gd` hold the wheel by handing Spin back, the same way a new dungeon does |
| The short tutorial (the full one's own lines, cut after the Goblin fight) | `short_beats()` in `scripts/tutorial_guide.gd` |
| Resume after closing the tab (one save, written in the rest room, thrown away the moment the player walks on) | `DESCENT_PATH` in `scripts/campaign_shell.gd`; `_descent_save_*` and `_playtest_resume_descent` in `scripts/main.gd`. A run left mid-dungeon still ends at boot, on purpose |
| The outing record (journal's Outings tab, the postcard) and Grandpa's dares | `scripts/run_record.gd`, `scripts/run_dares.gd` (both pure, no scene needed), `scripts/ui/postcard_card.gd`; `main.gd` keeps the tally in `_outing` |
| Cheers: the gold banner for a clever play (at most one per fight, the best one on the postcard) | Which cheers, their ranks and what earns each: `scripts/cheer_rules.gd` (pure; check `cheer_rules_selftest`). Words: `moment.*` in `data/player-copy.json`. Switch one off: `data/cheers.json`. `main.gd` gathers the facts in the `_cheer_*` functions |
| The soup pot | Rules: `scripts/soup_rules.gd`. The show (pot, flying items, rewards, HP and Moves board): `scripts/cabin/soup_pot.gd`. Game state: the `_soup_*` functions in `scripts/main.gd`. Stand-in art: `tools/art/make_soup_pot.py` |
| The next dungeon's monsters, dealt on entering the rest room | `_campaign_deal_ahead` in `scripts/main.gd`, kept on the run as `ahead`. The Boss list over the portal (`scripts/ui/boss_preview.gd`) reads it |
| The "What's new" note at the cabin | `data/whats-new.json` (add a note with a new id at the top; every line must be true of the build) and `scripts/ui/whats_new_card.gd` |
| Editor F5 test notes (hub column) | `scripts/dev/f5-test-board.json` plus `scripts/dev/f5_test_board.gd`. Cursor / Spin / Pixel prepend a dated block on every ship. Editor F5 only; itch never sees it. F9 Review Reel stops are listed live from the playlists. |
| A plain parchment pop-up card (title, text, buttons, Esc to close) | `scripts/ui/parchment_card.gd`. Extend it; do not build another |
| Self-tests | `scripts/dev/*selftest*.gd`, run by `tools/qa/run_tip_smoke.sh` |
| Play-test bot (fast rules copy plus a referee that replays fights in the real game) | `tools/playbot/` |
| Timing bench and speed scoreboard | `tools/bench/`, `tools/qa/speed_scoreboard.py`, `docs/perf/` |
| Playtest feedback worker and dashboard | `tools/playtest-inbox/`, `playtest/telemetry.html` |

**Adding a card** starts with one command, `tools/new_card.py`, and the recipe in
`docs/adding-a-card.md`. A new card plays the same day with a "?" stand-in picture
(`placeholder` in `scripts/dungeon_art.gd`) and the stock sound. An item that works like
an existing one needs no code; anything new is per-card code in `scripts/main.gd`.

| Card tool | What it is for |
|---|---|
| `tools/new_card.py` | Starts a card: its rows in the catalog and the editors' board, and a reminder to write its expected result |
| `tools/qa/card_pieces.py` | Which pieces each card still needs (picture, movement, sound, text, journal, test, bot). Writes `docs/cards/PIECES.md` |
| `data/card-expectations.json` | "The card says, the card does": what each card should do, checked against the real game by `card_expectations_selftest` |
| `every_card_items_selftest`, `every_card_monsters_selftest`, `every_card_monsters_beaten_selftest` | Use every item once; meet and beat every monster once. Shared helper: `scripts/dev/every_card_lib.gd` |
| `data/README.md` | Who writes and who reads each file under `data/` |

The catalog is the one record of a card's text. `scripts/main.gd` holds what a card does,
never a second copy of what it says.

**Nib only talks when the wheel is still.** After a fight the wheel Spins again by itself,
so the only calm moments are the start of a dungeon (before the player's first Spin) and
the gap the game makes on purpose: `_maybe_auto_spin` waits for any open lesson. A new
one-time lesson goes in `scripts/run_coach.gd` with its "said" flag kept by name
(`home_cabin.needs_lesson("coach.<id>")`), not as a new save field. Never open Nib's
speech box from a place that does not hold the Spin.

## Checking a change

```bash
./tools/qa/run_tip_smoke.sh                    # load gate, every self-test, banned words, web loading page
SMOKE_ONLY=load_gate ./tools/qa/run_tip_smoke.sh   # just "does the game still load"
python3 tools/qa/check_banned_words.py
python3 tools/qa/check_web_shell.py              # the web loading page template
```

Details are in `tests/README.md`. Cloud agents that cannot run Godot should at least read
the CI result of the Tip smoke job before calling work done. A green run is expected but
is not enforced by GitHub: Nathan chose to keep merging unblocked (2026-12-13).

**Save safety.** Running the game or a self-test headless writes to the real save under
`%APPDATA%/Godot/app_userdata/Spinheritance` unless the save folder is redirected.
`tools/qa/run_tip_smoke.sh`, `tools/qa/run_softlock_fuzz.sh`, `tools/bench/run_bench.sh`
and `tools/playbot/run_referee.js` all redirect it to a temp folder. Use them instead of a
bare `godot --script`.

**Hooks.** `tools/dev/install-hooks.ps1` installs the pre-commit hook (secrets, local-only
files, retired words). Do not bypass it with `--no-verify`.

## Deeper docs that are still current

- `docs/dev/standing-rules.md`: standing rules Nathan locked on 2026-12-28 (progression story, card text linter, combat pace, wheel honesty, no combat modals, silent help, audio variety, review reel, web/data hygiene)
- `tests/README.md`: the test run, the fuzz, the word check, the scoreboard
- `tools/PLAYTEST.md`: syncing a local copy before playing
- `tools/playbot/README.md`: the play-test bot
- `tools/bench/README.md`: reading bench numbers
- `docs/perf/`: lag reviews and the speed scoreboard
- `.cursor/rules/`: Cursor's working rules (art handoff, playtest inbox, author locks)

Older design notes are in `design/` and `design/archive/`. Many describe the retired
modes and the old thief story; treat them as history.

## Newest design wins (Nathan, 2027-01-01)

- Nathan's newest saved design for any card, item, monster, animation, or screen supersedes every older version: older card text, older catalog fields (`flow` / `defined` / `explainer` / `reminder` / `log_hint`), older content-board text, older local files, and older tests.
- Tests follow the newest design, never the reverse. Never change game data or behaviour to make a stale test pass; update the test.
- When merging or preserving local edits, check you are not re-introducing an older version of something changed more recently (the Dec 29 preserve commit and the #1094 tip-smoke fix rolled back Fairweather, Powder Keg, Sprout's run-home, and more). Compare against git history; keep the newest intentional edit.
- Where catalog and content-board disagree, the side Nathan edited most recently wins, card by card; make all fields and runtime match it.
- Only ask Nathan (as a clickable question) when two edits are equally new and genuinely conflict.
- Never force-push, reset, stash, or touch `data/editor-pending.json`.

Cursor also loads this from `.cursor/rules/newest-design-wins.mdc`.
