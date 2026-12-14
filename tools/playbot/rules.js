// Fast copy of Spinheritance's rules, for the play-test bot.
// Only cards in SUPPORTED are modelled. Anything else must not be dealt to the bot.
// Every rule here is checked against the real game by the referee (referee.gd).
//
// State is plain JSON so it can be copied cheaply: JSON round-trip or structuredClone.
// Random events (Berserker's coin) are passed in by the caller, so the same state
// plus the same coin always gives the same result.

'use strict';

const HP_MAX = 6;
const HAND_LIMIT = 10;

// ---- Items -------------------------------------------------------------------
// Effect when used during a fight. Text in comments = the card's Ability.
// `target`: the item asks you to pick a neighbouring monster (two-step, like the game).
const ITEMS = {
  // Starter set
  shield:         { rank: 1, use: (s) => { gainBlk(s, 4); spend(s); } },              // Gain 4 Block.
  stone_wall:     { rank: 3, use: (s) => { gainBlk(s, 9); s.fight.carryBlk = true; spend(s); } }, // Block 9. Leftover carries to next fight only.
  throwing_knife: { rank: 1, choose: ['throw', 'nick'],                                // Atk 3, or Atk 1 and Keep.
                    pick: (s, opt) => { if (opt === 'throw') { spend(s); hit(s, 3); } else { hit(s, 1); } } },
  net:            { rank: 1, choose: ['drop1', 'drop2', 'drop3'],                      // Facing Attack -1/-2/-3 for this fight.
                    pick: (s, opt) => { s.fight.atkDrop += Number(opt.slice(-1)); spend(s); } },
  sledgehammer:   { rank: 3, can: (s) => enemyAtk(s) >= 6,                             // Defeat an enemy with 6+ Attack.
                    use: (s) => { spend(s); defeat(s); } },
  da_boot:        { rank: 1, can: (s) => enemy(s).hp < s.hp,                           // Defeat an enemy with fewer HP than you.
                    use: (s) => { spend(s); defeat(s); } },
  arrow_head:     { rank: 2, use: (s) => { spend(s); hit(s, 6); loseHp(s, 2); } },      // 6 Atk and Lose 2 HP.
  medallion:      { rank: 1, can: (s) => 7 - s.hp > 0,                                  // Card: +1 Block per missing HP.
                    use: (s) => { spend(s); gainBlk(s, 7 - s.hp); } },                    // GAME: 7 - HP (1 more than the card). Flagged for Nathan.
  helmet:         { rank: 1, use: (s) => { spend(s); gainBlk(s, Math.min(s.hp, enemy(s).hp)); } }, // Block = lower HP of you/enemy.

  // First area (Verdant)
  sai:            { rank: 1, use: (s) => { const h = using(s); const n = h.alt || 2; spend(s); hit(s, n); } }, // Atk 2 or 4; flips after every item used.
  bracers:        { rank: 1, can: (s) => s.wheel.length >= 2,                          // Block = Attack of the seat one back ("right").
                    use: (s) => { const j = (s.facing - 1 + s.wheel.length) % s.wheel.length; spend(s); gainBlk(s, monAtk(s, s.wheel[j])); } },
  fangs:          { rank: 2, use: (s) => {                                              // Take its hit, then Defeat it and Heal its (earlier) HP.
                      const stored = enemy(s).hp; spend(s);
                      enemyAttacks(s); if (s.dead) return;
                      heal(s, stored); defeat(s); } },
  poison_flask:   { rank: 2, target: (s, i) => s.wheel[i].hp > 0,                     // Mark a Neighbor with 4 Poison.
                    onTarget: (s, i) => { s.wheel[i].poison = (s.wheel[i].poison || 0) + 4; spend(s); } },
  crossbow:       { rank: 2, target: (s, i) => s.wheel[i].hp > 0 && !MONSTERS[s.wheel[i].id].noAtkDamage, // 4 Atk to a Neighbor.
                    onTarget: (s, i) => { spend(s); hitAt(s, i, 4); } },
  victory_flask:  { rank: 2, use: (s) => { spend(s); heal(s, 1 + s.mobsDefeated); } }, // Heal 1 + monsters Defeated this dungeon.
  breastplate:    { rank: 3, use: (s) => {                                              // Block 2; Keep if you lose HP this fight.
                      const h = using(s); spend(s); s.fight.breastplates.push(h); gainBlk(s, 2); } },
  spiked_flail:   { rank: 3, use: (s) => { spend(s); hit(s, 2 * s.hpLossEvents); } },  // Atk 2 x times you lost HP this dungeon.
};

