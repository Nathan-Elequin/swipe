#!/usr/bin/env node
// The bot's copy of the small ability vocabulary (see scripts/item_recipe.gd).
// Cards here exist only inside this test. Run: node tools/playbot/recipe_test.js
'use strict';
const R = require('./rules.js');
let fails = 0;
function check(what, ok) { if (!ok) { fails++; console.log('FAIL ' + what); } }
function card(id, ops) { const c = { id, tier: 1, ops }; R.ITEM_CARD[id] = c; R.ITEMS[id] = R.recipeRule(c); return id; }
function fight(itemId, faceHp, hp) {
  const s = { hp, blk: 0, poison: 0, hand: [], uid: 0, draws: ['sai'], wheel: ['golem', 'goblin', 'skeleton'].map(R.makeMonster) };
  s.wheel[0].hp = faceHp;
  const h = R.addItem(s, itemId);
  R.addItem(s, 'shield');
  R.startFight(s, 0);
  R.apply(s, { do: 'use', uid: h.uid });
  return s;
}
const inHand = (s, id) => s.hand.find(h => h.id === id);

let s = fight(card('t_jab_guard', { kind: 'recipe', steps: [{ do: 'attack', n: 2 }, { do: 'block', n: 3 }] }), 8, 6);
check('2 Attack on 8 HP leaves 6', s.wheel[0].hp === 6);
check('then 3 Block', s.blk === 3);
check('used once: gone from the hand', !inHand(s, 't_jab_guard'));
check('counts as an item that Attacks', R.ITEMS.t_jab_guard.atk === true);

s = fight(card('t_kettle', { kind: 'recipe', steps: [{ do: 'block', n: 2 }, { do: 'heal', n: 1 }], keep: true }), 8, 3);
check('2 Block', s.blk === 2);
check('Heal 1 from 3 HP', s.hp === 4);
check('Kept: still in the hand, waiting', !!inHand(s, 't_kettle') && inHand(s, 't_kettle').wait === true);
check('counts as a Block item', R.ITEMS.t_kettle.blkItem === true);

s = fight(card('t_big_swing', { kind: 'recipe', steps: [{ do: 'attack', n: 5 }, { do: 'block', n: 4 }] }), 3, 6);
check('an Attack that ends the fight stops the Block after it', s.blk === 0);

s = fight(card('t_tonic', { kind: 'recipe', steps: [{ do: 'heal', n: 1 }, { do: 'draw', n: 1 }] }), 8, 2);
check('Heal 1 from 2 HP', s.hp === 3);
check('the draw item left the hand', !inHand(s, 't_tonic'));
check('and one item was drawn', !!inHand(s, 'sai'));

const odd = R.recipeRule({ id: 'x', tier: 1, ops: { kind: 'recipe', steps: [{ do: 'explode', n: 3 }, { do: 'block', n: 99 }, { do: 'draw' }], keep: true } });
s = { hp: 6, blk: 0, poison: 0, hand: [], uid: 0, draws: [], wheel: ['golem', 'goblin', 'skeleton'].map(R.makeMonster) };
R.ITEM_CARD.t_odd = { id: 't_odd', tier: 1 }; R.ITEMS.t_odd = odd;
const h = R.addItem(s, 't_odd'); R.startFight(s, 0); R.apply(s, { do: 'use', uid: h.uid });
check('an unknown step is skipped and a number is capped at 12', s.blk === 12);
check('a draw item is never Kept', !inHand(s, 't_odd'));

for (const id of ['t_jab_guard', 't_kettle', 't_big_swing', 't_tonic', 't_odd']) { delete R.ITEMS[id]; delete R.ITEM_CARD[id]; }
console.log(fails ? `RECIPE_BOT_FAIL ${fails}` : 'RECIPE_BOT_OK');
process.exit(fails ? 1 : 0);
