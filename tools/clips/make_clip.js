// Fight clip maker (developer only). Replays one recorded fight in the real game
// and saves it as PNG frames, plus an mp4 when ffmpeg is on PATH.
//
// Save safety: the game writes its saves under %APPDATA%\Godot\app_userdata\Spinheritance,
// so this points APPDATA (and LOCALAPPDATA, and XDG_DATA_HOME elsewhere) at a temp folder
// for the Godot process only, exactly like tools/playbot/run_referee.js. Your real save is
// never opened, and the temp folder is deleted afterwards.
//
// Usage:
//   node tools/clips/make_clip.js <fight.json> [--case NAME] [--out DIR] [--fps 30]
//        [--size 1280x720] [--hold 0.6] [--max-frames 1800] [--keep-frames] [--offscreen]
//
// <fight.json> is a fight script: one bot case, a {"cases": [...]} file (pick one with
// --case, else the first), or the draft that from_report.js writes from a playtest report.
// Env: GODOT = path to the Godot exe (optional). GAME_DIR = another copy of the game.

const { spawnSync } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');

const repo = process.env.GAME_DIR || path.resolve(__dirname, '..', '..');
const godot = process.env.GODOT ||
  'C:/Users/Natha/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe';

function usage(msg) {
  if (msg) console.error(msg);
  console.error('usage: node tools/clips/make_clip.js <fight.json> [--case NAME] [--out DIR] [--fps 30] ' +
    '[--size 1280x720] [--hold 0.6] [--max-frames 1800] [--keep-frames] [--offscreen]');
  process.exit(2);
}

const argv = process.argv.slice(2);
const opt = { fps: 30, size: '1280x720', hold: 0.6, maxFrames: 1800, keepFrames: false, offscreen: false };
let inFile = '';
for (let i = 0; i < argv.length; i++) {
  const a = argv[i];
  if (a === '--case') opt.caseName = argv[++i];
  else if (a === '--out') opt.out = argv[++i];
  else if (a === '--fps') opt.fps = parseInt(argv[++i], 10);
  else if (a === '--size') opt.size = argv[++i];
  else if (a === '--hold') opt.hold = parseFloat(argv[++i]);
  else if (a === '--max-frames') opt.maxFrames = parseInt(argv[++i], 10);
  else if (a === '--keep-frames') opt.keepFrames = true;
  else if (a === '--offscreen') opt.offscreen = true;
  else if (a.startsWith('--')) usage('unknown option ' + a);
  else inFile = a;
}
if (!inFile) usage();
if (!/^\d+x\d+$/.test(opt.size)) usage('--size must look like 1280x720');
if (!(opt.fps > 0)) usage('--fps must be a positive number');

// Pick the one fight to replay.
const spec = JSON.parse(fs.readFileSync(inFile, 'utf8'));
let fight = spec;
if (Array.isArray(spec.cases)) {
  if (spec.cases.length === 0) usage('no cases in ' + inFile);
  fight = opt.caseName ? spec.cases.find(c => c.name === opt.caseName) : spec.cases[0];
  if (!fight) usage(`no case named "${opt.caseName}". Cases: ${spec.cases.map(c => c.name).join(', ')}`);
}
if (!Array.isArray(fight.monsters) || fight.monsters.length === 0) usage('the fight has no monsters');
const name = String(fight.name || path.basename(inFile, '.json')).replace(/[^A-Za-z0-9_-]+/g, '-') || 'fight';

const outDir = path.resolve(opt.out || path.join(repo, '_tmp', 'clips'));
fs.mkdirSync(outDir, { recursive: true });
const framesDir = path.join(outDir, name + '-frames');
fs.rmSync(framesDir, { recursive: true, force: true });
fs.mkdirSync(framesDir, { recursive: true });

const sandbox = fs.mkdtempSync(path.join(os.tmpdir(), 'clip-save-'));
const caseFile = path.join(sandbox, 'fight.json');
fs.writeFileSync(caseFile, JSON.stringify(fight));
const env = { ...process.env, APPDATA: sandbox, LOCALAPPDATA: sandbox, XDG_DATA_HOME: sandbox };

// No --headless: Godot draws nothing there. --fixed-fps makes every frame one exact
// step of game time, so the clip plays at true speed however slow the saving is.
const args = ['--path', repo, '--resolution', opt.size, '--fixed-fps', String(opt.fps)];
if (opt.offscreen) args.push('--position', '-4000,-4000');
args.push('--script', 'res://tools/clips/clip_recorder.gd', '--',
  caseFile, framesDir, String(opt.fps), String(opt.hold), String(opt.maxFrames));

const t0 = Date.now();
const r = spawnSync(godot, args, { env, encoding: 'utf8', maxBuffer: 1 << 28, timeout: 20 * 60 * 1000 });
for (const l of ((r.stdout || '') + (r.stderr || '')).split(/\r?\n/)) {
  if (/CLIP|SCRIPT ERROR|Parse Error/.test(l)) console.log(l);
}
if (r.error) console.error('could not start Godot: ' + r.error.message + ' (set GODOT=path to the exe)');
console.log(`recorder exit=${r.status} in ${((Date.now() - t0) / 1000).toFixed(1)}s`);
fs.rmSync(sandbox, { recursive: true, force: true });

const frames = fs.readdirSync(framesDir).filter(f => /^frame_\d+\.png$/.test(f)).length;
if (frames === 0) {
  console.error('no frames were written');
  process.exit(1);
}
console.log(`${frames} frames in ${framesDir}`);

const probe = spawnSync('ffmpeg', ['-version'], { encoding: 'utf8' });
if (probe.error || probe.status !== 0) {
  console.log('ffmpeg is not on PATH: kept the frames, no mp4.');
  process.exit(0);
}
const mp4 = path.join(outDir, name + '.mp4');
const ff = spawnSync('ffmpeg', ['-y', '-loglevel', 'error', '-framerate', String(opt.fps),
  '-i', path.join(framesDir, 'frame_%05d.png'),
  '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-vf', 'scale=trunc(iw/2)*2:trunc(ih/2)*2',
  '-movflags', '+faststart', mp4], { encoding: 'utf8' });
if (ff.status !== 0) {
  console.error('ffmpeg failed: ' + (ff.stderr || '').trim());
  process.exit(1);
}
console.log('clip: ' + mp4);
if (!opt.keepFrames) fs.rmSync(framesDir, { recursive: true, force: true });
