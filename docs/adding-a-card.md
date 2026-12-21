# Adding a card

A card is finished when it has eight pieces. The starter command makes the first three and
the game supplies stand-ins for the next two, so a new card can be played the same day.

| Piece | Where it lives | Who makes it |
|---|---|---|
| Its row (name, rank, numbers, card text) | `data/catalog.json` | the starter |
| Its row on the editors' board | `data/content-board.json` | the starter |
| Being in play | `data/runtime.json`, and `status: live` on its row | the starter with `--live` |
| A picture | see "Picture" below | you. Until then the game shows a "?" tile |
| A sound | `data/sfx-map.json` | you. Until then the stock sound plays |
| What it does | card data, or code in `scripts/main.gd` | see "Behaviour" below |
| An expected result | `data/card-expectations.json` | you. The starter leaves a reminder |
| A journal entry | `data/lore.json` | drafted, then approved by Nathan |
| A rule in the play-test bot | `tools/playbot/rules.js` | you |

See which pieces any card still needs:

```
python3 tools/qa/card_pieces.py --card minotaur     # one card
python3 tools/qa/card_pieces.py                     # rewrite docs/cards/PIECES.md
```

## 1. Start it

```
python3 tools/new_card.py item lucky_coin --name "Lucky Coin" --rank common \
    --text "Gain 6 Block." --like shield --n 6

python3 tools/new_card.py monster bog_toad --name "Bog Toad" --rank minion \
    --hp 4 --atk 2 --area 2 --text ""
```

- Ranks are Common / Uncommon / Rare for items and Minion / Elite / Boss for monsters.
- `--like` copies how an existing card behaves. `--n` changes its number.
- `--recipe` builds an item from the small vocabulary instead (see "Behaviour" below) and
  writes its card text for you:
  `python3 tools/new_card.py item camp_kettle --name "Camp Kettle" --rank common --recipe "block 2, heal 1, keep"`
- Without `--live` the card is built but switched off. Add `--live` to put it in play.
- `--dry-run` prints the row and writes nothing.
- The command refuses retired words in the name or text. The monster facing you is the
  "enemy"; a monster is never an "owner". The full list is in `AGENTS.md`.

The starter places each new row straight after its alphabetical neighbour by id and
touches nothing else, so the diff is only the new card, and two people adding different
cards change different lines and do not collide.

## 2. Behaviour

**An item that works like an existing one** needs no code. Its row carries `ops`, the
behaviour and its number, copied from the `--like` card. Common ones:

| `ops` | Does | Example card |
|---|---|---|
| `{"kind": "blk", "n": 4}` | Gain n Block | Shield |
| `{"kind": "atk", "n": 6}` | n Attack to the enemy you face | Arrow Head (which also costs HP) |
| `{"kind": "heal", "n": 2}` | Heal n | Fairy in a Bottle |
| `{"kind": "atk_neighbor", "n": 4}` | n Attack to a Neighbor you pick | Crossbow |
| `{"kind": "blk_keep", "n": 2}` | Gain n Block; has a Keep condition | Breastplate |
| `{"kind": "defeat_hp"}` | Defeat an enemy with fewer HP than you | The Boot |

Every existing item's behaviour is in `ITEM_OPS` near the top of `scripts/main.gd`, and in
its row's `ops`.

**An item built from the small vocabulary** needs no code either, and no bot rule. Its
`ops` is a recipe: up to four plain steps, carried out in order.

```
"ops": {"kind": "recipe", "steps": [{"do": "attack", "n": 3}, {"do": "block", "n": 2}], "keep": true}
```

| Step | Does |
|---|---|
| `attack` n | n Attack to the enemy you face |
| `block` n | Gain n Block |
| `heal` n | Heal n |
| `draw` n | Draw n items. Last step only, and not on a Keep item: the card leaves your hand first to make room |
| `"keep": true` | The item comes back after the fight, like any Keep item |

Numbers are 1 to 12. If an Attack ends the fight, the steps after it do not happen. The
card counts as an Attack item if it has an attack step, and as a Block item if it has a
block step. The rules live in `scripts/item_recipe.gd`; `item_recipe_selftest` and
`tools/playbot/recipe_test.js` check the game and the bot agree with them. Picking a
target, discarding and anything conditional are not in the vocabulary: those still need
a `kind` of their own.

**An item that does something new** needs a new `kind`, handled in four places in
`scripts/main.gd`. Search for an existing kind such as `"blk_from_hp"` to find all four:

1. `_apply_ops`: what happens when it is used.
2. `_item_view`: the number on the card face, and whether it can be used right now.
3. `_item_rule`: the inspect text. The card text from the catalog is shown as the body.
4. The lists of kinds near `_item_view` that say which family it belongs to (Attack, Block).

