// Turns stored playtest events into the numbers the dashboard draws.
// Pure: no database, no network. worker.js feeds it rows; the test feeds it a sample.
//
// Events the game sends today (scripts/main.gd `_telem(` calls):
//   session_start   { web, editor }
//   mode            { step, kind }
//   run_start       { mode: "campaign" | "endless" | "latest", hp, n? }   n is the dungeon the outing starts in
//   funnel          { step, n?, endless?, kind?, walk_in? }   step "dungeon_enter" carries the dungeon number
//   draft_offered   { kind: "challenge" | "starter" | "mill", offered: [card ids] }
//   draft_picked    { id, kind: "item" | "monster", offered: [card ids], slot? }
//   fight_start     { id, hp, atk, player_hp, hand }
//   fight_end       { id, outcome: "win", hp, blk }
//   item_used       { id, phase, hp }
//   carry_portal    { kept, saved, fizzled, expired }
//   dungeon_cleared { n, hp, hand, endless? }
//   run_end         { outcome: "win" | "leave" | "dead", dungeons?, hp, hand?, tutorial?, mode?,
//                     cause?, killer?, fight?, playable_left? }   (the last four on a defeat)
//   run_end         { outcome: "closed", at_boot: true, area, endless }   sent when the game opens
//                     and ends a run the player left by closing the tab mid-dungeon
//   tier_chosen / tier_upgraded / victory_shown / offramp_shown / offramp_action / offramp_sent
//
// The worker also stores each feedback Send as a `feedback` row (see worker.js
// feedbackProps): { kind, milestone?, rating?, answers?: { key: text }, ...top-level
// answer fields }. Only the two buying questions are read from it here (feedbackAnswers).
//
// Older builds sent `draft_trial` { id, tier, taken } and
// `dungeon_end` { outcome, held[], claimed[], monsters[] }. Those are still counted
// so stored history keeps feeding the same bars.
//
// A defeat's `cause` is one of: monster (killer = monster id), poison, item_cost (killer =
// the item whose cost did it), curse (killer = the Curse), bleed, unknown. Builds before it
// was sent only tell us the fight the player was in; those count as "monster" by that fight.
// `playable_left` is how many items in hand could still have been used when they fell.

import { summarizeMinutes } from "./play-minutes.js";

const DAY_MS = 24 * 60 * 60 * 1000;
const STILL_PLAYING_MS = 30 * 60 * 1000;
const MAX_DUNGEON = 60;
const PAIR_MIN = 3; // a pairing seen fewer times than this is left out
const PAIR_MAX = 60;

const KNOWN_CAUSES = new Set(["monster", "poison", "item_cost", "curse", "bleed", "unknown"]);

const RUN_EVENTS = new Set([
  "draft_offered",
  "draft_picked",
  "fight_start",
  "fight_end",
  "item_used",
  "carry_portal",
  "dungeon_cleared",
  "run_end",
]);

const LENGTH_BUCKETS = [
  { label: "Under 1 min", under: 1 },
  { label: "1 to 5 min", under: 5 },
  { label: "5 to 15 min", under: 15 },
  { label: "15 to 30 min", under: 30 },
  { label: "30 to 60 min", under: 60 },
  { label: "Over an hour", under: Infinity },
];

// The two questions Nathan asks strangers. Their field names are not fixed yet, so any
// answer whose key mentions buying or price counts as the first, and any whose key
// mentions why or "over" (as in "why this over others") as the second.
const BUY_KEY = /buy|price|pay/i;
const WHY_KEY = /why|over/i;
const TALLY_MAX_LEN = 24;

function answerText(v) {
  if (v == null) return "";
  if (typeof v === "object") return "";
  return String(v).trim();
}

// Finds the two answers in one feedback row, wherever the game put them.
export function feedbackAnswers(props) {
  const found = { buy: "", why: "" };
  const look = (obj) => {
    if (!obj || typeof obj !== "object" || Array.isArray(obj)) return;
    for (const [key, raw] of Object.entries(obj)) {
      const text = answerText(raw);
      if (!text) continue;
      if (!found.buy && BUY_KEY.test(key)) found.buy = text;
      else if (!found.why && WHY_KEY.test(key) && !BUY_KEY.test(key)) found.why = text;
    }
  };
  look(props && props.answers);
  look(props);
  return found;
}

