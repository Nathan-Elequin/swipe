// Turn a playtest report's fight log into a fight script that make_clip.js can replay.
//
// Every note a player sends from inside a fight carries the fight log (the "Log" block in
// the GitHub issue the inbox opens). This reads that log and writes a DRAFT fight:
// the monsters met (in the order they were first faced), where each Spin landed,
// the items used in order, and each "Done". Players do nothing extra.
//
// What the log does not say, and you may need to fill in by hand before recording:
//   - items that were in hand but never used (the draft hand is only the used ones)
//   - starting HP and Moves (the draft uses 6 HP and 4 Moves, the first-dungeon start)
//   - which target or option was picked for items that ask ("mark" / "choose" actions)
//   - Moves left or right ("move" actions)
// The draft lists these under "todo" so they are easy to spot.
//
// Usage:
//   gh issue view 123 --json body -q .body > report.md
//   node tools/clips/from_report.js report.md fight.json [--name NAME]
//   node tools/clips/make_clip.js fight.json
// The input may be the whole issue body or just the log text.

const fs = require('fs');
const path = require('path');

const repo = path.resolve(__dirname, '..', '..');

function readCatalog() {
  const cat = JSON.parse(fs.readFileSync(path.join(repo, 'data', 'catalog.json'), 'utf8'));
  const byName = (rows) => {
    const m = new Map();
    for (const r of rows || []) if (r && r.name && r.id) m.set(String(r.name).trim().toLowerCase(), r);
    return m;
  };
  return { items: byName(cat.items), monsters: byName(cat.monsters), player: cat.player || {} };
}

// The log block of an issue body, or the whole text when there is no block.
function logLines(text) {
  const m = text.match(/###\s*Log\s*\r?\n```[^\n]*\r?\n([\s\S]*?)\r?\n```/);
  const body = m ? m[1] : text;
  return body.split(/\r?\n/).map(l => l.trim()).filter(Boolean);
}

function draft(lines, cat, name) {
  const monsters = [];   // wheel order = order first faced
  const alive = [];      // names still on the wheel, wheel order
  const faces = [];
  const items = [];
  const actions = [];
  const todo = [];
  const lower = (s) => s.toLowerCase();
  for (const line of lines) {
    let m;
    if ((m = line.match(/^Spin (.+)$/)) && line !== 'Spin') {
      const key = lower(m[1].trim());
      const row = cat.monsters.get(key);
      if (!row) { todo.push(`unknown monster "${m[1]}": add its id by hand`); continue; }
      let idx = alive.indexOf(key);
      if (idx < 0) {
        monsters.push(row.id);
        alive.push(key);
        idx = alive.length - 1;
      }
      faces.push(idx);
      continue;
    }
    if ((m = line.match(/^Defeated (.+)$/))) {
      const idx = alive.indexOf(lower(m[1].trim()));
      if (idx >= 0) alive.splice(idx, 1);
      continue;
    }
    if (line === 'You Done') { actions.push({ do: 'done' }); continue; }
    if (/^Used .+ - (choose|pick)/.test(line) || /^Used pick/.test(line)) {
      todo.push(`after action ${actions.length}: the item asked for a choice or target ("${line}")`);
      continue;
    }
    const item = cat.items.get(lower(line));
    if (item) {
      // An item with Keep stays in hand after use, so one copy covers every use.
      const keeps = /\bkeep\b/i.test(String(item.ability || ''));
      const used = actions.filter(a => a.do === 'use' && a.item === item.id).length;
      const have = items.filter(i => i === item.id).length;
      if (have === 0 || (!keeps && have <= used)) items.push(item.id);
      actions.push({ do: 'use', item: item.id });
    }
  }
  if (monsters.length === 0) todo.push('no "Spin <monster>" lines found: is this a fight log?');
  todo.push('hand: only the items used are listed; add the rest of the hand if it matters');
  todo.push('hp and moves: set from the report if the fight was not at the start of a dungeon');
  if (monsters.length > 6) todo.push('more than 6 monsters: only the first 6 fit the wheel');
  return {
    name,
    hp: Number(cat.player.hp_start) || 6,
    moves: 4,
    items,
    monsters: monsters.slice(0, 6),
    faces: faces.length ? faces : [0],
    actions,
    todo,
  };
}

function main() {
  const argv = process.argv.slice(2);
  let name = '';
  const files = [];
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === '--name') name = argv[++i];
    else files.push(argv[i]);
  }
  if (files.length < 2) {
    console.error('usage: node tools/clips/from_report.js <report.md|log.txt> <fight.json> [--name NAME]');
    process.exit(2);
  }
  const [inFile, outFile] = files;
  const text = fs.readFileSync(inFile, 'utf8');
  const fight = draft(logLines(text), readCatalog(), name || path.basename(inFile).replace(/\.[^.]+$/, ''));
  fs.writeFileSync(outFile, JSON.stringify(fight, null, 2) + '\n');
  console.log(`wrote ${outFile}: ${fight.monsters.length} monsters, ${fight.items.length} items, ${fight.actions.length} actions`);
  for (const t of fight.todo) console.log('todo: ' + t);
}

if (require.main === module) main();
module.exports = { logLines, draft, readCatalog };
