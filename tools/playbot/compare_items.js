// Item comparison: how much does one extra copy of an item help?
//   node compare_items.js <dungeons> <tries> [seed] [item,item,...]
// Every item plays the SAME dungeons (same seeds, so the same monsters and starting
// hand). The only difference is one extra card. The baseline plays with no extra.
'use strict';
const B = require('./bot.js');
const R = require('./rules.js');

const [n = 100, tries = 10, seed = 5000, only] = process.argv.slice(2);
const N = Number(n), T = Number(tries), S = Number(seed);
const items = only ? only.split(',') : R.SUPPORTED.items.filter(id => R.ITEM_CARD[id].pool === 1);

function run(extra) {
  let won = 0, hp = 0, kept = 0; const per = [];
  for (let d = 0; d < N; d++) {
    const res = B.playDungeon(S + d, T, null, extra ? { extra } : {});
    per.push(res.survived);
    if (res.survived) { won++; hp += res.hp; if (res.extraKept) kept++; }
  }
  return { won, hpAvg: won ? hp / won : 0, kept, per };
}

const t0 = Date.now();
const base = run(null);
console.log(`Baseline (no extra card): survived ${base.won}/${N}, avg HP left ${base.hpAvg.toFixed(2)}`);
const rows = [];
for (const id of items) {
  const r = run(id);
  // Luck margin: count dungeons that flipped each way. Pure chance moves the gain by
  // about the square root of the flips, so twice that is our "could be luck" line.
  let saved = 0, lost = 0;
  r.per.forEach((w, d) => { if (w && !base.per[d]) saved++; if (!w && base.per[d]) lost++; });
  rows.push({ id, ...r, saved, lost, margin: 2 * Math.sqrt(saved + lost) });
  console.log(`  ${R.ITEM_CARD[id].name.padEnd(16)} survived ${r.won}/${N}`);
}
const rankName = { 1: 'Common', 2: 'Uncommon', 3: 'Rare' };
rows.sort((a, b) => b.won - a.won || b.hpAvg - a.hpAvg);
console.log(`\nExtra item         rank      survived  gain   luck±  HP left  kept unused`);
for (const r of rows) {
  const c = R.ITEM_CARD[r.id];
  console.log(`${c.name.padEnd(18)} ${rankName[c.tier].padEnd(9)} ${String(r.won).padStart(4)}/${N}  ${((r.won - base.won >= 0 ? '+' : '') + (r.won - base.won)).padStart(4)}  ${('±' + Math.round(r.margin)).padStart(5)}${Math.abs(r.won - base.won) > r.margin ? '*' : ' '}`.padEnd(52) +
    `${r.hpAvg.toFixed(2).padStart(5)}    ${r.won ? Math.round(100 * r.kept / r.won) : 0}%`);
}
console.log(`\n${((Date.now() - t0) / 60000).toFixed(1)} min`);