export function pct(num, den) {
  if (!den) return null;
  return Math.round((1000 * num) / den) / 10;
}

function median(nums) {
  if (!nums.length) return null;
  const s = [...nums].sort((a, b) => a - b);
  const mid = Math.floor(s.length / 2);
  return s.length % 2 ? s[mid] : (s[mid - 1] + s[mid]) / 2;
}

function round1(v) {
  return v == null ? null : Math.round(v * 10) / 10;
}

function cleanId(raw) {
  return String(raw == null ? "" : raw).trim();
}

// One row per card id. `tier` is the rank number (1 to 3) when an event carried it.
// Today's events do not, so it stays 0 and the dashboard looks the rank up itself.
function ensureCard(map, id, tier) {
  const cid = cleanId(id);
  if (!cid) return null;
  if (!map[cid]) {
    map[cid] = {
      id: cid,
      tier: 0,
      offered: 0,
      taken: 0,
      held: 0,
      held_win: 0,
      kept_wins: 0, // wins where the event also listed what was still in the hand
      claimed: 0,
      seated: 0,
      seated_win: 0,
    };
  }
  const t = Number(tier) || 0;
  if (t >= 1 && t <= 3) map[cid].tier = t;
  return map[cid];
}

function eachCard(list, fn) {
  if (!Array.isArray(list)) return;
  for (const raw of list) {
    if (raw && typeof raw === "object") fn(cleanId(raw.id), raw.tier);
    else fn(cleanId(raw), 0);
  }
}

function finishCards(map) {
  const volume = (c) => c.offered + c.held + c.seated;
  return Object.values(map)
    .map((c) => ({
      ...c,
      pick_rate: pct(c.taken, c.offered),
      win_rate: pct(c.held_win, c.held),
      claim_rate: pct(c.claimed, c.kept_wins),
      survive_rate: pct(c.seated_win, c.seated),
    }))
    .sort((a, b) => a.tier - b.tier || volume(b) - volume(a) || a.id.localeCompare(b.id));
}

function parseProps(raw) {
  if (raw && typeof raw === "object") return raw;
  try {
    const out = JSON.parse(raw || "{}");
    return out && typeof out === "object" ? out : {};
  } catch (e) {
    return {};
  }
}

function time(iso) {
  const t = Date.parse(iso || "");
  return Number.isFinite(t) ? t : 0;
}

function newRun(row, started, mode) {
  return {
    anon: row.anon_id,
    started, // true when we saw the run begin; false when history starts partway in
    mode: cleanId(mode),
    last_at: row.received_at,
    cleared: 0,
    entered: 0,
    first: 1, // the dungeon number the run started in
    items: new Set(),
    monsters: new Set(),
    dungeons: [], // { items, monsters, lived }
    offers: [], // { ids: Set, taken }
    fighting: "",
    outcome: "",
    tutorial: false,
    defeated_by: "",
    cause: "",
    playable_left: null,
    closed_tab: false,
  };
}

function closeDungeon(run, lived) {
  run.dungeons.push({ items: run.items, monsters: run.monsters, lived });
  run.items = new Set();
  run.monsters = new Set();
  run.fighting = "";
}

