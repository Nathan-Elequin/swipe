// Runs referee.gd in the real game with a THROWAWAY save folder.
// The game writes its saves under %APPDATA%\Godot\app_userdata\Spinheritance,
// so we point APPDATA at a temp folder for this process only. Your real save
// is never opened.
//
// Usage: node tools/playbot/run_referee.js <cases.json> <out.json>
// Env:   GODOT = path to Godot console exe (optional)

const { spawnSync } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');

// GAME_DIR: run a different copy of the game (e.g. a clean export) instead of this folder.
const repo = process.env.GAME_DIR || path.resolve(__dirname, '..', '..');
const godot = process.env.GODOT ||
  'C:/Users/Natha/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe';
const [inFile, outFile] = process.argv.slice(2);
if (!inFile || !outFile) { console.error('usage: run_referee.js in.json out.json'); process.exit(2); }

const sandbox = fs.mkdtempSync(path.join(os.tmpdir(), 'playbot-save-'));
const env = { ...process.env, APPDATA: sandbox, LOCALAPPDATA: sandbox };
const t0 = Date.now();
const r = spawnSync(godot, ['--headless', '--path', repo, '--script', 'res://tools/playbot/referee.gd',
  '--', path.resolve(inFile), path.resolve(outFile)], { env, encoding: 'utf8', maxBuffer: 1 << 28, timeout: 30 * 60 * 1000 });
const lines = (r.stdout + r.stderr).split(/\r?\n/);
for (const l of lines) if (/REFEREE|SCRIPT ERROR|Parse Error/.test(l)) console.log(l);
console.log(`referee exit=${r.status} in ${((Date.now() - t0) / 1000).toFixed(1)}s (sandbox ${sandbox})`);
fs.rmSync(sandbox, { recursive: true, force: true });
const ok = fs.existsSync(outFile);
if (!ok) console.error("referee produced no output");
process.exit(ok ? 0 : 1);
