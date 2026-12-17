// Fast copy of Spinheritance's rules, for the play-test bot.
// Only cards in SUPPORTED are modelled. Anything else must not be dealt to the bot.
// Every rule here is checked against the real game by the referee (referee.gd).
//
// State is plain JSON so it can be copied cheaply: JSON round-trip or structuredClone.
// Random events (Berserker's coin, where a Spin lands, which item is drawn) are
// passed in by the caller, so the same state plus the same inputs always gives
// the same result.
//
// The order of steps follows the real game closely (Spin, item use, Done), because
// most disagreements come from two effects happening in the wrong order.

'use strict';

const HP_MAX = 6;
const HAND_LIMIT = 10;
const BEADS_CYCLE = 5;

// ---- Items -------------------------------------------------------------------
// Effect when used during a fight. Text in comments = the card's Ability.
//   use(s, h)      the whole effect of a one-click item.
//   choose / pick  the item asks you to pick an option first.
//   target / onTarget  the item asks you to pick a monster first (two-step, like the game).
//                  `any: true` = any seat, otherwise a Neighbor.
//   can(s, h)      false = the game refuses the click ("cannot") and nothing happens.
//   num(s, h)      the number printed on the card right now (checked by the referee).
//   atk            counts as "an item that Attacks" (Last Match, Chakram).
//   blkItem        counts as "an item that Blocks" (Chakram).
//   own            the rule finishes the item itself (no automatic clean-up of dead monsters).
const ITEMS = {
  // Starter set
  shield:         { rank: 1, blkItem: true, use: (s) => { gainBlk(s, 4); spend(s); } },     // Gain 4 Block.
  stone_wall:     { rank: 3, blkItem: true,                                                // Block 9. Leftover carries to next fight only.
                    use: (s) => { gainBlk(s, 9); s.fight.stoneArmed = true; spend(s); } },
  throwing_knife: { rank: 1, atk: true, choose: ['throw', 'nick'],                         // Atk 3, or Atk 1 and Keep.
                    pick: (s, opt) => { if (opt === 'throw') { hit(s, 3); spend(s); } else { hit(s, 1); keep(s); } } },
  net:            { rank: 1, choose: ['drop1', 'drop2', 'drop3'],                          // Facing Attack -1/-2/-3 for this fight.
                    pick: (s, opt) => { const m = enemy(s); if (!always(m)) m.drop = (m.drop || 0) + Number(opt.slice(-1)); spend(s); } },
  sledgehammer:   { rank: 3, own: true, can: (s) => enemyAtk(s) >= 6,                      // Defeat an enemy with 6+ Attack.
                    use: (s) => { spend(s); beginSlay(s); } },
  da_boot:        { rank: 1, own: true, can: (s) => enemy(s).hp < s.hp,                    // Defeat an enemy with fewer HP than you.
                    use: (s) => { spend(s); beginSlay(s); } },
  arrow_head:     { rank: 2, atk: true, num: () => 6,                                      // 6 Atk and Lose 2 HP.
                    use: (s) => { hit(s, 6); if (!s.dead) loseHp(s, 2); spend(s); } },
  medallion:      { rank: 1, blkItem: true, can: (s) => 7 - s.hp > 0, num: (s) => Math.max(0, 7 - s.hp),   // Card: +1 Block per missing HP.
                    use: (s) => { gainBlk(s, 7 - s.hp); spend(s); } },                       // GAME: 7 - HP (1 more than the card). Flagged for Nathan.
  helmet:         { rank: 1, blkItem: true, num: (s) => Math.min(s.hp, enemy(s).hp),       // Block = lower HP of you/enemy.
                    use: (s) => { gainBlk(s, Math.min(s.hp, enemy(s).hp)); spend(s); } },

  // First area (Verdant)
  sai:            { rank: 1, atk: true, num: (s, h) => h.alt || 2,                         // Atk 2 or 4; flips after every item used.
                    use: (s, h) => { hit(s, h.alt || 2); spend(s); } },
  bracers:        { rank: 1, blkItem: true, can: (s) => s.wheel.length >= 2,               // Block = Attack of the seat one back ("right").
                    use: (s) => { gainBlk(s, shownAtk(s, seatAt(s, -1))); spend(s); } },
  fangs:          { rank: 2, own: true, use: (s) => {                                      // Take its hit, then Defeat it and Heal its (earlier) HP.
                      const stored = enemy(s).hp;
                      monsterSwings(s, s.facing);                 // One swing, whatever the monster.
                      if (s.dead || s.facing < 0) { spend(s); return; }
                      spend(s); heal(s, stored); endFight(s); } },   // Leaves without its "when Defeated" ability.
  poison_flask:   { rank: 2, target: (s, i) => s.wheel[i].hp > 0,                         // Mark a Neighbor with 4 Poison.
                    onTarget: (s, i) => { s.wheel[i].poison = (s.wheel[i].poison || 0) + 4; spend(s); } },
  crossbow:       { rank: 2, atk: true, num: () => 4,                                      // 4 Atk to a Neighbor.
                    target: (s, i) => s.wheel[i].hp > 0 && !atkImmune(s.wheel[i]),
                    onTarget: (s, i) => { hitAt(s, i, 4); spend(s); } },
  shrapnel_crossbow: { rank: 1, atk: true, num: (s, h) => h.n || 4,
                    target: (s, i) => s.wheel[i].hp > 0 && !atkImmune(s.wheel[i]),
                    onTarget: (s, i, h) => { hitAt(s, i, (h && h.n) || 4); spend(s); } },
  victory_flask:  { rank: 2, num: (s) => 1 + s.mobsDefeated,                               // Heal 1 + monsters Defeated this dungeon.
                    use: (s) => { heal(s, 1 + s.mobsDefeated); spend(s); } },
  breastplate:    { rank: 3, blkItem: true, use: (s) => { gainBlk(s, 2); keep(s); } },     // Block 2; Keep if you lose HP this fight.
  spiked_flail:   { rank: 3, atk: true, num: (s) => 2 * s.hpLossEvents,                    // Atk 2 x times you lost HP this dungeon.
                    use: (s) => { hit(s, 2 * s.hpLossEvents); spend(s); } },

  // Later areas
  bloody_gauntlets: { rank: 1, atk: true, num: (s) => 1 + HP_MAX - s.hp,                   // Card: +1 Attack per missing HP.
                    use: (s) => { hit(s, 1 + HP_MAX - s.hp); spend(s); } },                  // GAME: 1 + missing HP.
  left_bracer:    { rank: 1, blkItem: true, can: (s) => s.wheel.length >= 2,               // Block = Attack of the Neighbor on the Left.
                    use: (s) => { gainBlk(s, shownAtk(s, seatAt(s, 1))); spend(s); } },
  grimoire:       { rank: 2, atk: true, can: (s) => s.lastMobAtk > 0, num: (s) => s.lastMobAtk || 0,   // Attack = Attack of the last monster you spun.
                    use: (s) => { hit(s, s.lastMobAtk); spend(s); } },
  double_axe:     { rank: 2, atk: true, num: () => 2, use: (s) => {                         // 2 Atk to the enemy and each Neighbor, once each.
                      for (const i of cleaveSeats(s)) { hitAt(s, i, 2); if (s.dead) break; }
                      spend(s); } },
  spiked_shield:  { rank: 1, own: true, atkWhen: (s, h) => (h.face || 'atk') === 'atk',    // 3 Attack or 3 Block. Alternates on item use.
                    blkWhen: (s, h) => h.face === 'blk',
                    tag: (s, h) => h.face || 'atk',
                    use: (s, h) => {
                      if ((h.face || 'atk') === 'atk') { hit(s, 3); spend(s); if (!s.dead && s.facing >= 0 && enemy(s).hp <= 0) beginSlay(s); }
                      else { gainBlk(s, 3); spend(s); settle(s); } } },
  grief_jar:      { rank: 2, blkItem: true, can: (s, h) => (h.jar || 0) > 0, num: (s, h) => h.jar || 0,   // Gains +2 Block each time you lose HP.
                    use: (s, h) => { gainBlk(s, h.jar || 0); spend(s); } },
  longbow:        { rank: 2, atk: true, own: true, num: () => 5, can: (s) => opposite(s) >= 0,           // 5 Atk to the monster directly across.
                    use: (s) => { const i = opposite(s); hitAt(s, i, 5); spend(s);
                      if (!s.dead && s.wheel[i] && s.wheel[i].hp <= 0) slayDown(s, i); } },
  shrapnel_longbow: { rank: 1, atk: true, own: true, num: (s, h) => h.n || 5, can: (s) => opposite(s) >= 0,
                    use: (s, h) => { const i = opposite(s); hitAt(s, i, (h && h.n) || 5); spend(s);
                      if (!s.dead && s.wheel[i] && s.wheel[i].hp <= 0) slayDown(s, i); } },
  lantern:        { rank: 3, num: (s, h) => h.n || 1, use: (s, h) => {                      // Heal N, then N+1. Keep if still missing HP.
                      heal(s, h.n || 1);
                      if (s.hp < HP_MAX) { h.n = (h.n || 1) + 1; keep(s); } else spend(s); } },
  mirror_shard:   { rank: 2, blkItem: true, can: (s) => s.lastBlk > 0, num: (s) => s.lastBlk || 0,            // Block = the last Block you gained.
                    use: (s) => { gainBlk(s, s.lastBlk); spend(s); } },
  iron_chain:     { rank: 1, atk: true, own: true, num: (s, h) => h.n || 2, use: (s, h) => {  // 2 Atk. Exact Defeat: Keep and +1 Atk.
                      const n = h.n || 2;
                      hit(s, n);
                      const l = s.fight.lastHit;
                      const exact = l && l.landed > 0 && l.landed === l.before && s.wheel[l.i] && s.wheel[l.i].hp <= 0;
                      if (exact) { h.n = n + 1; keep(s); } else spend(s); } },
  abacus:         { rank: 1, blkItem: true, num: (s) => s.beads || 1, use: (s) => { gainBlk(s, s.beads || 1); spend(s); } },   // 1-5 Block, changes on item use.
  cleaver:        { rank: 2, atk: true, num: () => 4, use: (s) => {                         // Atk 4, then your HP = the enemy's HP.
                      hit(s, 4);
                      if (s.dead) { spend(s); return; }
                      const l = s.fight.lastHit, m = s.wheel[l ? l.i : s.facing];
                      if (m && m.hp > 0) {
                        const want = Math.min(HP_MAX, m.hp);
                        if (want > s.hp) heal(s, want - s.hp); else if (want < s.hp) loseHp(s, s.hp - want);
                      }
                      spend(s); } },
  wrecking_ball:  { rank: 2, atk: true, num: () => 5, use: (s) => {                         // Attack 5 until any Defeat; overkill hits you. Cap 10.
                      let over = 0;
                      for (let swing = 0; swing < 10 && !s.dead; swing++) {
                        const m = enemy(s);
                        if (!m || m.hp <= 0) break;
                        const before = m.hp;
                        hit(s, 5);
                        if (s.dead) { spend(s); return; }
                        const landed = (s.fight.lastHit && s.fight.lastHit.landed) || 0;
                        const now = s.wheel[s.facing];
                        if (now && now.hp <= 0 && before > 0) {
                          over = Math.max(0, landed - before);
                          break;
                        }
                        if (atkImmune(m) || landed <= 0) continue;
                      }
                      if (!s.dead && over > 0) takeAtk(s, over);
                      spend(s); } },
  blood_chalice:  { rank: 1, can: (s) => s.lastHpLost > 0, num: (s) => s.lastHpLost || 0,       // Heal = the HP you most recently lost.
                    use: (s) => { heal(s, s.lastHpLost); spend(s); } },
  lollipop:       { rank: 1, can: (s) => s.wheel.some(m => m.hp > 0), num: (s) => {            // Set your HP to the lowest living Monster HP (cap 6).
                      const live = s.wheel.filter(m => m.hp > 0).map(m => m.hp);
                      return live.length ? Math.min(...live) : 0; },
                    use: (s) => {
                      const live = s.wheel.filter(m => m.hp > 0).map(m => m.hp);
                      if (!live.length) return;
                      const want = Math.min(HP_MAX, Math.min(...live));
                      if (want > s.hp) heal(s, want - s.hp);
                      else if (want < s.hp) loseHp(s, s.hp - want);
                      spend(s); } },
  double_buckler: { rank: 1, blkItem: true, can: (s) => s.bucklerSeen, num: (s) => s.bucklerSeen ? s.lastAttackerAtk : 0,   // Block = Attack of the last enemy that attacked you.
                    use: (s) => { gainBlk(s, s.lastAttackerAtk); spend(s); } },
  cursed_scroll:  { rank: 1, num: () => 6, use: (s) => { heal(s, 6); spend(s); } },          // Heal 6. On Spin, lose 1 HP (while held).
  last_match:     { rank: 2, own: true, can: (s, h) => !handHasAtk(s, h),                  // Defeat the enemy if you hold no other item that Attacks.
                    use: (s) => { spend(s); beginSlay(s); } },
  hammock:        { rank: 1, own: true, use: (s) => { heal(s, 3); spend(s); s.fight.itemFlee = true; } },   // Heal 3, then Flee after tail.
  flying_saucer:  { rank: 2, own: true, use: (s) => {                                      // Flee, then gain 5 Block (it arrives after the next Spin).
                      spend(s);
                      if (enemy(s).hp <= 0) { beginSlay(s); return; }
                      flee(s);
                      if (!s.dead && !s.over && s.facing < 0) s.saucerDue = 5; } },
  napalm:         { rank: 3, own: true, use: (s) => {                                      // Enemy, its Neighbors and you: HP becomes 1.
                      for (const i of [s.facing, ...neighborsOf(s, s.facing).reverse()]) { const m = s.wheel[i]; if (m.hp > 1) m.hp = 1; }
                      if (s.hp > 1) loseHp(s, s.hp - 1);
                      spend(s);
                      if (!s.dead && s.facing >= 0 && enemy(s).hp <= 0) beginSlay(s); } },
  crowbar:        { rank: 1, atk: true, own: true, num: () => 2, use: (s) => {              // Attack 2. If this Defeats the enemy, draw 1 item.
                      hit(s, 2); spend(s);
                      const l = s.fight.lastHit;
                      if (!s.dead && l && s.wheel[l.i] && s.wheel[l.i].hp <= 0) draw(s); } },
  ale_flagon:     { rank: 1, use: (s) => {                                                  // Heal yourself and the enemy 3. Draw an item.
                      heal(s, 3);
                      const m = enemy(s); if (m.hp > 0) m.hp += 3;
                      draw(s); spend(s); } },
  lucky_nickel:   { rank: 2, blkItem: true, coin: true, use: (s, h) => {                    // Card: 2 Block, or 6 Block and lose 2 HP. Keep.
                      // GAME: you do not choose. A coin decides. (h.coin is the coin, when the caller knows it.)
                      const hi = h.coin !== undefined ? !!h.coin : (s.mobsDefeated + s.hpLossEvents + s.hand.length) % 2 === 1;
                      delete h.coin;
                      gainBlk(s, hi ? 6 : 2);
                      if (hi) loseHp(s, 2);
                      if (s.dead) spend(s); else keep(s); } },
  pacemaker:      { rank: 2, passive: true },                                             // Unplayable. Lose exactly 2 HP: Heal 1.
  healing_potion: { rank: 3, passive: true },                                             // Unplayable. If you would die, discard this and Heal 3.
  tesla_coil:     { rank: 1, own: true,                                                    // Defeat the monster Across if it could not hurt you through your Block.
                    can: (s) => { const i = across(s, s.facing); return i >= 0 && incomingAt(s, i) === 0; },
                    use: (s) => { const i = across(s, s.facing); spend(s); defeatAt(s, i); } },
  measuring_tape: { rank: 3, any: true, target: (s, i) => s.wheel[i].hp > 0 && s.wheel[i].hp === s.hp,   // Defeat any monster with HP equal to yours.
                    onTarget: (s, i) => { spend(s); defeatAt(s, i); } },
  spinning_top:   { rank: 1, any: true, num: (s, h) => h.n || 0,                           // Defeat a monster with HP equal to this number. +1 each Spin.
                    target: (s, i, h) => s.wheel[i].hp > 0 && s.wheel[i].hp === ((h && h.n) || 0),
                    onTarget: (s, i) => { spend(s); defeatAt(s, i); } },
  miasma:         { rank: 3, can: (s) => s.wheel.some(m => m.hp > 0), use: (s) => {         // Poison every monster by the lowest HP on the wheel.
                      const n = Math.min(...s.wheel.filter(m => m.hp > 0).map(m => m.hp));
                      for (const m of s.wheel) if (m.hp > 0) m.poison = (m.poison || 0) + n;
                      spend(s); } },
  blood_pact:     { rank: 0, use: (s) => { chipHp(s, s.facing, 2); loseHp(s, 2); spend(s); } },   // You and the enemy lose 2 HP. (From Cultist.)
  shrapnel_gun:   { rank: 3, use: (s) => {                                                  // Convert hotbar Block items → Crossbow/Longbow at Block value, then Draw 1.
                      const gun = using(s);
                      const targets = s.hand.filter(h => h && h !== gun && !h.wait && ITEMS[h.id] && ITEMS[h.id].blkItem);
                      for (const h of targets) {
                        let n = 0;
                        if (ITEMS[h.id].num) n = Number(ITEMS[h.id].num(s, h)) || 0;
                        else if (h.id === 'shield') n = 4;
                        else if (h.id === 'stone_wall') n = 9;
                        else if (h.id === 'breastplate') n = 2;
                        else if (h.id === 'lucky_nickel') n = 6;
                        if (!(n > 0)) continue;
                        h.id = 'shrapnel_crossbow'; // bot: always Shrapnel Crossbow (game is 50/50)
                        h.n = n;
                      }
                      spend(s);
                      draw(s);
                    } },
};

