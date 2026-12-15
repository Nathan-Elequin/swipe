// One plain line on how much an item helps the bot.
//   node tools/playbot/balance_line.js <item id> [dungeons] [tries] [seed]
//
// Plays the same dungeons twice: once as dealt, once with the item added to the
// starting hand. Only items the copy knows (see coverage.js) can be asked about.
// Defaults: 30 dungeons, 40 tries per choice, seed 1. More dungeons = steadier numbers.

'use strict';
const R = require('./rules.js');
const BOT = require('./bot.js');

const [id, nArg, triesArg, seedArg] = process.argv.slice(2);
const n = Number(nArg || 30), tries = Number(triesArg || 40), seed = Number(seedArg || 1);
const name = ((R.ITEM_CARD[id] || R.MON_CARD[id] || {}).name || id || '').replace(/[{}]/g, '');

if (!id) { console.log('usage: balance_line.js <item id> [dungeons] [tries] [seed]'); process.exit(1); }
if (R.MONSTERS[id]) { console.log(`${name} is a monster. This line only compares items.`); process.exit(1); }
if (!R.SUPPORTED.items.includes(id)) { console.log(`The copy does not know ${name} yet (see coverage.js), so the bot cannot play it.`); process.exit(1); }

let winsWith = 0, winsWithout = 0, scoreWith = 0, scoreWithout = 0, kept = 0;
for (let d = 0; d < n; d++) {
  const base = BOT.playDungeon(seed + d, tries, null);
  const plus = BOT.playDungeon(seed + d, tries, null, { extra: id });
  if (base.survived) winsWithout++;
  if (plus.survived) winsWith++;
  scoreWithout += base.score; scoreWith += plus.score;
  if (plus.extraKept) kept++;
}
const pct = (x) => `${Math.round(100 * x / n)}%`;
console.log(`${name}: survived ${winsWith} of ${n} dungeons with it (${pct(winsWith)}), ${winsWithout} of ${n} without (${pct(winsWithout)}); ` +
  `average score ${(scoreWith / n).toFixed(2)} with, ${(scoreWithout / n).toFixed(2)} without; still in hand at the end ${kept} times.`);