// Replays one player's events in order and cuts them into runs.
function collectRuns(rows) {
  const players = {};
  const runs = [];
  for (const row of rows) {
    const st = players[row.anon_id] || (players[row.anon_id] = { run: null, offer: null });
    const props = row.props;
    const name = row.name;

    if (name === "run_start") {
      if (st.run) runs.push(st.run);
      st.run = newRun(row, true, props.mode);
      st.run.first = Number(props.n) || 1;
      st.offer = null;
      continue;
    }
    const entering = name === "funnel" && props.step === "dungeon_enter";
    if (!entering && !RUN_EVENTS.has(name)) continue;
    if (!st.run) st.run = newRun(row, false, "");
    const run = st.run;
    run.last_at = row.received_at;

    if (entering) {
      // `cleared` counts from where the run started, so this has to as well.
      run.entered = Math.max(run.entered, (Number(props.n) || 0) - run.first + 1);
    } else if (name === "draft_offered") {
      // Only the pick-one-of-two item offer is a real choice. A monster arriving
      // with its item ("starter", "mill") is not counted as an offer.
      if (props.kind === "challenge") {
        const ids = new Set();
        eachCard(props.offered, (id) => id && ids.add(id));
        st.offer = { ids, taken: "" };
        run.offers.push(st.offer);
      } else {
        st.offer = null;
      }
    } else if (name === "draft_picked") {
      const id = cleanId(props.id);
      if (!id) continue;
      if (props.kind === "monster") {
        run.monsters.add(id);
      } else {
        run.items.add(id);
        if (st.offer && !st.offer.taken && st.offer.ids.has(id)) {
          st.offer.taken = id;
          st.offer = null;
        }
      }
    } else if (name === "fight_start") {
      const id = cleanId(props.id);
      if (id) {
        run.monsters.add(id);
        run.fighting = id;
      }
    } else if (name === "item_used") {
      const id = cleanId(props.id);
      if (id) run.items.add(id);
    } else if (name === "dungeon_cleared") {
      run.cleared = Math.max(run.cleared, Number(props.n) || 0);
      closeDungeon(run, true);
    } else if (name === "run_end") {
      const outcome = cleanId(props.outcome);
      if (outcome === "closed") {
        // Sent when the game next opens. Only closes a run we saw still open; a stray one
        // (the run was already counted, or history starts later) is not a run of its own.
        if (!run.started && !run.offers.length && !run.entered && !run.fighting && !run.dungeons.length && !run.items.size && !run.monsters.size) {
          st.run = null;
          continue;
        }
        run.outcome = "stopped";
        run.closed_tab = true;
        runs.push(run);
        st.run = null;
        st.offer = null;
        continue;
      }
      run.outcome = outcome === "win" || outcome === "leave" || outcome === "dead" ? outcome : "other";
      run.tutorial = props.tutorial === true;
      if (!run.mode) run.mode = cleanId(props.mode);
      const told = Number(props.dungeons);
      if (Number.isFinite(told)) run.cleared = Math.max(run.cleared, told);
      if (run.outcome === "dead") {
        const cause = cleanId(props.cause);
        run.cause = KNOWN_CAUSES.has(cause) ? cause : "";
        const killer = cleanId(props.killer);
        if (run.cause === "monster") run.defeated_by = killer || cleanId(props.fight) || run.fighting;
        else if (run.cause === "item_cost" || run.cause === "curse") run.defeated_by = killer;
        else if (run.cause) run.defeated_by = "";
        else {
          run.cause = "monster";
          run.defeated_by = run.fighting;
        }
        const left = Number(props.playable_left);
        run.playable_left = props.playable_left == null || !Number.isFinite(left) ? null : left;
        closeDungeon(run, false);
      } else if (run.outcome === "win") {
        closeDungeon(run, true);
      }
      runs.push(run);
      st.run = null;
      st.offer = null;
    }
  }
  for (const st of Object.values(players)) {
    if (st.run) runs.push(st.run);
  }
  return runs;
}

function summarizeSessions(rows) {
  const sessions = {};
  for (const row of rows) {
    const key = row.anon_id + "|" + row.session_id;
    const at = time(row.received_at);
    const tick = Number(row.t_client) || 0;
    let s = sessions[key];
    if (!s) {
      s = sessions[key] = { anon: row.anon_id, first: at, last: at, tick_min: tick, tick_max: tick };
    }
    if (at && (!s.first || at < s.first)) s.first = at;
    if (at > s.last) s.last = at;
    if (tick && (!s.tick_min || tick < s.tick_min)) s.tick_min = tick;
    if (tick > s.tick_max) s.tick_max = tick;
  }
  const list = Object.values(sessions).map((s) => ({
    anon: s.anon,
    // First recorded action to the last one. The game clock (ms since it opened) is
    // exact per event; the arrival time of each 12-second batch is the fallback.
    minutes: Math.max(s.tick_max - s.tick_min, s.last - s.first, 0) / 60000,
  }));
  const minutes = list.map((s) => s.minutes);
  const buckets = LENGTH_BUCKETS.map((b) => ({ label: b.label, n: 0 }));
  for (const m of minutes) {
    buckets[LENGTH_BUCKETS.findIndex((b) => m < b.under)].n += 1;
  }
  return {
    list,
    length: {
      n: minutes.length,
      median_min: round1(median(minutes)),
      mean_min: minutes.length ? round1(minutes.reduce((a, b) => a + b, 0) / minutes.length) : null,
      buckets,
    },
  };
}