// ---- Monsters -------------------------------------------------------------------
// Base stats come from the catalog. Most abilities are written where they happen
// (search for the id); the flags here cover the simple ones.
const MONSTERS = {
  // Starter set
  golem: {}, wizard: {},
  goblin: { noAtkDamage: true },                       // I cannot take Attack damage.
  dragon: { pierce: true },                            // My Attack ignores Block.
  hornet_swarm: { hits: 2 },                           // I Attack twice.
  skeleton: { hpFromLastFaced: true },                 // I copy the HP of the last enemy you faced.
  dire_wolf: { always: true, atkFn: (s) => s.hp },     // Attack = your HP.
  bandit: { atkFn: (s) => s.hand.length },             // +1 Atk per item held RIGHT NOW.
  slime_boss: { always: true, atkFn: (s, m) => m.hp }, // Attack = my HP.
  // First area (Verdant)
  eel: { conductive: true },                           // When facing me, I take Attack damage equal to Block you gain.
  ogre: { sharesPain: true },                          // When you lose HP, I lose equal HP.
  berserker: { berserk: true },                        // On Spin, 50%: +4 Attack, otherwise -3 (never below 0).
  mimic: { gift: true },                               // Defeated before I Attack: you gain an item.
  needleback: { thorns: 2 },                           // When I take Attack damage, I Attack you for 2.
  vampire: { bloodlust: true },                        // Each time you lose HP: +1 HP and +1 Attack.
  // Later areas
  juggernaut: {},                                      // When you Spin me, Gain a Shield.
  wraith: {},                                          // When I am Defeated, set your HP to my most recent HP.
  hollow: {},                                          // Even Attack or Block values happen twice against me.
  shambling_mound: {},                                 // I Attack until I die; I lose 1 HP each time I Attack.
  shark: {},                                           // I Attack until you lose HP.
  druid: {},                                           // After I Attack, I Heal you for double the HP you lost.
  snitch: {},                                          // When I Attack, my Neighbors gain +2 Attack.
  minotaur: {},                                        // Each time you fully Block an Attack, I gain +1 Attack.
  anvil: {},                                           // +4 HP and +4 Attack while I am facing you.
  amalgam: {},                                         // After any item you use while facing me, double my HP and Attack.
  scaredcrow: {},                                      // After you Use an Item while facing me, I Flee and gain +2 Attack.
  bushido: {},                                         // After each item you use while facing me, swap my HP and Attack.
  harpy: {},                                           // I Attack when you Spin me and after each item you use.
  commander: {},                                       // My Neighbors have +2 Attack. First time I would be Defeated, I Flee and gain 3 HP.
  sandbag: {},                                         // When you Spin me, if my Attack would kill you, I Flee and lose 2 Attack.
  barkeep: {},                                         // Toast: Heal 3 or Poison 3 for you and Neighbors.
  mouse: {},                                           // When you Spin me, if you have more HP than me, I lose 2 HP and Flee.
  cultist: {},                                         // When you Spin me or my Neighbor, gain a Blood Pact.
  shadow_puppet: { always: true, atkFn: (s, m) => {    // Attack = Attack of the monster Across from me.
    const a = across(s, s.wheel.indexOf(m));
    return a < 0 || s.wheel[a].id === 'shadow_puppet' ? 0 : shownAtk(s, a); } },
  huntsman: {},                                        // When the monster Across from me Attacks you, I also Attack.
  poison_frog: {},                                     // Spin me, or hit me with an Attack: you gain 2 Poison.
  glass_asp: {},                                       // Spin me: you gain 4 Poison. When I lose HP, you lose that much Poison.
  plague_doctor: {},                                   // On each Spin, you and every monster gain 1 Poison.
};

