// Cross-check the fast rules copy against the real game.
//   node check.js gen <n> <cases.json> [seed]   make n random scripted fights
//   node check.js compare <cases.json> <referee_out.json>
// The real game's spins are random, so the copy takes each spin result from the
// referee's record and checks everything else.

'use strict';
const fs = require('fs');
const R = require('./rules.js');

function rng(seed) { let x = seed >>> 0 || 1; return () => ((x = (x * 1664525 + 1013904223) >>> 0) / 4294967296); }
const pick = (r, a) => a[Math.floor(r() * a.length)];

const NEW_MON = ['eel', 'ogre', 'berserker', 'mimic', 'needleback', 'vampire'];
const NEW_ITEM = ['sai', 'bracers', 'fangs', 'poison_flask', 'crossbow', 'victory_flask', 'breastplate', 'spiked_flail'];
function gen(n, seed) {
  const r = rng(seed);
  const cases = [];
  for (let c = 0; c < n; c++) {
    const monsters = Array.from({ length: 6 }, () => pick(r, r() < 0.6 ? NEW_MON : R.SUPPORTED.monsters));
    const items = Array.from({ length: 2 + Math.floor(r() * 4) }, () => pick(r, r() < 0.7 ? NEW_ITEM : R.SUPPORTED.items));
    const actions = [];
    const len = 3 + Math.floor(r() * 7);
    for (let i = 0; i < len; i++) {
      const roll = r();
      if (roll < 0.55) {
        const it = pick(r, items);
        actions.push({ do: 'use', item: it });
        const def = R.ITEMS[it];
        if (def.choose) actions.push({ do: 'choose', opt: pick(r, def.choose) });
        if (def.target) actions.push({ do: 'mark', side: r() < 0.5 ? 1 : -1 });
      } else if (roll < 0.65) actions.push({ do: 'move', dir: r() < 0.5 ? 1 : -1 });
      else actions.push({ do: 'done' });
    }
    cases.push({ name: `case${c}`, hp: 1 + Math.floor(r() * 6), items, monsters, face: Math.floor(r() * 6), hot: r() < 0.5, actions });
  }
  return { cases };
}

// Build fast-copy state from the referee's setup record.
function initFrom(setup, c) {
  let uid = 0;
  return {
    hp: setup.hp, blk: setup.blk, moves: setup.moves_left, dead: false, over: false,
    wheel: setup.wheel.filter(w => w.kind === 'monster').map(w => ({ id: w.id, hp: w.hp, atk: w.atk, poison: w.poison || 0 })),
    berserkHot: !!c.hot,
    hand: setup.hand.map(h => ({ id: h.id, uid: ++uid })),
    facing: -1, lastFacedHp: 3, mobsDefeated: 0, hpLossEvents: 0, fight: { atkDrop: 0 },
  };
}

function view(s) {
  return {
    hp: s.hp, blk: s.blk, facing: s.dead ? -1 : s.facing, moves: s.moves,
    wheel: s.wheel.map((m, i) => `${m.id}:${m.hp}/${i === s.facing && s.fight ? R.enemyAtk(s) : R.monAtk(s, m)}${m.poison ? 'p' + m.poison : ''}`).join(' '),
    // On death the game also hands back a used Breastplate (you lost HP); it changes nothing for play.
    hand: [...s.hand, ...(s.dead && s.fight && s.fight.lostHp ? s.fight.breastplates || [] : [])].map(h => h.id).sort().join(','),
    choice: s.fight && s.fight.pending && !s.fight.pending.mark ? R.ITEMS[s.fight.pending.id].choose.join(',') : '',
    mark: !!(s.fight && s.fight.pending && s.fight.pending.mark), kills: s.mobsDefeated, hurts: s.hpLossEvents,
  };
}
function viewRef(st) {
  return {
    hp: st.hp, blk: st.blk, facing: st.facing, moves: st.moves_left,
    wheel: st.wheel.filter(w => w.kind === 'monster').map(w => `${w.id}:${w.hp}/${w.atk}${w.poison ? 'p' + w.poison : ''}`).join(' '),
    // A used Breastplate waits face-down until the fight ends; the copy holds it aside.
    hand: st.hand.filter(h => !h.spent || (h.keep_after && h.id !== 'breastplate')).map(h => h.id).sort().join(','),
    choice: st.choice.join(','), mark: !!st.mark, kills: st.mobs_defeated, hurts: st.hp_loss_events,
  };
}

