# Play-test bot

A bot that plays one dungeon by thinking ahead, so we can compare items by how
often they turn a lost dungeon into a survived one.

## The pieces

| File | What it is |
|---|---|
| `rules.js` | A fast copy of the game's rules for every first-area card (plus a few later ones). The bot practises on this. |
| `bot.js` | The bot. Its dungeons use first-area cards only, dealt from bags like the game (a new player's first dungeon). At each choice it tries every option, imagines the rest of the dungeon many times, and keeps the option that ends best. |
| `referee.gd` | Plays scripted fights in the **real game** with no screen and records the state after every action. |
| `run_referee.js` | Runs the referee with a throwaway save folder, so your real save is never opened. |
| `check.js` | Makes random scripted fights, and lists every place the fast copy disagrees with the real game. |

## How it is scored

A dungeon you die in scores 0 to 0.5 depending on how far you got. A dungeon you
survive scores 1, plus the take-home value of your best 3 items left in hand
(placeholder: Common 0.10, Uncommon 0.20, Rare 0.35, for Nathan to set).

## Commands

```
node bot.js 1 200 3          # play one dungeon (seed 3) and print the play-by-play
node bot.js 40 100 100       # play 40 dungeons, report how many survived
node check.js gen 40 cases.json 11
node run_referee.js cases.json real.json     # slow: real game (~25 s per fight)
GAME_DIR=<folder> node run_referee.js ...    # check against another copy of the game
node check.js compare cases.json real.json
```

## Limits

- Only the cards in `rules.js` are modelled: the whole first area, plus Medallion, Helmet, Stone Wall,
  Skeleton and Bandit from later areas. The bot never sees other cards.
- If the game in this folder doesn't compile (someone mid-edit), export the last commit to a
  scratch folder (copy `.godot` and `tools/playbot/*.gd` along) and use `GAME_DIR`.
- The real game takes ~2.5 s per fight, so the referee is for checking, not for playing.
- A bot is not a person: it never misreads a card or plays for fun. Trust it most for
  comparing items with each other.
