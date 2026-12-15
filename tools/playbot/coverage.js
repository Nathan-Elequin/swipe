// How much of the live game the fast copy knows.
//   node tools/playbot/coverage.js
// "Live" = the item and monster lists in data/runtime.json (what the game deals).
// "Known" = in rules.js and agreed with the real game by the referee.

'use strict';
const R = require('./rules.js');
const RUNTIME = require('../../data/runtime.json');

function report(label, live, known, cards, pending) {
  const have = live.filter(id => known.includes(id));
  const missing = live.filter(id => !known.includes(id));
  console.log(`${label}: ${have.length} known of ${live.length} live`);
  const name = id => ((cards[id] && cards[id].name) || id).replace(/[{}]/g, '').replace(/^./, c => c.toUpperCase());
  const waiting = missing.filter(id => pending.includes(id));
  const unknown = missing.filter(id => !pending.includes(id));
  if (waiting.length) console.log(`  written, not yet agreed with the game (${waiting.length}): ${waiting.map(name).join(', ')}`);
  console.log(`  still unknown (${unknown.length}): ${unknown.map(name).join(', ') || 'none'}`);
  const extra = known.filter(id => !live.includes(id));
  if (extra.length) console.log(`  known but not live: ${extra.map(name).join(', ')}`);
  return have.length;
}

const items = report('Items', RUNTIME.items, R.SUPPORTED.items, R.ITEM_CARD, R.PENDING);
const monsters = report('Monsters', RUNTIME.monsters, R.SUPPORTED.monsters, R.MON_CARD, R.PENDING);
console.log(`Cards known: ${items + monsters} of ${RUNTIME.items.length + RUNTIME.monsters.length} live cards`);
