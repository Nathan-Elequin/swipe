# Play-test bot

A bot that plays one dungeon by thinking ahead, so we can compare items by how
often they turn a lost dungeon into a survived one.

## The pieces

| File | What it is |
|---|---|
| `rules.js` | A fast copy of the game's rules for the cards it knows (run `coverage.js` for the list). The bot practises on this. |
| `bot.js` | The bot. Its dungeons use first-area cards only, dealt from bags like the game (a new player's first dungeon). At each choice it tries every option, imagines the rest of the dungeon many times, and keeps the option that ends best. |
| `referee.gd` | Plays scripted fights in the **real game** with no screen and records the state after every action. |
| `run_referee.js` | Runs the referee with a throwaway save folder, so your real save is never opened. |
| `check.js` | Makes random scripted fights, and lists every place the fast copy disagrees with the real game. |
| `verify.js` | One command for the whole check: makes fights, plays them on several referees at once, compares. |
| `coverage.js` | Prints how many live cards the copy knows, and which ones it does not. |
| `balance_line.js` | Plays the same dungeons with and without one item and prints one plain line. |

## What it knows

81 of the 148 live cards: 46 of 79 items and 35 of 69 monsters (December 2026).
`node tools/playbot/coverage.js` prints the current numbers and the cards still unknown.
A card only counts as known once the referee's fights agree with the copy for it.
Poison Frog is written but set aside: in the real game the Poison for hitting it arrives
late, so the result depends on timing.

## How it is scored

A dungeon you die in scores 0 to 0.5 depending on how far you got. A dungeon you
survive scores 1, plus the take-home value of your best 3 items left in hand
(placeholder: Common 0.10, Uncommon 0.20, Rare 0.35, for Nathan to set).

## Commands

Run these from the game folder.

```
node tools/playbot/bot.js 1 200 3          # play one dungeon (seed 3) and print the play-by-play
node tools/playbot/bot.js 40 100 100       # play 40 dungeons, report how many survived
node tools/playbot/coverage.js             # cards known / live cards, and what is still unknown
node tools/playbot/balance_line.js crowbar 30   # one line: 30 dungeons with Crowbar added, and the same 30 without

node tools/playbot/verify.js 96 7 all 16               # 96 random fights, seed 7, every known card, 16 referees at once
node tools/playbot/verify.js 96 7 crowbar,mouse 16     # the same, leaning on the cards you name

# The same check by hand, one referee (slow: ~25 s per fight):
node tools/playbot/check.js gen 40 cases.json 11 [cards to lean on]
node tools/playbot/run_referee.js cases.json real.json
GAME_DIR=<folder> node tools/playbot/run_referee.js ...    # check against another copy of the game
node tools/playbot/check.js compare cases.json real.json
SEEN=1 node tools/playbot/check.js compare cases.json real.json   # also list how many matched steps each card took part in
```

`verify.js` prints "N fights, M steps checked, N fights fully matched" when the copy
and the game agree everywhere. Sixteen referees finish about 100 fights in four minutes.

## What the check compares

After every Spin and every click: your HP, Block and Poison, the monster you face, every
monster's HP, Attack and Poison, the items in hand, **the number printed on each item**
(for items whose rule has `num`), **which items the game would refuse right now**, any
open prompt, monsters Defeated and times you lost HP.

A fight in the check starts with 3 to 6 monsters (some already hurt), 3 to 6 items and
6 to 14 clicks. Every Spin lands where the case says (first Spin, the Spin after each
fight, the Spin after a Flee), and the copy follows the seats the real game reports.
Random draws come from a short list of known items, and the copy takes whichever item
the real game drew.

## How to add a card

1. Read what the **game** does (search `scripts/main.gd` for the card's id). When the
   card's text and the game disagree, copy the game and put a `GAME:` comment on the rule.
2. Write the rule in `ITEMS` or `MONSTERS` in `rules.js`, in the style of its neighbours.
   An item is usually one `use` function. Add `can` if the game can refuse the click,
   `num` if the card shows a number that changes, `choose`/`pick` or `target`/`onTarget`
   if it opens a prompt. A monster's ability goes where it happens: `startFight` (on Spin),
   `monsterSwings` (when it swings), `hitAt` (when it is hit), `onDefeated`, and so on.
3. Add its id to `PENDING` in `rules.js`. Pending cards are not dealt to the bot and do
   not count as known.
4. Run `node tools/playbot/verify.js 128 <seed> <your card ids> 16`. Read each
   disagreement, fix the rule, and compare again. Re-comparing a finished run costs nothing:
   `node tools/playbot/check.js compare <folder>/cases.json <folder>/real.json`
   (the folder is printed by `verify.js`).
5. Check with `SEEN=1` that the card really acted in a good number of matched steps. A card
   that never got used has not been checked.
6. When its fights all agree, and a run with `all` still agrees, take it out of `PENDING`.
7. If the card hands you an item by rule (Juggernaut's Shield), add that item to `SELF_MADE`
   in `check.js` so the check does not mistake it for a random draw.

## Limits

- Only the cards in `rules.js` are modelled. The bot never sees other cards.
- The referee fights on the game's test wheel: no dungeon deck behind it, and no Moves unless the
  case sets them. Cards that need the deck (Catapult, Padlock, Trapper) cannot be checked this way.
- Where the game flips a coin the copy needs to be told the result (Berserker, Lucky Nickel).
  The check fixes those coins; the bot's dungeons roll them.
- If the game in this folder doesn't compile (someone mid-edit), export the last commit to a
  scratch folder (copy `.godot` and `tools/playbot/*.gd` along) and use `GAME_DIR`.
- The real game takes ~2.5 s per click, so the referee is for checking, not for playing.
- A bot is not a person: it never misreads a card or plays for fun. Trust it most for
  comparing items with each other.