// Written, but the referee has not yet agreed with the real game on them.
// They are not dealt to the bot and do not count as known.
// Poison Frog: in the real game the 2 Poison for hitting it arrives late (after its
// animation, not at the moment of the hit), so the result depends on timing. Not agreed.
const PENDING = ['poison_frog'];
const SUPPORTED = { items: Object.keys(ITEMS).filter(i => !PENDING.includes(i)), monsters: Object.keys(MONSTERS).filter(i => !PENDING.includes(i)) };

// ---- Card data from the game's catalog ------------------------------------------
const CATALOG = require('../../data/catalog.json');
const MON_CARD = Object.fromEntries(CATALOG.monsters.map(m => [m.id, m]));
const ITEM_CARD = Object.fromEntries(CATALOG.items.map(i => [i.id, i]));

// ---- The small ability vocabulary -------------------------------------------------
// An item whose catalog behaviour is a recipe (scripts/item_recipe.gd) needs no rule of
// its own: its steps are read from the catalog. Same limits as the game: four steps,
// numbers 1 to 12, an Attack that ends the fight stops the steps after it, and a draw
// item leaves the hand first and is never Kept.
const RECIPE_VERBS = ['attack', 'block', 'heal', 'draw'];
function recipeRule(card) {
  const ops = card.ops || {};
  const steps = (Array.isArray(ops.steps) ? ops.steps : [])
    .filter(st => st && RECIPE_VERBS.includes(st.do)).slice(0, 4)
    .map(st => ({ do: st.do, n: Math.max(1, Math.min(12, Number(st.n == null ? 1 : st.n) || 1)) }));
  const draws = steps.some(st => st.do === 'draw');
  const kept = !!ops.keep && !draws;
  const rule = {
    rank: card.tier, recipe: true,
    use: (s) => {
      for (const st of steps) {
        if (st.do === 'attack') {
          hit(s, st.n);
          if (s.dead || !enemy(s) || enemy(s).hp <= 0) break;
        } else if (st.do === 'block') gainBlk(s, st.n);
        else if (st.do === 'heal') heal(s, st.n);
        else if (st.do === 'draw') { spend(s); for (let i = 0; i < st.n; i++) draw(s); return; }
      }
      if (kept) keep(s); else spend(s);
    },
  };
  if (steps.some(st => st.do === 'attack')) rule.atk = true;
  else if (steps.some(st => st.do === 'block')) rule.blkItem = true;
  return rule;
}
for (const c of CATALOG.items) {
  if (c.ops && c.ops.kind === 'recipe' && !ITEMS[c.id]) { ITEMS[c.id] = recipeRule(c); SUPPORTED.items.push(c.id); }
}
function makeMonster(id) {
  const c = MON_CARD[id];
  return { id, hp: c.hp_base, atk: c.atk_base == null ? 0 : c.atk_base, rank: c.tier, poison: 0 };
}
// "Draw an item". Which item is random: if the caller already knows (s.draws), it
// arrives now; otherwise it is counted in s.gifts for the caller to hand over.
function draw(s) {
  if (s.draws && s.draws.length) addItem(s, s.draws.shift());
  else s.gifts = (s.gifts || 0) + 1;
}
function addItem(s, id) {
  if (s.hand.length >= HAND_LIMIT) return null;      // The game asks what to throw away; the copy just skips the gain.
  s.uid = Math.max(s.uid || 0, ...s.hand.map(h => h.uid)) + 1;
  const h = { id, uid: s.uid };
  s.hand.push(h);
  return h;
}

