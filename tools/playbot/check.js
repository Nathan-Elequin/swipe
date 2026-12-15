// Cross-check the fast rules copy against the real game.
//   node check.js gen <n> <cases.json> [seed] [focus ids, comma separated]
//   node check.js compare <cases.json> <referee_out.json>
// (verify.js runs gen, the referee and compare in one go.)
//
// The real game's spins are random, so each case fixes where every Spin lands
// ("faces"); the referee writes down the seats it used and the copy follows them.
// Drawn items are random too: the copy takes whichever item the real game gave.

'use strict';
const fs = require('fs');
const R = require('./rules.js');

function rng(seed) { let x = seed >>> 0 || 1; return () => ((x = (x * 1664525 + 1013904223) >>> 0) / 4294967296); }
const pick = (r, a) => a[Math.floor(r() * a.length)];

// Cards that never start in a hand or on the wheel in a generated fight.
// (Tokens other cards create; they are still checked once something makes them.)
const NOT_DEALT = new Set(['marble', 'spider_egg', 'toll', 'rust', 'fairy_in_a_bottle']);
// Items that remember their own number: one copy per hand, so "the first one in
// hand" means the same card in the game and in the copy.
const ONE_COPY = new Set(['iron_chain', 'lantern']);

// Items a monster hands you by rule (the copy makes these itself). They are kept out of the
// draw pool, so any other new item in the real hand must be a random draw.
const SELF_MADE = new Set(['shield', 'blood_pact']);

function gen(n, seed, focusIds) {
  const r = rng(seed);
  const allMon = R.SUPPORTED.monsters, allItem = R.SUPPORTED.items.filter(i => !NOT_DEALT.has(i));
  const focus = (focusIds || '').split(',').map(x => x.trim()).filter(Boolean);
  const unknown = focus.filter(id => !R.MONSTERS[id] && !R.ITEMS[id]);
  if (unknown.length) throw new Error('focus cards the copy does not know: ' + unknown.join(', '));
  const fMon = focus.filter(id => R.MONSTERS[id]), fItem = focus.filter(id => R.ITEMS[id] && !NOT_DEALT.has(id));
  const cases = [];
  for (let c = 0; c < n; c++) {
    const monsters = Array.from({ length: 3 + Math.floor(r() * 4) }, () => (fMon.length && r() < 0.55 ? pick(r, fMon) : pick(r, allMon)));
    const items = [];
    const want = 3 + Math.floor(r() * 4);
    for (let k = 0; k < want * 3 && items.length < want; k++) {
      const id = fItem.length && r() < 0.6 ? pick(r, fItem) : pick(r, allItem);
      if (R.ITEMS[id].passive && items.includes(id)) continue;
      if (ONE_COPY.has(id) && items.includes(id)) continue;
      items.push(id);
    }
    const actions = [];
    const len = 6 + Math.floor(r() * 9);
    for (let i = 0; i < len; i++) {
      const roll = r();
      if (roll < 0.62) {
        const usable = items.filter(id => !R.ITEMS[id].passive);
        const it = pick(r, usable.length ? usable : items);
        const act = { do: 'use', item: it };
        const def = R.ITEMS[it];
        if (def.coin) act.coin = r() < 0.5 ? 1 : 0;
        actions.push(act);
        if (def.choose) actions.push({ do: 'choose', opt: pick(r, def.choose) });
        // pick = "the k-th monster the game lets you choose" (so the click is almost never wasted).
        if (def.target) actions.push(def.any || r() < 0.5 ? { do: 'mark', pick: Math.floor(r() * 6) } : { do: 'mark', side: r() < 0.5 ? 1 : -1 });
      } else if (roll < 0.66) actions.push({ do: 'move', dir: r() < 0.5 ? 1 : -1 });
      else actions.push({ do: 'done' });
    }
    // Draws come from a small pool of known items, so the copy can follow them.
    const drawable = allItem.filter(i => !SELF_MADE.has(i));
    const pool = Array.from({ length: 12 }, () => pick(r, drawable));
    cases.push({
      name: `case${c}`, hp: r() < 0.4 ? 6 : 1 + Math.floor(r() * 6), items, monsters,
      // Some monsters start hurt, so "HP equal to…" and "fewer HP than…" cards get their chance.
      hurt: monsters.map(() => (r() < 0.4 ? 1 + Math.floor(r() * 4) : 0)),
      faces: Array.from({ length: 12 }, () => Math.floor(r() * 6)), hot: r() < 0.5, pool, actions,
    });
  }
  return { cases };
}

