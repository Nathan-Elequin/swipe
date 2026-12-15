// One command for the whole check: make fights, play them in the real game on
// several referees at once, then compare with the fast copy.
//
//   node tools/playbot/verify.js <fights> [seed] [focus ids, comma separated] [jobs]
//
// focus: cards to lean on (items and monsters mixed). Leave out or pass "all"
// for an even mix of every card the copy knows.
// Work files go in a temp folder; the last compare report is printed.

'use strict';
const { spawn, spawnSync } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');

const [nArg, seedArg, focusArg, jobsArg] = process.argv.slice(2);
const n = Number(nArg || 24), seed = Number(seedArg || 7), jobs = Math.max(1, Number(jobsArg || 4));
const focus = focusArg && focusArg !== 'all' ? focusArg : '';
const here = __dirname;
const work = process.env.VERIFY_DIR || fs.mkdtempSync(path.join(os.tmpdir(), 'playbot-verify-'));
fs.mkdirSync(work, { recursive: true });
const casesFile = path.join(work, 'cases.json'), realFile = path.join(work, 'real.json');

const g = spawnSync(process.execPath, [path.join(here, 'check.js'), 'gen', String(n), casesFile, String(seed), focus], { encoding: 'utf8' });
if (g.status !== 0) { console.error(g.stdout + g.stderr); process.exit(1); }
const cases = JSON.parse(fs.readFileSync(casesFile, 'utf8')).cases;

const shards = Array.from({ length: Math.min(jobs, cases.length) }, () => []);
cases.forEach((c, i) => shards[i % shards.length].push({ c, i }));
const t0 = Date.now();
let left = shards.length;
const out = new Array(cases.length);
shards.forEach((sh, k) => {
  const inF = path.join(work, `in${k}.json`), outF = path.join(work, `out${k}.json`);
  fs.writeFileSync(inF, JSON.stringify({ cases: sh.map(x => x.c) }));
  if (fs.existsSync(outF)) fs.rmSync(outF);
  const p = spawn(process.execPath, [path.join(here, 'run_referee.js'), inF, outF], { stdio: ['ignore', 'pipe', 'pipe'] });
  let log = '';
  p.stdout.on('data', d => { log += d; });
  p.stderr.on('data', d => { log += d; });
  p.on('close', () => {
    for (const l of log.split(/\r?\n/)) if (/SCRIPT ERROR|Parse Error|no output/.test(l)) console.log(`[referee ${k}] ${l}`);
    if (fs.existsSync(outF)) {
      const got = JSON.parse(fs.readFileSync(outF, 'utf8')).cases;
      got.forEach((rc, j) => { out[sh[j].i] = rc; });
    }
    if (--left === 0) finish();
  });
});

function finish() {
  const missing = out.findIndex(x => !x);
  if (missing >= 0) { console.error(`referee gave no record for fight ${missing}; see ${work}`); process.exit(1); }
  fs.writeFileSync(realFile, JSON.stringify({ cases: out }));
  console.log(`referees done in ${((Date.now() - t0) / 1000).toFixed(0)}s  (${work})`);
  const c = spawnSync(process.execPath, [path.join(here, 'check.js'), 'compare', casesFile, realFile], { encoding: 'utf8' });
  process.stdout.write(c.stdout + c.stderr);
}
