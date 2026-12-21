// Minutes per dungeon and per outing, from the game clock on each event.
// Pure, like telemetry-summary.js, which calls it with rows already oldest first:
//   { anon_id, session_id, name, t_client, props }
//
// `t_client` is milliseconds since the game opened, so times only compare inside one
// session. An outing resumed after closing the game adds up its sessions.
//
// A dungeon runs from entering it to clearing it (or to the defeat). The soup room
// between two dungeons is counted on its own, and belongs to the outing.
// Builds before run_start came back never said when the first dungeon began. There the
// clock starts at the first draft or fight after the game opened or the player was home.

// A longer silence means the player walked away: only this much of it is counted.
export const AWAY_MS = 5 * 60 * 1000;

const OTHER_MODES = new Set(["latest", "classic"]);
const PLAY_EVENTS = new Set(["draft_offered", "draft_picked", "fight_start", "fight_end", "item_used"]);

// Value at `share` of the way through the sorted list (0.5 is the median), in minutes.
function at(list, share) {
  if (!list.length) return null;
  const s = [...list].sort((a, b) => a - b);
  const pos = (s.length - 1) * share;
  const low = Math.floor(pos);
  const ms = s[low] + (s[Math.min(low + 1, s.length - 1)] - s[low]) * (pos - low);
  return Math.round(ms / 6000) / 10;
}

function spread(list) {
  return { n: list.length, median_min: at(list, 0.5), low_min: at(list, 0.25), high_min: at(list, 0.75) };
}

// `whole` is false when history starts partway through the outing.
function newOuting(whole, estimated, endless) {
  return { whole, estimated, endless, ms: 0, dungeon: null, dungeons: [], restMs: 0, rests: [], dead: false, afterMs: 0 };
}

function openDungeon(o, n, estimated) {
  o.dungeon = { n: Number(n) || 0, ms: 0, estimated };
}

function playerOutings(sessions) {
  const done = [];
  let cur = null; // the outing being played
  let parked = null; // left in the soup room when the game was closed
  let home = false; // the next draft or fight starts an outing
  let skip = false; // inside a mode that is not an outing

  const finish = (o, end) => {
    if (!o) return;
    const last = o.dead ? "dead" : end;
    if (o.dungeon && last === "dead") o.dungeons.push({ ...o.dungeon, lived: false });
    // Entering dungeon 4 says the one before it was 3, when that one was never reported.
    for (let i = o.dungeons.length - 1; i >= 0; i -= 1) {
      const next = o.dungeons[i + 1] || (o.dungeon && o.dungeon !== o.dungeons[i] ? o.dungeon : null);
      if (!o.dungeons[i].n && next && next.n > 1) o.dungeons[i].n = next.n - 1;
    }
    done.push({ ...o, end: last });
  };
  const drop = () => {
    finish(cur, "stopped");
    finish(parked, "stopped");
    cur = null;
    parked = null;
  };

  for (const rows of sessions) {
    if (cur) {
      if (cur.dead || cur.dungeon) finish(cur, "stopped");
      else parked = cur;
      cur = null;
    }
    home = false;
    skip = false;
    let prev = 0;
    for (const { name, props, t_client } of rows) {
      const t = Number(t_client) || 0;
      const gap = prev && t > prev ? Math.min(t - prev, AWAY_MS) : 0;
      if (t) prev = t;
      if (cur) {
        if (cur.dead) cur.afterMs += gap;
        else {
          cur.ms += gap;
          if (cur.dungeon) cur.dungeon.ms += gap;
          else cur.restMs += gap;
        }
      }

      if (name === "session_start") {
        home = true;
      } else if (name === "run_start") {
        drop();
        home = false;
        skip = OTHER_MODES.has(props.mode);
        if (!skip) {
          cur = newOuting(true, false, props.mode === "endless");
          openDungeon(cur, props.n, false);
        }
      } else if (name === "outing_end" || (name === "funnel" && props.step === "cabin")) {
        drop();
        home = true;
        skip = false;
      } else if (name === "funnel" && props.step === "hub_resume_descent") {
        if (!cur) cur = parked || newOuting(false, false, false);
        parked = null;
        home = false;
        skip = false;
      } else if (name === "funnel" && props.step === "dungeon_enter") {
        if (!cur || cur.dead) {
          drop();
          cur = newOuting(false, false, false);
        }
        home = false;
        skip = false;
        if (props.endless) cur.endless = true;
        const n = Number(props.n) || 0;
        if (cur.dungeon && (!cur.dungeon.n || cur.dungeon.n === n)) {
          cur.dungeon.n = n; // the outing's own start already opened this one
        } else {
          if (!cur.dungeon && cur.dungeons.length) cur.rests.push(cur.restMs);
          openDungeon(cur, n, false);
        }
        cur.restMs = 0;
      } else if (name === "run_end") {
        if (props.tutorial === true || OTHER_MODES.has(props.mode)) {
          cur = null;
          home = true;
          skip = false;
        } else if (cur && props.outcome === "dead") {
          cur.dead = true; // not final yet: the player may take the last move back
          cur.afterMs = 0;
        } else if (cur) {
          finish(cur, props.outcome === "leave" || props.outcome === "win" ? "home" : "stopped");
          cur = null;
        }
      } else if (name === "dungeon_cleared" || PLAY_EVENTS.has(name)) {
        if (cur && cur.dead) {
          cur.dead = false;
          cur.ms += cur.afterMs;
          if (cur.dungeon) cur.dungeon.ms += cur.afterMs;
        }
        if (!cur && home && !skip && (name === "draft_offered" || name === "fight_start")) {
          drop();
          cur = newOuting(true, true, false);
          openDungeon(cur, 0, true);
          home = false;
        }
        if (name === "dungeon_cleared" && cur && cur.dungeon) {
          if (props.endless) cur.endless = true;
          cur.dungeons.push({ ...cur.dungeon, lived: true });
          cur.dungeon = null;
          cur.restMs = 0;
        }
      }
    }
  }
  drop();
  return done;
}