// ---- Helpers ----------------------------------------------------------------
function enemy(s) { return s.wheel[s.facing]; }
function quiet(m) { return !!m.quiet; }                                // Quiet Bell (or Kiss of Death) took the ability away.
function is(m, id) { return !!m && m.id === id && !quiet(m); }         // This monster, with its ability working.
function always(m) { return !!MONSTERS[m.id].always && !quiet(m); }    // "Attack always equals…": Net and auras do nothing.
function atkImmune(m) { return !!MONSTERS[m.id].noAtkDamage && !quiet(m); }
function seatAt(s, off) { const n = s.wheel.length; return ((s.facing + off) % n + n) % n; }
function neighborsOf(s, i) {             // Seat one back, then seat one on. Fewer on a small wheel.
  const n = s.wheel.length;
  if (n < 2 || i < 0) return [];
  return [...new Set([(i + n - 1) % n, (i + 1) % n])].filter(j => j !== i);
}
function cleaveSeats(s) { return [s.facing, ...neighborsOf(s, s.facing)]; }
function opposite(s) {                   // Directly across: only on a wheel with an even number of seats.
  const n = s.wheel.length;
  if (n < 2 || n % 2 !== 0 || s.facing < 0) return -1;
  return (s.facing + n / 2) % n;
}

// Attack as printed on the wheel right now.
function shownAtk(s, i) {
  const m = s.wheel[i];
  if (!m) return 0;
  const def = MONSTERS[m.id];
  let a = def.atkFn && !quiet(m) ? def.atkFn(s, m) : m.atk;
  if (always(m)) return Math.max(0, a);
  a = Math.max(0, a) + plusOf(s, i);
  if (m.up) a += 4;                                                   // Anvil while facing
  a += aura(s, i);
  if (i === s.facing && m.drop) a = Math.max(0, a - m.drop);          // Net
  return Math.max(0, a);
}
// Snitch's +2s are kept apart from the monster's own Attack (Berserker's swings never eat them).
// The game shows none of it on Vampire, and none on Bandit while you are fighting Bandit.
function plusOf(s, i) {
  const m = s.wheel[i];
  if (!m.plus || m.id === 'vampire' || (m.id === 'bandit' && i === s.facing)) return 0;
  return m.plus;
}
// Commander: +2 Attack to the seat on each side (both sides are the same seat on a wheel of two).
function aura(s, i) {
  const n = s.wheel.length;
  let a = 0;
  s.wheel.forEach((c, k) => {
    if (c.id !== 'commander' || quiet(c) || c.hp <= 0) return;
    for (const j of [(k - 1 + n) % n, (k + 1) % n]) if (j !== k && j === i) a += 2;
  });
  return a;
}
// Directly across, counting living monsters only (even count needed).
function across(s, from) {
  const living = s.wheel.map((m, i) => i).filter(i => s.wheel[i].hp > 0);
  const n = living.length;
  if (n < 2 || n % 2 !== 0) return -1;
  const pos = living.indexOf(from);
  return pos < 0 ? -1 : living[(pos + n / 2) % n];
}
// HP you would lose if the monster in seat i swung right now, with the Block you have.
function incomingAt(s, i) {
  const m = s.wheel[i];
  let left = s.blk, total = 0;
  const swing = () => {
    const atk = shownAtk(s, i);
    if (MONSTERS[m.id].pierce && !quiet(m)) return atk;
    const dmg = Math.max(0, atk - left); left = Math.max(0, left - atk); return dmg;
  };
  if (is(m, 'shark')) { for (let z = 0; z < 5; z++) { const d = swing(); if (d > 0) { total = d; break; } } }
  else { const hits = hitCount(s, i); for (let h = 0; h < hits; h++) total += swing(); }
  for (const w of watchers(s, i)) {                                   // Huntsman joins in
    const atk = shownAtk(s, w);
    total += Math.max(0, atk - left); left = Math.max(0, left - atk);
  }
  return total;
}
// Huntsmen sitting directly across from the monster in seat i.
function watchers(s, i) {
  return s.wheel.map((m, k) => k).filter(k => is(s.wheel[k], 'huntsman') && s.wheel[k].hp > 0 && across(s, k) === i);
}
// Huntsman: after the monster across from it has attacked you, it attacks too.
function straightShot(s, attacker) {
  for (const k of watchers(s, attacker)) { if (s.dead) return; monsterSwings(s, k); }
}
// Set the printed Attack to v (Amalgam, Bushido): later Net and auras still apply on top.
function setShownAtk(s, i, v) {
  const m = s.wheel[i];
  m.atk = v - aura(s, i) - (m.up ? 4 : 0) - plusOf(s, i);
}
function monAtk(s, m) { return shownAtk(s, s.wheel.indexOf(m)); }
function enemyAtk(s) { return shownAtk(s, s.facing); }

