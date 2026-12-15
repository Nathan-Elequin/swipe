// Play-test bot: plays one dungeon on the fast rules copy.
//   node bot.js <dungeons> [tries-per-option] [seed]
//
// How it decides: at every choice it tries each option, plays the rest of the
// dungeon out many times with quick rough play, and keeps the option whose
// futures end best on average. No hand-written strategy beyond the rough play.
//
// Score of a finished dungeon: 0 if you died. Otherwise 1, plus what the hand is
// worth at the portal under the pip purse: the best items that fit in 8 pips
// (Common 2, Uncommon 4, Rare 6), plus a small value per pip saved (leftover pips
// and half-cost pips from items left behind).

'use strict';
const R = require('./rules.js');

// What an item in hand is worth at the end. Placeholder by rank, for Nathan to set.
const TAKE_HOME_VALUE = { 1: 0.10, 2: 0.20, 3: 0.35 };
const ALLOWANCE = 8;                       // new pips each transition room
const COST = { 1: 2, 2: 4, 3: 6 };          // pips to carry, by rank; leaving pays half
const PIP_VALUE = 0.02;                     // placeholder: worth of one saved pip, for Nathan to set
const MIX = [6, 3, 1];   // First area: 6 Minions, 3 Elites, 1 Boss (10 monsters)
const STARTER = [1, 1, 1, 2, 2, 3];
const AREA = 1;          // A new player's first dungeon only uses the first area's cards.

function rng(seed) { let x = seed >>> 0 || 1; return () => ((x = (x * 1664525 + 1013904223) >>> 0) / 4294967296); }
const pick = (r, a) => a[Math.floor(r() * a.length)];
const clone = (s) => JSON.parse(JSON.stringify(s));

// Card bags, like the game: each card goes in as many times as its count, and a
// rank's bag is only refilled once it runs out, so repeats are rare.
const inArea = (card) => card.pool === AREA && card.status !== 'retired' && card.status !== 'hold';
const bagOf = (list, card) => [1, 2, 3].map(t => list.filter(id => card[id].tier === t && inArea(card[id]))
  .flatMap(id => Array(Math.max(1, card[id].count || 1)).fill(id)));
const MON_BAG = bagOf(R.SUPPORTED.monsters, R.MON_CARD);
const ITEM_BAG = bagOf(R.SUPPORTED.items, R.ITEM_CARD);
const AREA_ITEMS = [...new Set(ITEM_BAG.flat())];
function draw(s, key, full, t, r, not) {
  const bags = s[key];
  if (!bags[t - 1].length) bags[t - 1] = full[t - 1].slice();
  let options = bags[t - 1].filter(id => id !== not);
  if (!options.length) options = full[t - 1].filter(id => id !== not);
  const id = pick(r, options);
  const i = bags[t - 1].indexOf(id); if (i >= 0) bags[t - 1].splice(i, 1);
  return id;
}

function newDungeon(r, opts = {}) {
  const deal = [];
  const bags = { mon: MON_BAG.map(b => b.slice()), item: ITEM_BAG.map(b => b.slice()) };
  MIX.forEach((n, i) => { for (let k = 0; k < n; k++) deal.push(draw(bags, 'mon', MON_BAG, i + 1, r)); });
  for (let i = deal.length - 1; i > 0; i--) { const j = Math.floor(r() * (i + 1)); [deal[i], deal[j]] = [deal[j], deal[i]]; }
  let uid = 0;
  const s = {
    hp: R.HP_MAX, blk: 0, moves: 3, dead: false, over: false,
    wheel: deal.slice(0, 6).map(R.makeMonster), reserve: deal.slice(6),
    hand: STARTER.map(t => ({ id: draw(bags, 'item', ITEM_BAG, t, r), uid: ++uid })), uid,
    facing: -1, lastFacedHp: 3, mobsDefeated: 0, hpLossEvents: 0, fight: { atkDrop: 0 }, loots: [], gifts: 0, offer: null,
    bags,
  };
  // Item comparison: one extra card added after the normal deal, so the dungeon is unchanged.
  if (opts.extra) { s.extraUid = ++s.uid; s.hand.push({ id: opts.extra, uid: s.extraUid }); }
  return s;
}