export function summarizeMinutes(rows) {
  const players = new Map();
  for (const row of rows) {
    if (!players.has(row.anon_id)) players.set(row.anon_id, new Map());
    const sessions = players.get(row.anon_id);
    if (!sessions.has(row.session_id)) sessions.set(row.session_id, []);
    sessions.get(row.session_id).push(row);
  }

  const byDungeon = {};
  const cleared = [];
  const floors = [];
  const rests = [];
  const ends = { home: [], dead: [] };
  const byCleared = {};
  const endless = [];
  let unfinished = 0;
  let estimated = 0;

  for (const sessions of players.values()) {
    for (const o of playerOutings([...sessions.values()])) {
      for (const d of o.dungeons) {
        if (d.ms <= 0) continue;
        if (d.estimated) estimated += 1;
        if (o.endless) {
          if (d.lived) floors.push(d.ms);
          continue;
        }
        const row = byDungeon[d.n] || (byDungeon[d.n] = { won: [], lost: [] });
        (d.lived ? row.won : row.lost).push(d.ms);
        if (d.lived) cleared.push(d.ms);
      }
      if (!o.endless) rests.push(...o.rests);
      if (o.end === "stopped") {
        // An estimated start that never cleared anything may be an unfinished tutorial.
        if (!o.estimated || o.dungeons.length) unfinished += 1;
      } else if (o.whole && o.ms > 0) {
        if (o.endless) {
          endless.push(o.ms);
          continue;
        }
        ends[o.end].push(o.ms);
        const n = o.dungeons.filter((d) => d.lived).length;
        (byCleared[n] || (byCleared[n] = [])).push(o.ms);
      }
    }
  }

  return {
    away_min: AWAY_MS / 60000,
    // n 0 is a dungeon whose number was never reported.
    dungeons: Object.keys(byDungeon)
      .map(Number)
      .sort((a, b) => (a || Infinity) - (b || Infinity))
      .map((n) => ({
        ...spread(byDungeon[n].won),
        n,
        cleared: byDungeon[n].won.length,
        lost: byDungeon[n].lost.length,
        lost_median_min: at(byDungeon[n].lost, 0.5),
      })),
    dungeon: spread(cleared),
    soup_room: spread(rests),
    outing: spread([...ends.home, ...ends.dead]),
    outing_home: spread(ends.home),
    outing_defeated: spread(ends.dead),
    outing_by_cleared: Object.keys(byCleared)
      .map(Number)
      .sort((a, b) => a - b)
      .map((k) => ({ cleared: k, ...spread(byCleared[k]) })),
    outing_unfinished: unfinished,
    endless_dungeon: spread(floors),
    endless_outing: spread(endless),
    estimated,
  };
}