function using(s) { return s.hand.find(h => h.uid === s.fight.using); }
function count(s) { s.fight.counted = true; }
// The item is used up and leaves the hand.
function spend(s) {
  const i = s.hand.findIndex(h => h.uid === s.fight.using);
  if (i >= 0) discardAt(s, i);
  count(s);
}
// The item is used but Kept: it waits face-down until the fight ends.
function keep(s) { const h = using(s); if (h) h.wait = true; count(s); }
function discardAt(s, i) { s.hand.splice(i, 1); }
function heal(s, n) { s.hp = Math.min(HP_MAX, s.hp + Math.max(0, n)); }
function atkScoreOk(s, h) {              // "An item that Attacks", the way the game counts it.
  if (h.wait) return false;
  const def = ITEMS[h.id];
  if (!def) return false;
  if (def.atkWhen) return def.atkWhen(s, h);
  return !!def.atk;
}
function handHasAtk(s, except) { return s.hand.some(h => h !== except && atkScoreOk(s, h)); }

function gainBlk(s, n) {
  if (!(n > 0)) return;
  const m = enemy(s);
  if (is(m, 'hollow') && n % 2 === 0) {                 // Hollow: even Block happens twice
    s.lastBlk = n; s.blk += 2 * n;
    return;
  }
  s.lastBlk = n;
  s.blk += n;
  if (m && m.hp > 0 && is(m, 'eel')) hitAt(s, s.facing, n);   // Eel
}

// Attack damage to the monster in seat i (your items, Eel's shock).
// Only lowers HP: monsters at 0 leave in settle() / deadSweep().
function hitAt(s, i, n, again) {
  const m = s.wheel[i];
  if (!m) return;
  if (!again && n > 0 && n % 2 === 0 && is(m, 'hollow')) {          // Hollow: even Attack happens twice
    hitAt(s, i, n, true);
    if (s.dead || !s.wheel[i]) return;
    hitAt(s, i, n, true);
    return;
  }
  if (is(m, 'poison_frog')) s.poison = (s.poison || 0) + 2;          // Poison Frog: touching it poisons you
  s.fight.lastHit = { i, before: m.hp, landed: 0 };
  if (atkImmune(m) || n <= 0) return;
  const before = m.hp;
  s.fight.lastHit.landed = n;
  m.preHit = before;
  m.hp = Math.max(0, before - n);
  if (MONSTERS[m.id].thorns && !quiet(m) && before > 0) takeAtk(s, MONSTERS[m.id].thorns);   // Needleback
  if (is(m, 'glass_asp')) s.poison = Math.max(0, (s.poison || 0) - (before - m.hp));         // Glass Asp
}
function hit(s, n) { hitAt(s, s.facing, n); }
// HP loss that is not Attack damage (Mound's own decay, Poison).
function chipHp(s, i, n) {
  const m = s.wheel[i];
  if (!m || n <= 0) return;
  m.preHit = m.hp;
  m.hp = Math.max(0, m.hp - n);
  if (is(m, 'glass_asp')) s.poison = Math.max(0, (s.poison || 0) - (m.preHit - m.hp));       // Glass Asp
}

// An Attack aimed at you that Block can stop (thorns).
function takeAtk(s, atk) {
  const dmg = Math.max(0, atk - s.blk);
  s.blk = Math.max(0, s.blk - atk);
  loseHp(s, dmg);
}