// Chance steps the player doesn't choose: spins and which 2 items are offered.
// Chance steps: item offers, Mimic's gift, Berserker coins and the auto-spin.
function resolveChance(s, r) {
  let guard = 0;
  while (!s.dead && !s.over && !s.offer && guard++ < 50) {
    if (s.gifts > 0) {                 // Mimic: a random item, if there is room
      s.gifts--;
      if (s.hand.length < R.HAND_LIMIT) s.hand.push({ id: pick(r, AREA_ITEMS), uid: ++s.uid });
      continue;
    }
    if (s.loots.length) {
      const t = s.loots[0];
      const a = draw(s.bags, 'item', ITEM_BAG, t, r);
      const b = draw(s.bags, 'item', ITEM_BAG, t, r, a);
      s.offer = [a, b];
      return;                          // the player now picks one
    }
    if (s.facing < 0) { R.startFight(s, Math.floor(r() * s.wheel.length), () => r() < 0.5); continue; }
    return;
  }
}

function actions(s) {
  if (s.offer) {
    const out = s.offer.map((id, i) => ({ do: 'loot', i, item: id }));
    if (s.hand.length >= R.HAND_LIMIT) out.push({ do: 'loot', i: -1 });   // full hand: may refuse
    return out;
  }
  return R.legalActions(s);
}

function act(s, a, r) {
  if (a.do === 'loot') {
    if (a.i >= 0) {
      if (s.hand.length >= R.HAND_LIMIT) {     // full: drop the least valuable item to make room
        let worst = 0; s.hand.forEach((h, i) => { if (R.ITEM_CARD[h.id].tier < R.ITEM_CARD[s.hand[worst].id].tier) worst = i; });
        s.hand.splice(worst, 1);
      }
      s.hand.push({ id: s.offer[a.i], uid: ++s.uid });
    }
    s.offer = null; s.loots.shift();
  } else R.apply(s, a);
  resolveChance(s, r);
}

function score(s) {
  // Dying scores 0 to 0.5 by how far you got, so even lost runs show which choice went further.
  if (s.dead) return 0.5 * (s.cleared || 0) / 10;
  return 1 + purseValue(s.hand);
}

// Greedy pack: highest rank first while it fits; the rest pay half cost in pips.
function purseValue(hand) {
  const tiers = hand.map(h => R.ITEM_CARD[h.id].tier).sort((a, b) => b - a);
  let left = ALLOWANCE, v = 0, saved = 0;
  for (const t of tiers) {
    const c = COST[t] || 2;
    if (c <= left) { left -= c; v += TAKE_HOME_VALUE[t] || 0; } else saved += c / 2;
  }
  return v + (left + saved) * PIP_VALUE;
}

// Quick rough play for the look-ahead: mostly random, but presses Done
// sooner when Block already covers the hit.
function suicidal(s, a, r) {
  if (a.do !== 'use' && a.do !== 'choose') return false;
  const c = clone(s); R.apply(c, a); return c.dead;
}
// Look one step ahead: what this does, then pressing Done.
function quickValue(s, a) {
  const c = clone(s);
  R.apply(c, a);
  if (!c.dead && c.facing >= 0 && !c.fight.pending && a.do !== 'done') R.apply(c, { do: 'done' });
  if (c.dead) return -100;
  return c.hp * 2 + c.hand.length * 0.6 + (c.facing < 0 ? 0 : -3);
}
function roughMoveOld(s, r) {
  const as = actions(s).filter(a => !suicidal(s, a, r));
  if (!as.length) return { do: 'done' };
  if (!s.offer && s.facing >= 0) {
    const safe = R.MONSTERS[s.wheel[s.facing].id].pierce ? false : s.blk >= R.enemyAtk(s);
    if (safe && r() < 0.8) return { do: 'done' };
  }
  return pick(r, as);
}
function roughMove(s, r) {
  const as = actions(s);
  if (s.offer) return pick(r, as);
  if (r() < 0.15) { const ok = as.filter(a => a.do !== 'move' && !suicidal(s, a, r)); return ok.length ? pick(r, ok) : { do: 'done' }; }
  let best = as[0], bv = -Infinity;
  for (const a of as) { if (a.do === 'move') continue; const v = quickValue(s, a) + r() * 0.01; if (v > bv) { bv = v; best = a; } }
  return best;
}
function playout(s, r) {
  let guard = 0;
  while (!s.dead && !s.over && guard++ < 400) act(s, roughMove(s, r), r);
  return score(s);
}