Worked example (convert + Draw, no Attack family): `shrapnel_gun` (`kind: shrapnel_gun`).
It reuses `_item_grants_block`, `_atk_blk_item_value`, Scorpion-style `_make_item` rebuilds for
Crossbow/Longbow, `_play_item_transform` for the staggered flip, and `_draw_unseen_item` for
the Draw. Do not rewrite those helpers — call them.

**Multi-swing Attack items** (Wrecking Ball, `atk_wrecking`): each swing must go through
`_deal_atk_at` so Bodyguard, Prism, immunities, and on-hit effects stay live. Cap the
loop, apply overkill through `_player_take_atk` (not `_bleed`), fire `_count_item_use` /
`_commit_after_item_use` once after the loop, and add a duration helper in
`scripts/fx/juice_combat.gd` when the swing speed is not Shark's half-per-repeat.

**A plain monster** (HP and Attack only) needs no code.

**A monster with an ability** needs hooks in `scripts/main.gd`. Find a monster with a
similar trigger and follow its id through the file:

| Trigger | Look at |
|---|---|
| When it arrives | `_maybe_enter_gains` (Rust Bucket, Death Bell) |
| When you Spin it | the calls after the Spin lands in `_on_spin` (Harpy, Merchant) |
| After a counted Item Use while facing it | `_commit_after_item_use` / `_amalgam_after_use` (Amalgam); Scaredcrow also arms Flee there and resolves one Spin after the item-use tail |
| Its Attack or HP is worked out, not fixed | a `formula` on its row, read by `_try_eval_stat_formula` (Bandit, Dire Wolf) |
| When it swings | `_owner_attack` (Hornet Swarm, Dragon) |
| When it is beaten | `_begin_slay` and `_note_death` (Wraith, Clockwork Knight) |
| While it sits on the wheel | `_paint_late_auras` (Commander, Fairy) |

## 3. Picture

- **Item:** save a 32 by 32 PNG as `assets/dungeon/items/<id>.png`. It is found by its file
  name; no table to edit.
- **Monster:** save idle frames as `assets/dungeon/anim/facing/<id>_facing_idle_f0.png`,
  `_f1`, `_f2`, `_f3`. Attack frames go in `assets/dungeon/anim/slash/<id>_slash_f0.png`
  onward. They are found by file name too.
- New PNGs need their `.import` files. Run the engine once with `--headless --import`
  (save folder redirected, see `AGENTS.md`) and commit the `.import` files it writes.

## 4. Sound

Add the card under `lookup.card_id` in `data/sfx-map.json`, pointing at a cue under `cues`
whose files exist in `assets/audio/`:

```
"lucky_coin": {"use": "item.use.lucky_coin"}        items
"bog_toad":   {"ability": "mon.ability.bog_toad"}   monsters
```

## 5. Say what it should do

Replace the card's reminder in `data/card-expectations.json` with a real case:

```
{
	"card": "lucky_coin",
	"says": "Gain 6 Block.",
	"scene": {"blk": 0, "hand": ["lucky_coin"]},
	"do": [{"use": "lucky_coin"}],
	"expect": {"blk": 6}
}
```

`says` must match the card text exactly. If the text changes later, the test fails until
someone re-reads the case. The file's own `doc` lines list every scene key, step and check.

## 6. Check it

```
SMOKE_ONLY='every_card|card_expectations|placeholder_art' bash tools/qa/run_tip_smoke.sh
```

- **every_card_items / every_card_monsters** use every item once and meet every monster
  once (arrive, Spin, swing, beaten). They fail if the game gets stuck, or a card has no
  picture or no rule text, or an item does nothing. An item that needs a particular fight
  to do anything (The Boot needs a weaker monster) gets one in `SCENES` at the top of
  `scripts/dev/every_card_items_selftest.gd`.
- **card_expectations** checks every case in `data/card-expectations.json`.
- **placeholder_art** lists which cards are still wearing the "?" tile.

Then run the whole smoke before opening a pull request, as `AGENTS.md` says.

## 7. Journal and bot

- Draft the journal entry in Grandpa Bartleby's voice and put it in front of Nathan as an
  approve-or-decline card. Only approved wording goes into `data/lore.json`.
- Write it as a field note. The monster or item is the subject: what it looks like, what it
  does and when, and Bartleby's guess at why. He works the rule out by watching and never
  quotes it. Humor comes from what he saw, not from stories about him. About 50 words for a
  monster, about 40 plus a short footnote for an item. Shambling Mound is the model.
- Teach the bot the card in `tools/playbot/rules.js` and check it with the referee. The
  steps are in `tools/playbot/README.md`.

## 8. A card made with a playtester

If the card was designed with a playtester (a victory code holder), add their nickname to
the card's row in `data/catalog.json`:

```json
"designed_with": "Their Nickname"
```

Nothing else is needed. Once the card is live, its journal entry ends with "Designed with
Their Nickname." and it is listed in the small "Designed with Friends" cabinet in the
workshop (`scripts/designed_with.gd`). Use the nickname they chose in the game; it arrives
with their feedback. Leave the field out for every other card.