// One HP-loss event of size n (a hit after Block, or "Lose N HP").
function loseHp(s, n) {
  if (n <= 0 || s.hp <= 0) return;
  const lost = Math.min(n, s.hp);
  s.hp -= lost;
  s.hpLossEvents++; s.fight.lostHp = true;
  s.lastHpLost = n;                                                   // The size of the hit, even past 0 HP.
  for (const h of s.hand) if (h.id === 'grief_jar' && !h.wait) h.jar = (h.jar || 0) + 2;
  for (const m of s.wheel) {
    if (MONSTERS[m.id].sharesPain && !quiet(m) && m.hp > 0) { m.hp = Math.max(0, m.hp - lost); }  // Ogre
  }
  for (const m of s.wheel) {
    if (MONSTERS[m.id].bloodlust && !quiet(m) && m.hp > 0) { m.hp++; m.atk++; }      // Vampire
  }
  if (s.hp > 0 && n === 2 && s.hand.some(h => h.id === 'pacemaker' && !h.wait)) heal(s, 1);   // Pacemaker
  if (s.hp <= 0) {
    const p = s.hand.findIndex(h => h.id === 'healing_potion' && !h.wait);
    if (p >= 0) { discardAt(s, p); s.hp = 3; }                        // Healing Potion
    else s.dead = true;
  }
}

// A monster swings at you once. Returns the HP-loss size after Block.
function monsterSwings(s, i) {
  const m = s.wheel[i];
  s.fight.attacked = true;
  s.lastAttackerAtk = shownAtk(s, i); s.bucklerSeen = true;
  if (is(m, 'snitch') && m.hp > 0) {                                  // Snitch: Neighbors +2 Attack, for good
    for (const j of neighborsOf(s, i)) { const w = s.wheel[j]; if (w.hp > 0 && !always(w)) w.plus = (w.plus || 0) + 2; }
  }
  const atk = shownAtk(s, i);
  const pierce = !!MONSTERS[m.id].pierce && !quiet(m);
  const beforeBlk = s.blk;
  const incoming = pierce ? atk : Math.max(0, atk - s.blk);
  if (!pierce) s.blk = Math.max(0, s.blk - atk);
  if (!pierce && incoming === 0 && beforeBlk > 0) {                   // Minotaur: every full Block, whoever swung
    for (const w of s.wheel) if (is(w, 'minotaur') && w.hp > 0) w.atk += 1;
  }
  loseHp(s, incoming);
  if (!s.dead && incoming > 0 && is(m, 'druid')) heal(s, incoming * 2);   // Druid
  return incoming;
}

// ---- Monsters leaving -----------------------------------------------------------
// "When I am Defeated" abilities. Runs once per monster, also when it merely
// survived your fight (the game treats the end of a fight as a Defeat).
function onDefeated(s, i) {
  const m = s.wheel[i];
  if (!m || m.rewarded) return;
  m.rewarded = true;
  if (m.id === 'wraith' && !m.quiet) {                                // Lifelink: your HP becomes its most recent HP
    const died = m.hp <= 0 && m.preHit !== undefined;
    const target = Math.min(HP_MAX, Math.max(0, died ? m.preHit : m.hp));
    if (target > s.hp) heal(s, target - s.hp);
    else if (target < s.hp) loseHp(s, s.hp - target);
  }
}

// The fight with the facing monster is over and it leaves (killed or not).
function beginSlay(s) {
  if (s.facing < 0) return;
  onDefeated(s, s.facing);
  if (s.dead) return;
  if (commanderFlees(s, s.facing)) return;
  endFight(s);
}
// Commander: the first time it would be Defeated it gets away instead, with 3 more HP
// (3 HP if it was at 0). If you were fighting it, you Flee.
function commanderFlees(s, i) {
  const m = s.wheel[i];
  if (!is(m, 'commander') || m.fled) return false;
  m.fled = true;
  m.hp = m.hp <= 0 ? 3 : m.hp + 3;
  m.rewarded = false; delete m.preHit;
  if (i === s.facing) flee(s);
  return true;
}
// A "Defeat" item used on seat i (the monster may still have HP).
function defeatAt(s, i) {
  if (i === s.facing) { beginSlay(s); return; }
  onDefeated(s, i);
  if (s.dead) return;
  if (commanderFlees(s, i)) return;
  s.wheel[i].hp = 0;
  killNeighbor(s, i);
}

// A monster at 0 HP leaves: the facing one ends the fight, others just go.
function slayDown(s, i) {
  const m = s.wheel[i];
  if (!m || m.hp > 0) return;
  if (commanderFlees(s, i)) return;
  if (i === s.facing) beginSlay(s); else killNeighbor(s, i);
}
function killNeighbor(s, i) {
  onDefeated(s, i);
  if (s.dead) return;
  if (MONSTERS[s.wheel[i].id].gift) draw(s);       // Mimic off to the side always pays
  vacate(s, i);
  if (s.facing >= 0 && enemy(s).hp <= 0) slayDown(s, s.facing);
}
// After an item: dead Neighbors leave (last seat first), then the facing monster.
function settle(s) {
  if (s.dead || s.facing < 0) return;
  for (let i = s.wheel.length - 1; i >= 0; i--) {
    if (s.dead || s.facing < 0) return;
    if (i < s.wheel.length && i !== s.facing && s.wheel[i].hp <= 0) slayDown(s, i);
  }
  if (!s.dead && s.facing >= 0 && enemy(s).hp <= 0) slayDown(s, s.facing);
}
// The game's general sweep: first seat first, facing included.
function deadSweep(s) {
  let guard = 0;
  while (!s.dead && guard++ < 24) {
    const i = s.wheel.findIndex(m => m.hp <= 0);
    if (i < 0) return;
    const fighting = s.facing >= 0;
    slayDown(s, i);
    if (fighting && s.facing < 0) return;
  }
}

// A monster leaves seat i. A reserve monster takes the seat and you pick 1 of 2
// items of the arriving monster's rank. With no reserve left, the seat closes.
function vacate(s, i) {
  s.mobsDefeated++;
  if (s.reserve && s.reserve.length) {
    const nm = makeMonster(s.reserve.shift());
    s.wheel[i] = nm;
    (s.loots = s.loots || []).push(nm.rank);
  } else {
    s.wheel.splice(i, 1);   // Seats renumber as the wheel shrinks.
    if (i < s.facing) s.facing--;
  }
}

// What every fight end shares: Kept items come back, Block is cleared.
function cleanupFight(s) {
  for (let i = s.hand.length - 1; i >= 0; i--) {
    const h = s.hand[i];
    if (!h.wait) continue;
    if (h.id === 'breastplate' && !s.fight.lostHp) { discardAt(s, i); continue; }   // Only Kept if you lost HP this fight.
    h.wait = false;
  }
  s.stoneSaved = s.fight.stoneArmed ? s.blk : 0;                      // Stone Wall: leftover Block waits for the next Spin.
  s.fight.stoneArmed = false;
  s.blk = 0;
}