function choose(s, r, tries) {
  const as = actions(s);
  if (as.length === 1) return { a: as[0], vals: null };
  const vals = as.map(a => {
    let total = 0;
    for (let k = 0; k < tries; k++) { const c = clone(s); act(c, a, r); total += playout(c, r); }
    return total / tries;
  });
  // Ties (within noise) go to Done, then to options that spend nothing.
  const rank = (a) => (a.do === 'done' ? 2 : a.do === 'loot' ? 1 : 0);
  let best = 0;
  vals.forEach((v, i) => {
    if (v > vals[best] + 1e-9) best = i;
    else if (Math.abs(v - vals[best]) < 1e-9 && rank(as[i]) > rank(as[best])) best = i;
  });
  return { a: as[best], vals, as };
}

// ---- Plain-language replay ------------------------------------------------------
const nm = (id) => (R.MON_CARD[id] || R.ITEM_CARD[id] || { name: id }).name;
function describe(s, a) {
  if (a.do === 'loot') return a.i < 0 ? 'Refused both items' : `Picked ${nm(s.offer[a.i])} over ${nm(s.offer[1 - a.i])}`;
  if (a.do === 'use') return `Used ${nm(a.item)}`;
  if (a.do === 'mark') return `  …aimed at ${nm(s.wheel[a.seat].id)}`;
  if (a.do === 'choose') return `  …chose "${a.opt}"`;
  if (a.do === 'move') return `Moved ${a.dir > 0 ? 'left' : 'right'} to ${nm(s.wheel[((s.facing + a.dir) % s.wheel.length + s.wheel.length) % s.wheel.length].id)}`;
  if (a.do === 'done') return `Done: took the swing (${R.enemyAtk(s)} Attack vs ${s.blk} Block)`;
  return JSON.stringify(a);
}

function playDungeon(seed, tries, log, opts = {}) {
  const r = rng(seed);
  const s = newDungeon(r, opts);
  if (log) log(`Start: hand ${s.hand.map(h => nm(h.id)).join(', ')}`);
  resolveChance(s, r);
  let lastFacing = -2, guard = 0;
  while (!s.dead && !s.over && guard++ < 500) {
    const fightKey = `${s.cleared || 0}:${s.facing}`;
    if (log && s.facing >= 0 && fightKey !== lastFacing && !s.offer) {
      const m = s.wheel[s.facing];
      log(`Spun ${nm(m.id)} (${m.hp} HP, ${R.enemyAtk(s)} Attack). HP ${s.hp}.`);
    }
    lastFacing = s.offer ? lastFacing : fightKey;
    const { a } = choose(s, r, tries);
    if (log) log('  ' + describe(s, a));
    act(s, a, r);
    if (s.facing < 0) lastFacing = -2;
  }
  const res = { survived: !s.dead, hp: s.hp, score: score(s), home: s.hand.map(h => h.id),
    extraKept: s.extraUid ? s.hand.some(h => h.uid === s.extraUid) : null };
  if (log) log(s.dead ? 'DIED.' : `Cleared with ${s.hp} HP. Takes home: ${s.hand.map(h => nm(h.id)).slice(0, 10).join(', ')}`);
  return res;
}

module.exports = { playDungeon, newDungeon, resolveChance, rng, actions, act, score, choose, TAKE_HOME_VALUE };

if (require.main === module) {
  const [n = 1, tries = 60, seed = 1] = process.argv.slice(2).map(Number);
  const t0 = Date.now(); let wins = 0;
  for (let d = 0; d < n; d++) {
    const res = playDungeon(seed + d, tries, n === 1 ? console.log : null);
    if (res.survived) wins++;
  }
  console.log(`\n${n} dungeon(s), survived ${wins}, ${((Date.now() - t0) / 1000).toFixed(1)}s`);
}