// ---- Monsters -------------------------------------------------------------------
// Base stats come from the catalog. Hooks describe the ability.
const MONSTERS = {
  // Starter set
  golem: {}, wizard: {},
  goblin: { noAtkDamage: true },                       // I cannot take Attack damage.
  dragon: { pierce: true },                            // My Attack ignores Block.
  hornet_swarm: { hits: 2 },                           // I Attack twice.
  skeleton: { hpFromLastFaced: true },                 // I copy the HP of the last enemy you faced.
  dire_wolf: { atkFn: (s) => s.hp },                   // Attack = your HP.
  bandit: { atkFn: (s) => s.hand.length },             // +1 Atk per item held RIGHT NOW.
  slime_boss: { atkFn: (s, m) => m.hp },               // Attack = my HP.
  // First area (Verdant)
  eel: { conductive: true },                           // When facing me, I take Attack damage equal to Block you gain.
  ogre: { sharesPain: true },                          // When you lose HP, I lose equal HP.
  berserker: { berserk: true },                        // On Spin, 50%: +4 Attack, otherwise -3 (never below 0).
  mimic: { gift: true },                               // Defeated before I Attack: you gain an item.
  needleback: { thorns: 2 },                           // When I take Attack damage, I Attack you for 2.
  vampire: { bloodlust: true },                        // Each time you lose HP: +1 HP and +1 Attack.
};

const SUPPORTED = { items: Object.keys(ITEMS), monsters: Object.keys(MONSTERS) };

// ---- Card data from the game's catalog ------------------------------------------
const CATALOG = require('../../data/catalog.json');
const MON_CARD = Object.fromEntries(CATALOG.monsters.map(m => [m.id, m]));
const ITEM_CARD = Object.fromEntries(CATALOG.items.map(i => [i.id, i]));
function makeMonster(id) {
  const c = MON_CARD[id];
  return { id, hp: c.hp_base, atk: c.atk_base == null ? 0 : c.atk_base, rank: c.tier, poison: 0 };
}

// ---- Helpers ----------------------------------------------------------------
function enemy(s) { return s.wheel[s.facing]; }
function monAtk(s, m) { const def = MONSTERS[m.id]; return Math.max(0, def.atkFn ? def.atkFn(s, m) : m.atk); }
function enemyAtk(s) { return Math.max(0, monAtk(s, enemy(s)) - s.fight.atkDrop); }
function using(s) { return s.hand.find(h => h.uid === s.fight.using); }
function spend(s) { const i = s.hand.findIndex(h => h.uid === s.fight.using); if (i >= 0) s.hand.splice(i, 1); }
function heal(s, n) { s.hp = Math.min(HP_MAX, s.hp + Math.max(0, n)); }

function gainBlk(s, n) {
  if (n <= 0) return;
  s.blk += n;
  const m = enemy(s);
  if (m && m.hp > 0 && MONSTERS[m.id].conductive) hitAt(s, s.facing, n);   // Eel
}

// Attack damage to the monster in seat i (your items, Eel's shock).
function hitAt(s, i, n) {
  const m = s.wheel[i];
  if (!m || n <= 0 || MONSTERS[m.id].noAtkDamage) return;
  const before = m.hp;
  m.hp = Math.max(0, m.hp - n);
  if (MONSTERS[m.id].thorns && before > 0) takeAtk(s, MONSTERS[m.id].thorns);   // Needleback
  if (s.dead) return;
  if (m.hp <= 0) { if (i === s.facing) defeat(s); else vacate(s, i, true); }
}
function hit(s, n) { hitAt(s, s.facing, n); }

