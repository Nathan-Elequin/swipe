// Why is Spiked Flail weak? Watch every real use, then try what-if versions of the card.
//   node flail_study.js watch <dungeons>
//   node flail_study.js whatif <dungeons>
'use strict';
const B = require('./bot.js');
const R = require('./rules.js');
const [mode = 'watch', n = 300] = process.argv.slice(2);
const N = Number(n), T = 5, S = 5000;

// One dungeon, real moves only (the bot's imagined futures are not logged).
function play(seed, extra, onReal) {
  const r = B.rng(seed);
  const s = B.newDungeon(r, extra ? { extra } : {});
  B.resolveChance(s, r);
  let g = 0;
  while (!s.dead && !s.over && g++ < 500) {
    const { a } = B.choose(s, r, T);
    if (onReal) onReal(s, a);
    B.act(s, a, r);
  }
  return s;
}

if (mode === 'watch') {
  const uses = [], hurtAtFight = {}, endHurts = [];
  let flailHeld = 0, neverUsed = 0, usedTimes = 0;
  for (let d = 0; d < N; d++) {
    let used = false;
    const s = play(S + d, 'spiked_flail', (st, a) => {
      if (a.do === 'use' && a.item === 'spiked_flail') {
        const m = st.wheel[st.facing];
        uses.push({ atk: 2 * st.hpLossEvents, hp: m.hp, fight: (st.cleared || 0) + 1, hpYou: st.hp });
        used = true;
      }
      if (st.facing >= 0 && a.do !== 'loot') {
        const f = (st.cleared || 0) + 1;
        (hurtAtFight[f] = hurtAtFight[f] || []).push(st.hpLossEvents);
      }
    });
    endHurts.push(s.hpLossEvents);
    if (used) usedTimes++; else neverUsed++;
  }
  const avg = (a) => a.reduce((x, y) => x + y, 0) / (a.length || 1);
  console.log(`Dungeons: ${N}. Flail used in ${usedTimes}, never used in ${neverUsed}.`);
  console.log(`When used: avg Attack ${avg(uses.map(u => u.atk)).toFixed(1)}, ` +
    `killed the enemy ${uses.filter(u => u.atk >= u.hp).length}/${uses.length}, avg fight # ${avg(uses.map(u => u.fight)).toFixed(1)}, avg your HP ${avg(uses.map(u => u.hpYou)).toFixed(1)}`);
  const dist = {}; uses.forEach(u => dist[u.atk] = (dist[u.atk] || 0) + 1);
  console.log('Attack when used:', dist);
  console.log('Times hurt so far, by fight number (avg):');
  for (const f of Object.keys(hurtAtFight).map(Number).sort((a, b) => a - b)) {
    const v = hurtAtFight[f]; console.log(`  fight ${String(f).padStart(2)}: ${avg(v).toFixed(2)} times  → Flail would hit for ${(2 * avg(v)).toFixed(1)}`);
  }
  console.log(`Times hurt by dungeon end: avg ${avg(endHurts).toFixed(2)}`);
}

if (mode === 'whatif') {
  const orig = R.ITEMS.spiked_flail.use;
  const using = (s) => s.hand.find(h => h.uid === s.fight.using);
  // Reuse the copy's own hit by faking a 'sai' style call: simplest is to call orig with a patched counter.
  const withCount = (f) => (s) => { const real = s.hpLossEvents; s.hpLossEvents = f(s); orig(s); s.hpLossEvents = real; };
  const versions = {
    'As printed (2 per time hurt)':        null,
    'Starts at 2 (2 + 2 per time hurt)':   withCount(s => s.hpLossEvents + 1),
    'Starts at 4 (4 + 2 per time hurt)':   withCount(s => s.hpLossEvents + 2),
    '3 per time hurt':                     withCount(s => s.hpLossEvents * 1.5),
    'Attack = total HP you are missing':   withCount(s => (R.HP_MAX - s.hp) / 2),
  };
  const run = () => { let w = 0; const per = []; for (let d = 0; d < N; d++) { const s = play(S + d, 'spiked_flail'); per.push(!s.dead); if (!s.dead) w++; } return { w, per }; };
  const base = (() => { let w = 0; const per = []; for (let d = 0; d < N; d++) { const s = play(S + d, null); per.push(!s.dead); if (!s.dead) w++; } return { w, per }; })();
  console.log(`No extra card: ${base.w}/${N}`);
  for (const [name, fn] of Object.entries(versions)) {
    R.ITEMS.spiked_flail.use = fn || orig;
    const r = run();
    let up = 0, down = 0; r.per.forEach((x, d) => { if (x && !base.per[d]) up++; if (!x && base.per[d]) down++; });
    console.log(`${name.padEnd(36)} ${r.w}/${N}  gain +${r.w - base.w}  (luck ±${Math.round(2 * Math.sqrt(up + down))})`);
  }
  R.ITEMS.spiked_flail.use = orig;
}