// Build fast-copy state from the referee's setup record.
function initFrom(setup, c) {
  let uid = 0;
  return {
    hp: setup.hp, blk: setup.blk, moves: setup.moves_left, dead: false, over: false,
    wheel: setup.wheel.filter(w => w.kind === 'monster').map(w => ({ ...R.makeMonster(w.id), hp: w.hp, poison: w.poison || 0 })),
    berserkHot: !!c.hot,
    hand: setup.hand.map(h => ({ id: h.id, uid: ++uid })), uid,
    facing: -1, lastFacedHp: 3, mobsDefeated: 0, hpLossEvents: 0, fight: {},
    beads: 1, lastBlk: 0, lastHpLost: 0, lastMobAtk: 0, bucklerSeen: false, lastAttackerAtk: 0, stoneSaved: 0, poison: 0,
  };
}

// One hand card as text: id, plus the number printed on it when the copy claims to know it.
function cardText(id, n, tag) {
  return id + (n === undefined || n === null ? '' : '#' + n) + (tag ? '~' + tag : '');
}

function view(s) {
  const fighting = !s.dead && !s.over && s.facing >= 0;
  // A Kept item waits face-down until the fight ends. A used Breastplate may still be thrown away then.
  // On death the game hands the Kept ones back (Breastplate only if you lost HP).
  const shown = s.hand.filter(h => !(h.wait && h.id === 'breastplate' && !(s.dead && s.fight && s.fight.lostHp)));
  return {
    hp: s.hp, blk: s.blk, facing: s.dead || s.over ? -1 : s.facing, moves: s.moves, pois: s.poison || 0,
    wheel: s.wheel.map((m, i) => `${m.id}:${m.hp}/${R.shownAtk(s, i)}${m.poison ? 'p' + m.poison : ''}${m.quiet ? 'q' : ''}${m.fled ? 'f' : ''}`).join(' '),
    hand: shown.map(h => {
      const def = R.ITEMS[h.id] || {};
      const live = fighting && !h.wait;
      return cardText(h.id, live && def.num ? def.num(s, h) : undefined, live && def.tag ? def.tag(s, h) : '');
    }).sort().join(','),
    choice: s.fight && s.fight.pending && !s.fight.pending.mark ? R.ITEMS[s.fight.pending.id].choose.join(',') : '',
    mark: !!(s.fight && s.fight.pending && s.fight.pending.mark), kills: s.mobsDefeated, hurts: s.hpLossEvents,
    // Items the game would refuse right now (only when no prompt is open).
    cant: fighting && !s.fight.pending ? (() => {
      const ok = new Set(R.legalActions(s).filter(x => x.do === 'use').map(x => x.uid));
      return s.hand.filter(h => !h.wait && !ok.has(h.uid)).map(h => h.id).sort().join(',');
    })() : '',
  };
}
function viewRef(st) {
  const fighting = st.phase === 'fighting' && st.facing >= 0 && st.hp > 0;
  return {
    hp: st.hp, blk: st.blk, facing: st.hp <= 0 ? -1 : st.facing, moves: st.moves_left, pois: st.poison || 0,
    wheel: st.wheel.filter(w => w.kind === 'monster').map(w => `${w.id}:${w.hp}/${w.atk}${w.poison ? 'p' + w.poison : ''}${w.quiet ? 'q' : ''}${w.fled_once ? 'f' : ''}`).join(' '),
    hand: st.hand.filter(h => !h.spent || (h.keep_after && h.id !== 'breastplate')).map(h => {
      const def = R.ITEMS[h.id] || {};
      const live = fighting && !h.spent;
      return cardText(h.id, live && def.num ? h.n : undefined, live && def.tag ? h.tag : '');
    }).sort().join(','),
    choice: st.choice.join(','), mark: !!st.mark, kills: st.mobs_defeated, hurts: st.hp_loss_events,
    cant: fighting && !st.choice.length && !st.mark ? st.hand.filter(h => !h.spent && !h.can).map(h => h.id).sort().join(',') : '',
  };
}