// An Attack aimed at you that Block can stop.
function takeAtk(s, atk) {
  const dmg = Math.max(0, atk - s.blk);
  s.blk = Math.max(0, s.blk - atk);
  loseHp(s, dmg);
}

function loseHp(s, n) {
  if (n <= 0 || s.hp <= 0) return;
  const lost = Math.min(n, s.hp);
  s.hp -= lost;
  s.hpLossEvents++; s.fight.lostHp = true;
  for (const m of s.wheel) {
    if (MONSTERS[m.id].sharesPain && m.hp > 0) { m.hp = Math.max(0, m.hp - lost); }  // Ogre
  }
  for (const m of s.wheel) {
    if (MONSTERS[m.id].bloodlust && m.hp > 0) { m.hp++; m.atk++; }      // Vampire
  }
  if (s.hp <= 0) s.dead = true;
}

function defeat(s) {
  const m = enemy(s);
  m.hp = 0;
  s.fight.defeated = true;
}

// ---- Fight flow ---------------------------------------------------------------
// Skeleton shows the HP of the last monster you spun, until you face it.
function syncCopiers(s) {
  s.wheel.forEach((m, i) => { if (MONSTERS[m.id].hpFromLastFaced && i !== s.facing) m.hp = s.lastFacedHp; });
}

// coin: true/false or a function returning one, for each Berserker on the wheel.
function startFight(s, seat, coin) {
  s.facing = seat;
  const m = s.wheel[seat];
  s.fight = { atkDrop: 0, lostHp: false, defeated: false, carryBlk: false, attacked: false,
              using: null, pending: null, breastplates: [] };
  // Poison on the monster you land on hits it all at once, then clears.
  if (m.poison > 0) { m.hp = Math.max(0, m.hp - m.poison); m.poison = 0; }
  // A poison kill on landing ends the spin before anything else happens.
  if (m.hp <= 0) { s.lastFacedHp = 0; s.fight.defeated = true; endFight(s); return; }
  // Berserkers roll on every Spin, except the one you land on: the game freezes
  // the Attack of the monster you are fighting.
  for (const b of s.wheel) {
    if (!MONSTERS[b.id].berserk || b.hp <= 0 || b === m) continue;
    const hot = typeof coin === 'function' ? coin() : (coin === undefined ? s.berserkHot : coin);
    b.atk = Math.max(0, b.atk + (hot ? 4 : -3));
  }
  s.lastFacedHp = m.hp;
  syncCopiers(s);
  if (m.hp <= 0) { s.fight.defeated = true; endFight(s); }
}

function legalActions(s) {
  if (s.dead || s.over || s.facing < 0) return [];
  const p = s.fight.pending;
  if (p && p.mark) return markSeats(s, p.id).map(i => ({ do: 'mark', seat: i }));
  if (p) return ITEMS[p.id].choose.map(o => ({ do: 'choose', opt: o }));
  const out = [];
  for (const h of s.hand) {
    const def = ITEMS[h.id];
    if (!def) continue;
    if (def.can && !def.can(s)) continue;
    if (def.target && !markSeats(s, h.id).length) continue;
    out.push({ do: 'use', uid: h.uid, item: h.id });
  }
  if (s.moves > 0 && s.wheel.length > 1) { out.push({ do: 'move', dir: 1 }); out.push({ do: 'move', dir: -1 }); }
  out.push({ do: 'done' });
  return out;
}

// Neighbouring seats (never the one you face) that this item may target.
function markSeats(s, itemId) {
  const n = s.wheel.length;
  if (n < 2) return [];
  const seats = [...new Set([(s.facing + n - 1) % n, (s.facing + 1) % n])].filter(i => i !== s.facing);
  return seats.filter(i => ITEMS[itemId].target(s, i));
}