export function summarizeTelemetry(allRows, opts = {}) {
  const includeTest = Boolean(opts.includeTest);
  const now = opts.now == null ? Date.now() : Number(opts.now);
  const rows = [];
  // Feedback copies are not play: they count no player, session or run.
  const feedbackRows = [];
  for (const r of allRows || []) {
    if (!r || (r.is_test && !includeTest)) continue;
    (String(r.name || "") === "feedback" ? feedbackRows : rows).push({
      id: Number(r.id) || 0,
      received_at: r.received_at,
      anon_id: String(r.anon_id || "anon"),
      session_id: String(r.session_id || "session"),
      name: String(r.name || ""),
      t_client: r.t_client,
      props: parseProps(r.payload),
    });
  }
  // Oldest first, so each player's events replay in the order they happened.
  rows.sort((a, b) => a.id - b.id);
  feedbackRows.sort((a, b) => a.id - b.id);

  const counts = {};
  const funnel = {};
  const items = {};
  const monsters = {};
  const playerRows = {};
  let dungeonWin = 0;
  let dungeonDead = 0;

  const player = (anon) =>
    playerRows[anon] ||
    (playerRows[anon] = {
      anon, sessions: 0, minutes: 0, runs: 0, defeats: 0, left: 0, stopped: 0, deepest: 0,
      tutorial_done: false, finished: 0,
    });

  for (const row of rows) {
    const props = row.props;
    counts[row.name] = (counts[row.name] || 0) + 1;
    player(row.anon_id);
    if (row.name === "funnel" || row.name === "mode") {
      const step = String(props.step || props.kind || row.name);
      funnel[step] = (funnel[step] || 0) + 1;
    }
    // Older builds: one event per offered card, and the whole dungeon in one event.
    if (row.name === "draft_trial") {
      const card = ensureCard(items, props.id, props.tier);
      if (card) {
        card.offered += 1;
        if (props.taken) card.taken += 1;
      }
    }
    if (row.name === "dungeon_end") {
      const win = props.outcome === "win";
      if (win) dungeonWin += 1;
      else if (props.outcome === "dead") dungeonDead += 1;
      eachCard(props.held, (id, tier) => {
        const card = ensureCard(items, id, tier);
        if (!card) return;
        card.held += 1;
        if (win) {
          card.held_win += 1;
          card.kept_wins += 1;
        }
      });
      if (win) {
        eachCard(props.claimed, (id, tier) => {
          const card = ensureCard(items, id, tier);
          if (card) card.claimed += 1;
        });
      }
      eachCard(props.monsters, (id, tier) => {
        const card = ensureCard(monsters, id, tier);
        if (!card) return;
        card.seated += 1;
        if (win) card.seated_win += 1;
      });
    }
  }

  // Current builds: rebuild each run from the stream of small events.
  const outcomes = { dead: 0, leave: 0, win: 0, stopped: 0 };
  const byMode = {};
  const depth = {};
  const defeatedBy = {};
  const tutorial = { win: 0, dead: 0, other: 0 };
  let closedTab = 0;
  const monsterRuns = {}; // id -> { met, ended }
  const pairs = {}; // "item|monster" -> { item, monster, n, lived }
  const noOut = { checked: 0, none_left: 0 };
  const drafts = { offers: 0, picked: 0, passed: 0 };
  let inProgress = 0;
  let partial = 0;
  let total = 0;

  const depthRow = (n) =>
    depth[n] || (depth[n] = { n, reached: 0, cleared: 0, dead: 0, leave: 0, win: 0, stopped: 0 });

  for (const run of collectRuns(rows)) {
    if (run.tutorial) {
      const key = run.outcome === "win" || run.outcome === "dead" ? run.outcome : "other";
      tutorial[key] += 1;
      if (run.outcome === "win") player(run.anon).tutorial_done = true;
      continue;
    }
    // History that starts partway through a run and never reaches its end tells us
    // nothing reliable (it is also what an unfinished tutorial looks like).
    if (!run.started && !run.outcome) {
      partial += 1;
      continue;
    }

    for (const offer of run.offers) {
      drafts.offers += 1;
      if (offer.taken) drafts.picked += 1;
      else drafts.passed += 1;
      for (const id of offer.ids) {
        const card = ensureCard(items, id, 0);
        card.offered += 1;
        if (offer.taken === id) card.taken += 1;
      }
    }
    const metThisRun = new Set();
    for (const d of run.dungeons) {
      for (const m of d.monsters) metThisRun.add(m);
      for (const item of d.items) {
        for (const m of d.monsters) {
          const key = item + "|" + m;
          const pr = pairs[key] || (pairs[key] = { item, monster: m, n: 0, lived: 0 });
          pr.n += 1;
          if (d.lived) pr.lived += 1;
        }
      }
      if (d.lived) dungeonWin += 1;
      else dungeonDead += 1;
      for (const id of d.items) {
        const card = ensureCard(items, id, 0);
        card.held += 1;
        if (d.lived) card.held_win += 1;
      }
      for (const id of d.monsters) {
        const card = ensureCard(monsters, id, 0);
        card.seated += 1;
        if (d.lived) card.seated_win += 1;
      }
    }

    const p = player(run.anon);
    p.runs += 1;
    p.deepest = Math.max(p.deepest, run.cleared);
    if (run.mode) byMode[run.mode] = (byMode[run.mode] || 0) + 1;

    let end = run.outcome;
    if (!end || end === "other") {
      if (now - time(run.last_at) < STILL_PLAYING_MS) {
        inProgress += 1;
        continue;
      }
      end = "stopped";
    }
    total += 1;
    outcomes[end] += 1;
    if (run.closed_tab) closedTab += 1;
    if (end !== "stopped") p.finished += 1;
    if (end === "dead") p.defeats += 1;
    else if (end === "leave") p.left += 1;
    else if (end === "stopped") p.stopped += 1;

    // Which dungeon the run ended in (defeat, stopped) or after (left, won).
    const cleared = Math.min(run.cleared, MAX_DUNGEON);
    let endN = Math.max(cleared, 1);
    if (end === "dead") endN = cleared + 1;
    else if (end === "stopped") endN = Math.max(cleared, Math.min(run.entered, MAX_DUNGEON), 1);
    const clearedTo = end === "win" ? endN : cleared;
    for (let n = 1; n <= endN; n += 1) depthRow(n).reached += 1;
    for (let n = 1; n <= clearedTo; n += 1) depthRow(n).cleared += 1;
    depthRow(endN)[end] += 1;

    for (const m of metThisRun) {
      const mr = monsterRuns[m] || (monsterRuns[m] = { met: 0, ended: 0 });
      mr.met += 1;
    }
    if (end === "dead") {
      const cause = run.cause || "monster";
      if (cause === "monster" && run.defeated_by) {
        const mr = monsterRuns[run.defeated_by] || (monsterRuns[run.defeated_by] = { met: 0, ended: 0 });
        mr.ended += 1;
        // A killer the history never saw placed still met the player in this run.
        if (!metThisRun.has(run.defeated_by)) mr.met += 1;
      }
      const key = cause + "|" + (run.defeated_by || "");
      defeatedBy[key] = (defeatedBy[key] || 0) + 1;
      if (run.playable_left != null) {
        noOut.checked += 1;
        if (run.playable_left <= 0) noOut.none_left += 1;
      }
    }
  }

  // Feedback answers to the two buying questions, newest first.
  const answers = [];
  let feedbackSent = 0;
  for (const row of feedbackRows) {
    feedbackSent += 1;
    const got = feedbackAnswers(row.props);
    if (!got.buy && !got.why) continue;
    answers.push({ anon: String(row.anon_id).slice(0, 6), at: row.received_at, buy: got.buy, why: got.why });
  }
  answers.reverse();
  const tally = {};
  for (const a of answers) {
    if (!a.buy || a.buy.length > TALLY_MAX_LEN) continue;
    const k = a.buy.toLowerCase().replace(/[.!]+$/, "");
    tally[k] = (tally[k] || 0) + 1;
  }

  const sessions = summarizeSessions(rows);
  for (const s of sessions.list) {
    const p = player(s.anon);
    p.sessions += 1;
    p.minutes += s.minutes;
  }

  const allPlayers = Object.values(playerRows);
  const runBands = ["0", "1", "2", "3", "4", "5+"].map((runs) => ({ runs, players: 0 }));
  for (const p of allPlayers) runBands[Math.min(p.runs, 5)].players += 1;
  const withRun = allPlayers.filter((p) => p.runs >= 1).length;
  const tutorialDone = allPlayers.filter((p) => p.tutorial_done).length;
  const finishedRun = allPlayers.filter((p) => p.finished >= 1).length;
  const secondRun = allPlayers.filter((p) => p.runs >= 2).length;

  const first = rows.length ? rows[0].received_at : null;
  const last = rows.length ? rows[rows.length - 1].received_at : null;
  const limit = Number(opts.limit) || 0;
  const fetched = (allRows || []).length;

  return {
    counted: includeTest ? "Friends' builds and editor test plays (F5)." : "Friends' builds only. Editor test plays (F5) are hidden.",
    sessions: sessions.list.length,
    events: rows.length,
    counts,
    dungeons: { win: dungeonWin, dead: dungeonDead },
    funnel,
    items: finishCards(items),
    monsters: finishCards(monsters),
    drafts,
    runs: {
      total,
      outcomes,
      in_progress: inProgress,
      cut_off: partial,
      tutorial,
      by_mode: byMode,
      where_end: Object.values(depth)
        .sort((a, b) => a.n - b.n)
        .map((d) => ({ ...d, clear_rate: pct(d.cleared, d.reached) })),
      // One row per thing that ended runs: a monster, an item's cost, a Curse, Poison, or bleed.
      defeated_by: Object.entries(defeatedBy)
        .map(([key, n]) => {
          const bar = key.indexOf("|");
          const cause = key.slice(0, bar);
          const id = key.slice(bar + 1);
          const tier = cause === "monster" ? (monsters[id] && monsters[id].tier) || 0 : 0;
          return { id, cause, tier, n };
        })
        .sort((a, b) => b.n - a.n || a.cause.localeCompare(b.cause) || a.id.localeCompare(b.id)),
      // Runs ended by closing the tab mid-dungeon, as reported the next time the game opened.
      // Also counted in outcomes.stopped.
      closed_tab: closedTab,
      // Defeats where the game said how many items in hand could still be used, and how
      // many of those had none: no item left to try.
      no_out: { ...noOut, rate: pct(noOut.none_left, noOut.checked) },
    },
    // The first screen: how far players get, as player counts.
    first_look: {
      loaded: allPlayers.length,
      tutorial_done: tutorialDone,
      started_run: withRun,
      finished_run: finishedRun,
      second_run: secondRun,
    },
    feedback: {
      sent: feedbackSent,
      answered: answers.length,
      buy_tally: Object.entries(tally)
        .map(([answer, n]) => ({ answer, n }))
        .sort((a, b) => b.n - a.n || a.answer.localeCompare(b.answer)),
      answers: answers.slice(0, 100),
    },
    // Monster against how often it ends a run it appears in. Item survival is items[].win_rate.
    monster_ends: Object.entries(monsterRuns)
      .map(([id, m]) => ({ id, tier: (monsters[id] && monsters[id].tier) || 0, met: m.met, ended: m.ended, end_rate: pct(m.ended, m.met) }))
      .sort((a, b) => b.met - a.met || a.id.localeCompare(b.id)),
    // Item held against monster met in the same dungeon: how often the player lived.
    pairs: Object.values(pairs)
      .filter((p) => p.n >= PAIR_MIN)
      .map((p) => ({ ...p, survive_rate: pct(p.lived, p.n) }))
      .sort((a, b) => a.survive_rate - b.survive_rate || b.n - a.n || (a.item + a.monster).localeCompare(b.item + b.monster))
      .slice(0, PAIR_MAX),
    players: {
      total: allPlayers.length,
      with_run: withRun,
      second_run: secondRun,
      second_run_rate: pct(secondRun, withRun),
      two_sessions: allPlayers.filter((p) => p.sessions >= 2).length,
      by_runs: runBands,
      rows: allPlayers
        .map(({ tutorial_done, finished, ...p }) => ({ ...p, anon: String(p.anon).slice(0, 6), minutes: round1(p.minutes) }))
        .sort((a, b) => b.runs - a.runs || b.minutes - a.minutes || a.anon.localeCompare(b.anon))
        .slice(0, 60),
    },
    session_length: sessions.length,
    minutes: summarizeMinutes(rows),
    window: {
      rows: rows.length,
      limit,
      cut_short: Boolean(limit) && fetched >= limit,
      first_at: first,
      last_at: last,
      days: first && last ? round1((time(last) - time(first)) / DAY_MS) : null,
    },
  };
}