function endFight(s) {
  const seat = s.facing;
  if (seat < 0) return;
  if (MONSTERS[s.wheel[seat].id].gift && !s.fight.attacked) draw(s);   // Mimic
  s.facing = -1;
  vacate(s, seat);
  cleanupFight(s);
  // Monsters knocked to 0 off to the side (Ogre) leave once the fight is over.
  for (let i = s.wheel.length - 1; i >= 0; i--) {
    if (i < s.wheel.length && s.wheel[i].hp <= 0) { onDefeated(s, i); if (s.dead) return; vacate(s, i); }
  }
  s.cleared = (s.cleared || 0) + 1;
  if (s.wheel.length === 0) s.over = true;
}

// You leave the fight and the monster stays on the wheel. The wheel Spins again.
function flee(s) {
  if (s.facing < 0) return;
  s.fight.pending = null;
  s.lastMobAtk = enemyAtk(s);
  deadSweep(s);
  if (s.dead || s.facing < 0) return;
  const m = enemy(s);
  m.drop = 0;
  if (m.atkNext !== undefined) { m.atk = m.atkNext; delete m.atkNext; }   // A Berserker you were fighting shows its new mood.
  s.facing = -1;
  dropAnvils(s);
  cleanupFight(s);
  if (s.wheel.length === 0) s.over = true;
}

// Anvil: +4/+4 only while it faces you. Leaving the face puts HP back to what it
// was before, so damage dealt while it was raised does not stay.
function raiseAnvil(s) {
  const m = enemy(s);
  if (!is(m, 'anvil') || m.up || m.hp <= 0) return;
  m.savedHp = m.hp; m.hp += 4; m.up = true;
}
function dropAnvils(s, all) {
  s.wheel.forEach((m, i) => {
    if (!m.up) return;
    if (!all && i === s.facing && !quiet(m) && m.hp > 0) return;
    if (m.hp > 0) m.hp = m.savedHp;
    m.up = false; delete m.savedHp;
  });
}

// ---- Fight flow ---------------------------------------------------------------
// Skeleton shows the HP of the last monster you spun, until you face it.
function syncCopiers(s) {
  s.wheel.forEach((m, i) => { if (MONSTERS[m.id].hpFromLastFaced && !quiet(m) && m.hp > 0 && i !== s.facing) m.hp = s.lastFacedHp; });
}

// The wheel lands on `seat`. Everything that happens "on Spin", in the game's order.
// coin: true/false or a function returning one, for each Berserker on the wheel.
function startFight(s, seat, coin) {
  s.facing = seat;
  const m = s.wheel[seat];
  s.blk = s.stoneSaved || 0; s.stoneSaved = 0;
  s.fight = { lostHp: false, attacked: false, stoneArmed: false, counted: false, using: null, pending: null, lastHit: null };
  for (const w of s.wheel) w.drop = 0;
  s.lastMobAtk = shownAtk(s, seat);
  s.lastFacedHp = m.hp;
  // Poison on the monster you land on hits it all at once, then clears.
  if (m.poison > 0) { chipHp(s, seat, m.poison); m.poison = 0; }
  // A poison kill on landing ends the spin before anything else happens.
  if (m.hp <= 0) { s.lastFacedHp = 0; stepTops(s); beginSlay(s); return; }
  // Your own Poison hits you all at once, then clears.
  if (s.poison > 0) { const n = s.poison; s.poison = 0; loseHp(s, n); if (s.dead) return; }
  stepTops(s);
  if (is(m, 'glass_asp')) s.poison = (s.poison || 0) + 4;
  raiseAnvil(s);
  // Plague Doctor (anywhere on the wheel): you and every monster gain 1 Poison.
  for (const d of s.wheel) {
    if (!is(d, 'plague_doctor') || d.hp <= 0) continue;
    s.poison = (s.poison || 0) + 1;
    for (const w of s.wheel) if (w.hp > 0) w.poison = (w.poison || 0) + 1;
  }
  // Cursed Scroll: lose 1 HP on every Spin while you hold it.
  for (const h of s.hand.slice()) {
    if (h.id !== 'cursed_scroll' || h.wait) continue;
    loseHp(s, 1);
    if (s.dead) return;
  }
  // Harpy swings as soon as you land on her.
  if (m.hp > 0 && is(m, 'harpy')) { monsterSwings(s, seat); if (!s.dead) straightShot(s, seat); if (s.dead) return; }
  // Mouse: if you have more HP than it, it loses 2 HP and you Flee.
  if (m.hp > 0 && is(m, 'mouse') && s.hp > m.hp) {
    chipHp(s, seat, 2);
    if (m.hp <= 0) slayDown(s, seat); else flee(s);
    return;
  }
  // Berserkers roll on every Spin. The game freezes the Attack of the monster you
  // are fighting, so the one you landed on only shows its roll if you Flee.
  for (const b of s.wheel) {
    if (!MONSTERS[b.id].berserk || quiet(b) || b.hp <= 0) continue;
    const hot = typeof coin === 'function' ? coin() : (coin === undefined ? s.berserkHot : coin);
    const nxt = Math.max(0, (b.atkNext !== undefined ? b.atkNext : b.atk) + (hot ? 4 : -3));
    if (b === m) b.atkNext = nxt; else b.atk = nxt;
  }
  // Cultist: one Blood Pact for each Cultist in the seat you landed on or beside it.
  for (const k of new Set([seat, ...neighborsOf(s, seat).reverse()])) {
    if (is(s.wheel[k], 'cultist') && s.wheel[k].hp > 0) addItem(s, 'blood_pact');
  }
  if (m.hp > 0 && is(m, 'juggernaut')) addItem(s, 'shield');           // Juggernaut hands you a Shield
  if (m.hp > 0 && is(m, 'poison_frog')) s.poison = (s.poison || 0) + 2;
  // Sandbag: if its swing would kill you, it loses 2 Attack and you Flee.
  if (m.hp > 0 && is(m, 'sandbag') && incomingAt(s, seat) >= s.hp) {
    setShownAtk(s, seat, Math.max(0, shownAtk(s, seat) - 2));
    flee(s);
    return;
  }
  if (enemy(s).hp <= 0) { beginSlay(s); return; }
  s.lastFacedHp = m.hp;
  s.lastMobAtk = shownAtk(s, seat);
  syncCopiers(s);
  if (s.saucerDue) {                                                  // Flying Saucer's Block lands now
    const n = s.saucerDue; s.saucerDue = 0;
    gainBlk(s, n);
    if (enemy(s).hp <= 0) { beginSlay(s); return; }
  }
  deadSweep(s);
}
function stepTops(s) { for (const h of s.hand) if (h.id === 'spinning_top' && !h.wait) h.n = (h.n || 0) + 1; }