function apply(s, a) {
  if (a.do === 'use') {
    const h = s.hand.find(x => x.uid === a.uid);
    const def = ITEMS[h.id];
    s.fight.using = h.uid;
    if (def.choose) { s.fight.pending = { id: h.id, uid: h.uid }; return s; }
    if (def.target) { s.fight.pending = { id: h.id, uid: h.uid, mark: true }; return s; }
    def.use(s);
    afterItem(s);
  } else if (a.do === 'choose') {
    const p = s.fight.pending; s.fight.pending = null; s.fight.using = p.uid;
    ITEMS[p.id].pick(s, a.opt);
    afterItem(s);
  } else if (a.do === 'mark') {
    const p = s.fight.pending; s.fight.pending = null; s.fight.using = p.uid;
    ITEMS[p.id].onTarget(s, a.seat);
    afterItem(s);
  } else if (a.do === 'move') {
    const n = s.wheel.length;
    s.facing = ((s.facing + a.dir) % n + n) % n;
    s.moves--;
  } else if (a.do === 'done') {
    resolveDone(s);
  }
  return s;
}

function afterItem(s) {
  for (const h of s.hand) if (h.id === 'sai') h.alt = (h.alt || 2) === 4 ? 2 : 4;   // Every Sai flips.
  if (s.dead) return;
  const m = enemy(s);
  if (s.fight.defeated || (m && m.hp <= 0)) { s.fight.defeated = true; endFight(s); }
}

// The facing monster swings at you (Done, or Fangs).
function enemyAttacks(s) {
  const m = enemy(s);
  const hits = MONSTERS[m.id].hits || 1;
  s.fight.attacked = true;
  for (let i = 0; i < hits && !s.dead; i++) {
    const atk = enemyAtk(s);
    if (MONSTERS[m.id].pierce) loseHp(s, atk); else takeAtk(s, atk);
  }
}

function resolveDone(s) {
  enemyAttacks(s);
  if (!s.dead) endFight(s);   // Survived the swing: the monster leaves either way.
}

// A monster leaves seat i. A reserve monster takes the seat and you pick 1 of 2
// items of the arriving monster's rank. With no reserve left, the seat closes.
function vacate(s, i, killed) {
  const m = s.wheel[i];
  s.mobsDefeated++;
  if (MONSTERS[m.id].gift && killed && !s.fight.attacked) s.gifts = (s.gifts || 0) + 1;   // Mimic
  if (s.reserve && s.reserve.length) {
    const nm = makeMonster(s.reserve.shift());
    s.wheel[i] = nm;
    (s.loots = s.loots || []).push(nm.rank);
  } else {
    s.wheel.splice(i, 1);   // Seats renumber as the wheel shrinks.
    if (i < s.facing) s.facing--;
  }
}

function endFight(s) {
  // Breastplate comes back only if you lost HP this fight.
  if (s.fight.lostHp) for (const h of s.fight.breastplates) s.hand.push(h);
  s.fight.breastplates = [];
  const seat = s.facing;
  s.facing = -1;
  vacate(s, seat, s.fight.defeated);
  // Ogres knocked to 0 off to the side leave once the fight is over.
  for (let i = s.wheel.length - 1; i >= 0; i--) {
    if (s.wheel[i].hp <= 0 && MONSTERS[s.wheel[i].id].sharesPain) vacate(s, i, true);
  }
  if (!s.fight.carryBlk) s.blk = 0;
  s.cleared = (s.cleared || 0) + 1;
  if (s.wheel.length === 0) s.over = true;
}

module.exports = { makeMonster, MON_CARD, ITEM_CARD, HP_MAX, HAND_LIMIT, ITEMS, MONSTERS, SUPPORTED,
                   startFight, legalActions, apply, enemyAtk, monAtk, markSeats };