// Random draws (Mimic, Crowbar, Ale Flagon…): the items the real game drew during this step,
// worked out from its hand afterwards. The copy takes them in at the moment of each draw.
function drawsFor(s, st) {
  const mine = s.hand.map(h => h.id), out = [];
  for (const h of st.hand) {
    const i = mine.indexOf(h.id);
    if (i >= 0) mine.splice(i, 1); else if (!h.spent && !SELF_MADE.has(h.id)) out.push(h.id);
  }
  return out;
}
// Fallback: draws the copy counted but could not place.
function adoptGift(s, st) {
  for (const id of drawsFor(s, st)) if (s.gifts-- > 0) R.addItem(s, id);
  s.gifts = 0;
}

function compare(casesFile, refFile) {
  const cases = JSON.parse(fs.readFileSync(casesFile, 'utf8')).cases;
  const ref = JSON.parse(fs.readFileSync(refFile, 'utf8')).cases;
  const tally = {}; let steps = 0, bad = 0, casesBad = 0, skipped = 0;
  const seen = {};
  ref.forEach((rc, ci) => {
    const c = cases[ci];
    const s = initFrom(rc.steps[0], c);
    let actIdx = 0, caseBroken = false;
    for (let k = 1; k < rc.steps.length && !caseBroken; k++) {
      const st = rc.steps[k];
      let a = { do: 'spin' };
      s.draws = st.error ? [] : drawsFor(s, st);
      if (k > 1) {
        a = c.actions[actIdx++];
        if (st.error) {
          // The real game had no such item / prompt. The copy must agree that there is nothing to do.
          if (a.do === 'use' && s.facing >= 0 && s.hand.some(x => x.id === a.item && !x.wait)) s.wrongLegal = a.item;
        } else if (a.do === 'use') {
          const h = s.hand.find(x => x.id === a.item && !x.wait);
          const busy = s.fight && s.fight.pending;
          const legal = h && !busy && R.legalActions(s).some(x => x.do === 'use' && x.uid === h.uid);
          if (legal) { if (a.coin !== undefined) h.coin = a.coin; R.apply(s, { do: 'use', uid: h.uid }); }
          else if (h && busy && s.fight.pending.uid === h.uid) s.fight.pending = null;   // Clicking the same item again cancels its prompt.
        } else if (a.do === 'choose') { if (s.fight.pending && !s.fight.pending.mark) R.apply(s, a); }
        else if (a.do === 'mark') {
          if (s.fight.pending && s.fight.pending.mark) {
            const n = s.wheel.length;
            const seats = R.markSeats(s, s.fight.pending.id, s.fight.pending.uid);
            const seat = a.pick !== undefined ? (seats.length ? seats[a.pick % seats.length] : -1)
              : a.seat !== undefined ? a.seat % n : (s.facing + a.side + n) % n;
            if (a.pick !== undefined && st.picked !== undefined && st.picked !== seat) s.wrongPick = `${seat} (real ${st.picked})`;
            if (seats.includes(seat)) R.apply(s, { do: 'mark', seat });
          }
        }
        else if (a.do === 'move') { if (s.moves > 0 && s.facing >= 0 && !s.fight.pending) R.apply(s, a); }
        else if (a.do === 'done') { if (s.facing >= 0 && !s.fight.pending) R.apply(s, a); }
      }
      // Each Spin the real game made during this step, in order. Draws are taken
      // from the real record after every Spin and at the end.
      const lands = (st.lands || []).slice();
      let guard = 0;
      while (s.facing < 0 && !s.dead && !s.over && lands.length && guard++ < 20) {
        const seat = lands.shift();
        if (!s.wheel[seat] || s.wheel[seat].hp <= 0) { s.badLand = seat; break; }
        R.startFight(s, seat);
      }
      if (s.gifts) adoptGift(s, st);
      s.draws = [];
      // The record is only usable if the last Spin really landed where the referee asked.
      const lastLand = (st.lands || []).slice(-1)[0];
      if (st.phase === 'fighting' && lastLand !== undefined && lastLand !== st.facing && (st.lands || []).length) {
        skipped++; break;
      }
      // The real game goes back to its title screen once the last monster is gone.
      if (st.phase === 'title') {
        steps++;
        if (!s.over) { bad++; casesBad++; const key = 'real dungeon is cleared, copy says it is not'; tally[key] = (tally[key] || 0) + 1; console.log(`\n✗ ${rc.name} step ${k}: ${key}`); }
        break;
      }
      const mine = view(s), real = viewRef(st);
      steps++;
      const diffs = Object.keys(real).filter(key => String(mine[key]) !== String(real[key]));
      if (s.wrongLegal) { diffs.push('legal'); mine.legal = `${s.wrongLegal} usable`; real.legal = 'not in hand'; s.wrongLegal = null; }
      if (s.wrongPick) { diffs.push('target'); mine.target = s.wrongPick; real.target = st.picked; s.wrongPick = null; }
      if (lands.length && !diffs.length) { diffs.push('spins'); mine.spins = 'fewer'; real.spins = (st.lands || []).join(','); }
      const here = (st.wheel[st.facing] || {}).id || '-';
      if (!diffs.length) {
        if (a.item) seen[a.item] = (seen[a.item] || 0) + 1;
        for (const w of st.wheel) if (w.kind === 'monster') seen[w.id] = (seen[w.id] || 0) + 1;
      }
      if (diffs.length) {
        bad++; caseBroken = true; casesBad++;
        const key = `${a.do}${a.item ? ' ' + a.item : ''}${a.opt ? ' ' + a.opt : ''} vs ${here}: ${diffs.join('+')}`;
        tally[key] = (tally[key] || 0) + 1;
        if (tally[key] <= 2) {
          console.log(`\n✗ ${rc.name} step ${k} after "${JSON.stringify(a)}"`);
          for (const d of diffs) console.log(`   ${d.padEnd(7)} copy=${mine[d]}  real=${real[d]}`);
          for (const d of Object.keys(real)) if (!diffs.includes(d) && ['wheel', 'hand', 'hp', 'blk'].includes(d)) console.log(`   (${d} ${real[d]})`);
        }
      }
    }
  });
  console.log(`\n${ref.length} fights, ${steps} steps checked, ${ref.length - casesBad} fights fully matched.` + (skipped ? ` ${skipped} cut short (a Spin did not land where asked).` : ''));
  const top = Object.entries(tally).sort((a, b) => b[1] - a[1]);
  if (top.length) { console.log('Disagreements by kind:'); top.forEach(([k, v]) => console.log(`  ${v}×  ${k}`)); }
  if (process.env.SEEN) {
    console.log('Matched steps each card took part in:');
    console.log('  ' + Object.entries(seen).sort((a, b) => a[1] - b[1]).map(([k, v]) => `${k} ${v}`).join(', '));
  }
  return { fights: ref.length, steps, bad: casesBad, seen };
}

if (require.main === module) {
  const [mode, a1, a2, a3, a4] = process.argv.slice(2);
  if (mode === 'gen') fs.writeFileSync(a2, JSON.stringify(gen(Number(a1), Number(a3 || 7), a4), null, 1));
  else if (mode === 'compare') compare(a1, a2);
  else console.log('usage: check.js gen <n> <out> [seed] [focus] | compare <cases> <ref>');
}
module.exports = { gen, compare };