function adoptGift(s, st) {
  const mine = s.hand.map(h => h.id);
  for (const h of st.hand.filter(x => !x.spent)) {
    const i = mine.indexOf(h.id);
    if (i >= 0) mine.splice(i, 1); else s.hand.push({ id: h.id, uid: 1000 + s.hand.length, gift: true });
  }
}

function compare(casesFile, refFile) {
  const cases = JSON.parse(fs.readFileSync(casesFile, 'utf8')).cases;
  const ref = JSON.parse(fs.readFileSync(refFile, 'utf8')).cases;
  const tally = {}; let steps = 0, bad = 0, casesBad = 0;
  ref.forEach((rc, ci) => {
    const c = cases[ci];
    const s = initFrom(rc.steps[0], c);
    const spun = rc.steps[1];
    if (spun.facing >= 0) R.startFight(s, spun.facing);
    if (s.gifts) { adoptGift(s, spun); s.gifts = 0; }
    let actIdx = 0, caseBroken = false;
    for (let k = 1; k < rc.steps.length && !caseBroken; k++) {
      const st = rc.steps[k];
      if (k > 1) {
        const a = c.actions[actIdx++];
        if (st.error) { /* real game refused it (item gone) — copy does nothing too */ }
        else if (a.do === 'use') {
          const h = s.hand.find(x => x.id === a.item);
          const legal = h && R.legalActions(s).some(x => x.do === 'use' && x.uid === h.uid);
          if (legal) R.apply(s, { do: 'use', uid: h.uid });
        } else if (a.do === 'choose') { if (s.fight.pending && !s.fight.pending.mark) R.apply(s, a); }
        else if (a.do === 'mark') {
          if (s.fight.pending && s.fight.pending.mark) {
            const n = s.wheel.length, seat = (s.facing + a.side + n) % n;
            if (R.markSeats(s, s.fight.pending.id).includes(seat)) R.apply(s, { do: 'mark', seat });
          }
        }
        else if (a.do === 'move') { if (s.moves > 0 && s.facing >= 0) R.apply(s, a); }
        else if (a.do === 'done') { if (s.facing >= 0) R.apply(s, a); }
        // Mimic's gift is a random item: take whichever one the real game gave.
        if (s.gifts) { adoptGift(s, st); s.gifts = 0; }
        // Real game auto-spins after a fight; take its landing seat.
        // A spin that lands on a monster its poison kills ends at once and spins again;
        // the record only keeps the last landing, so replay the poison kills first.
        const realCount = st.wheel.filter(w => w.kind === 'monster').length;
        let g = 0;
        while (s.facing < 0 && !s.dead && !s.over && s.wheel.length > realCount && g++ < 6) {
          const i = s.wheel.findIndex(m => m.poison > 0 && m.poison >= m.hp);
          if (i < 0) break;
          R.startFight(s, i);
        }
        if (s.facing < 0 && st.facing >= 0 && !s.dead && !s.over) R.startFight(s, st.facing);
      }
      const mine = view(s), real = viewRef(st);
      steps++;
      const diffs = Object.keys(real).filter(key => String(mine[key]) !== String(real[key]));
      if (diffs.length) {
        bad++; caseBroken = true; casesBad++;
        const a = k > 1 ? c.actions[actIdx - 1] : { do: 'spin' };
        const key = `${a.do}${a.item ? ' ' + a.item : ''}${a.opt ? ' ' + a.opt : ''} vs ${(st.wheel[st.facing] || {}).id || '-'}: ${diffs.join('+')}`;
        tally[key] = (tally[key] || 0) + 1;
        if (tally[key] <= 2) {
          console.log(`\n✗ ${rc.name} step ${k} after "${JSON.stringify(a)}"`);
          for (const d of diffs) console.log(`   ${d.padEnd(7)} copy=${mine[d]}  real=${real[d]}`);
        }
      }
    }
  });
  console.log(`\n${ref.length} fights, ${steps} steps checked, ${ref.length - casesBad} fights fully matched.`);
  const top = Object.entries(tally).sort((a, b) => b[1] - a[1]);
  if (top.length) { console.log('Disagreements by kind:'); top.forEach(([k, v]) => console.log(`  ${v}×  ${k}`)); }
}

const [mode, a1, a2, a3] = process.argv.slice(2);
if (mode === 'gen') fs.writeFileSync(a2, JSON.stringify(gen(Number(a1), Number(a3 || 7)), null, 1));
else if (mode === 'compare') compare(a1, a2);
else console.log('usage: check.js gen <n> <out> [seed] | compare <cases> <ref>');