function legalActions(s) {
  if (s.dead || s.over || s.facing < 0) return [];
  const p = s.fight.pending;
  if (p && p.mark) return markSeats(s, p.id, p.uid).map(i => ({ do: 'mark', seat: i }));
  if (p) return ITEMS[p.id].choose.map(o => ({ do: 'choose', opt: o }));
  const out = [];
  for (const h of s.hand) {
    const def = ITEMS[h.id];
    if (!def || h.wait || def.passive) continue;
    if (def.can && !def.can(s, h)) continue;
    if (def.target && !markSeats(s, h.id, h.uid).length) continue;
    out.push({ do: 'use', uid: h.uid, item: h.id });
  }
  if (s.moves > 0 && s.wheel.length > 1) { out.push({ do: 'move', dir: 1 }); out.push({ do: 'move', dir: -1 }); }
  out.push({ do: 'done' });
  return out;
}

// Seats this item may target: Neighbors (never the one you face), or any seat for `any` items.
function markSeats(s, itemId, uid) {
  const def = ITEMS[itemId];
  const n = s.wheel.length;
  const h = s.hand.find(x => x.uid === uid) || s.hand.find(x => x.id === itemId && !x.wait);
  if (def.any) return s.wheel.map((_, i) => i).filter(i => def.target(s, i, h));
  if (n < 2) return [];
  return neighborsOf(s, s.facing).filter(i => def.target(s, i, h));
}

function apply(s, a) {
  if (a.do === 'use') {
    const h = s.hand.find(x => x.uid === a.uid);
    const def = ITEMS[h.id];
    s.fight.using = h.uid;
    if (def.choose) { s.fight.pending = { id: h.id, uid: h.uid }; return s; }
    if (def.target) { s.fight.pending = { id: h.id, uid: h.uid, mark: true }; return s; }
    s.fight.counted = false;
    def.use(s, h);
    if (!def.own) settle(s);
    afterItem(s, h);
  } else if (a.do === 'choose') {
    const p = s.fight.pending; s.fight.pending = null; s.fight.using = p.uid;
    const h = using(s);
    s.fight.counted = false;
    ITEMS[p.id].pick(s, a.opt, h);
    settle(s);
    afterItem(s, h);
  } else if (a.do === 'mark') {
    const p = s.fight.pending; s.fight.pending = null; s.fight.using = p.uid;
    const h = using(s);
    s.fight.counted = false;
    ITEMS[p.id].onTarget(s, a.seat, h);
    afterItem(s, h);
  } else if (a.do === 'move') {
    const n = s.wheel.length;
    s.facing = ((s.facing + a.dir) % n + n) % n;
    s.moves--;
  } else if (a.do === 'done') {
    resolveDone(s);
  }
  if (s.dead) dropAnvils(s, true);          // You fell: nothing is facing you any more.
  return s;
}

// Things that tick once per item you actually used (a refused click does not count).
function commit(s) {
  s.beads = (s.beads || 1) % BEADS_CYCLE + 1;                        // Abacus
  for (const h of s.hand) {
    if (h.id === 'sai') h.alt = (h.alt || 2) === 4 ? 2 : 4;          // Every Sai flips.
    if (h.id === 'spiked_shield') h.face = (h.face || 'atk') === 'atk' ? 'blk' : 'atk';
  }
  const m = s.facing >= 0 ? enemy(s) : null;
  if (is(m, 'amalgam') && m.hp > 0) {                                 // Amalgam doubles (even if the item cost you your last HP)
    const shown = enemyAtk(s);
    m.hp *= 2;
    setShownAtk(s, s.facing, shown * 2);
  }
  if (is(m, 'scaredcrow') && m.hp > 0) {                              // Scaredcrow: +2 Attack, Flee after the item-use tail
    setShownAtk(s, s.facing, enemyAtk(s) + 2);
    s.fight.scaredcrowFlee = true;
  }
}

function afterItem(s, h) {
  const counted = s.fight.counted;
  s.fight.counted = false;
  if (counted) commit(s);
  if (s.dead || s.facing < 0) return;
  const gone = !s.hand.includes(h) || h.wait;
  if (counted && gone) {
    deadSweep(s);
    if (s.dead || s.facing < 0) return;
    const m = enemy(s);
    if (m.hp > 0 && is(m, 'harpy')) { const at = s.facing; monsterSwings(s, at); if (!s.dead) straightShot(s, at); if (s.dead) return; }   // Harpy swings after every item
    if (m.hp > 0 && is(m, 'bushido')) {                                                  // Bushido swaps HP and Attack
      const shown = enemyAtk(s), hpNow = m.hp;
      m.hp = shown; setShownAtk(s, s.facing, hpNow);
    }
  }
  if (s.dead || s.facing < 0) return;
  if (s.fight.scaredcrowFlee || s.fight.itemFlee) { s.fight.scaredcrowFlee = false; s.fight.itemFlee = false; flee(s); } // one Flee Spin
  if (s.dead || s.facing < 0) return;
  deadSweep(s);
}

// How many times the facing monster swings on Done.
function hitCount(s, i) {
  const m = s.wheel[i];
  if (quiet(m)) return 1;
  if (m.id === 'shambling_mound') return Math.max(0, m.hp);
  return MONSTERS[m.id].hits || 1;
}

// The facing monster swings at you (Done).
function enemyAttacks(s) {
  const at = s.facing, m = enemy(s);
  if (is(m, 'shark')) {                                               // Shark: again and again until you lose HP
    let zeros = 0;
    while (!s.dead && m.hp > 0) {
      if (monsterSwings(s, at) > 0) break;
      if (++zeros >= 5) { m.hp = 0; break; }                          // Five dry swings in a row: it gives up and dies.
    }
    if (!s.dead) straightShot(s, at);
    return;
  }
  const hits = hitCount(s, at);
  for (let i = 0; i < hits && !s.dead; i++) {
    monsterSwings(s, at);
    if (is(m, 'shambling_mound') && m.hp > 0) chipHp(s, at, 1);       // Mound loses 1 HP per swing
    if (s.dead || s.facing < 0 || m.hp <= 0) break;
  }
  if (!s.dead && s.facing >= 0) straightShot(s, at);
}

function resolveDone(s) {
  if (enemy(s).hp <= 0) { beginSlay(s); return; }
  enemyAttacks(s);
  if (s.dead || s.facing < 0) return;
  s.fight.attacked = true;
  beginSlay(s);   // Survived the swing: the monster leaves either way.
}

module.exports = { makeMonster, MON_CARD, ITEM_CARD, HP_MAX, HAND_LIMIT, ITEMS, MONSTERS, SUPPORTED,
                   startFight, legalActions, apply, enemyAtk, monAtk, shownAtk, markSeats, addItem, incomingAt, PENDING, recipeRule };
