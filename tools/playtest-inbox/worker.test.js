// Run from this folder:  node --test
//
// Sends the worker a sample of the events the game sends today (plus a little
// old-format history), then reads the dashboard summary back and checks every
// number. Nothing here touches the live worker or its database.

import test from "node:test";
import assert from "node:assert/strict";

import worker from "./worker.js";
import { summarizeTelemetry } from "./telemetry-summary.js";
import { summarizeMinutes } from "./play-minutes.js";
import { fakeDb, SAMPLE } from "./sample-events.js";

const TOKEN = "test-token";
const URL_BASE = "https://inbox.test/";

async function call(db, method, query, body) {
  const res = await worker.fetch(
    new Request(URL_BASE + query, {
      method,
      headers: { "X-Swipe-Playtest": TOKEN, "Content-Type": "application/json" },
      body: body ? JSON.stringify(body) : undefined,
    }),
    { PLAYTEST_TOKEN: TOKEN, TIER_DB: db }
  );
  return { status: res.status, data: await res.json() };
}

async function loadedDb() {
  const db = fakeDb();
  let sent = 0;
  for (const batch of SAMPLE) {
    const res = await call(db, "POST", "", batch);
    assert.equal(res.status, 201, JSON.stringify(res.data));
    assert.equal(res.data.stored, batch.events.length);
    sent += batch.events.length;
  }
  assert.equal(db.rows.length, sent);
  // Pretend the sample arrived two days ago, so the unfinished run reads as
  // "stopped playing" rather than "playing right now".
  const then = new Date(Date.now() - 2 * 24 * 60 * 60 * 1000).toISOString();
  for (const row of db.rows) row.received_at = then;
  return db;
}

const byId = (list) => Object.fromEntries(list.map((c) => [c.id, c]));
const pick = (row, keys) => Object.fromEntries(keys.map((k) => [k, row[k]]));

test("the worker counts the events the game sends today", async (t) => {
  const db = await loadedDb();
  const { status, data } = await call(db, "GET", "?view=telemetry");
  assert.equal(status, 200);
  const items = byId(data.items);
  const monsters = byId(data.monsters);

  await t.test("heatmaps are fed", () => {
    assert.ok(data.items.length > 0, "items heatmap is empty");
    assert.ok(data.monsters.length > 0, "monsters heatmap is empty");
    assert.deepEqual(data.dungeons, { win: 3, dead: 2 });
    assert.deepEqual(Object.keys(items).sort(), [
      "da_boot", "grimoire", "healing_potion", "net", "sai", "shield", "throwing_knife",
    ]);
    assert.deepEqual(Object.keys(monsters).sort(), ["dragon", "goblin", "skeleton"]);
  });

  await t.test("take: how often an item was picked when offered", () => {
    const take = ["offered", "taken", "pick_rate"];
    assert.deepEqual(pick(items.healing_potion, take), { offered: 2, taken: 2, pick_rate: 100 });
    assert.deepEqual(pick(items.net, take), { offered: 3, taken: 0, pick_rate: 0 });
    assert.deepEqual(pick(items.da_boot, take), { offered: 2, taken: 0, pick_rate: 0 });
    assert.deepEqual(pick(items.sai, take), { offered: 1, taken: 1, pick_rate: 100 });
    // An item that arrives with its monster is not a choice, so it is never "offered".
    assert.equal(items.shield.offered, 0);
    assert.deepEqual(data.drafts, { offers: 3, picked: 2, passed: 1 });
  });

  await t.test("survive: items", () => {
    const live = ["held", "held_win", "win_rate"];
    assert.deepEqual(pick(items.shield, live), { held: 4, held_win: 3, win_rate: 75 });
    assert.deepEqual(pick(items.healing_potion, live), { held: 2, held_win: 2, win_rate: 100 });
    assert.deepEqual(pick(items.throwing_knife, live), { held: 1, held_win: 1, win_rate: 100 });
    assert.deepEqual(pick(items.sai, live), { held: 1, held_win: 0, win_rate: 0 });
    assert.deepEqual(pick(items.grimoire, live), { held: 1, held_win: 0, win_rate: 0 });
  });

  await t.test("survive: monsters", () => {
    const live = ["seated", "seated_win", "survive_rate"];
    assert.deepEqual(pick(monsters.goblin, live), { seated: 4, seated_win: 3, survive_rate: 75 });
    assert.deepEqual(pick(monsters.skeleton, live), { seated: 1, seated_win: 1, survive_rate: 100 });
    assert.deepEqual(pick(monsters.dragon, live), { seated: 2, seated_win: 1, survive_rate: 50 });
  });

  await t.test("keep: still fed by old-format history only", () => {
    const keep = ["kept_wins", "claimed", "claim_rate"];
    assert.deepEqual(pick(items.shield, keep), { kept_wins: 1, claimed: 1, claim_rate: 100 });
    assert.deepEqual(pick(items.healing_potion, keep), { kept_wins: 1, claimed: 0, claim_rate: 0 });
    // Wins from today's events do not say what was kept, so they must not water the rate down.
    assert.deepEqual(pick(items.throwing_knife, keep), { kept_wins: 0, claimed: 0, claim_rate: null });
  });

  await t.test("ranks carried by old events are kept; new events leave them for the dashboard", () => {
    assert.equal(items.shield.tier, 1);
    assert.equal(monsters.dragon.tier, 3);
    assert.equal(items.sai.tier, 0);
    assert.equal(monsters.skeleton.tier, 0);
  });

  await t.test("run outcomes", () => {
    assert.equal(data.runs.total, 4);
    assert.deepEqual(data.runs.outcomes, { dead: 2, leave: 1, win: 0, stopped: 1 });
    assert.equal(data.runs.in_progress, 0);
    assert.deepEqual(data.runs.tutorial, { win: 1, dead: 0, other: 0 });
    assert.deepEqual(data.runs.by_mode, { adventure: 4 });
  });

  await t.test("where runs end, by dungeon number", () => {
    assert.deepEqual(data.runs.where_end, [
      { n: 1, reached: 4, cleared: 2, dead: 1, leave: 1, win: 0, stopped: 1, clear_rate: 50 },
      { n: 2, reached: 1, cleared: 0, dead: 1, leave: 0, win: 0, stopped: 0, clear_rate: 0 },
    ]);
    assert.deepEqual(data.runs.defeated_by, [
      { id: "dragon", tier: 3, n: 1 },
      { id: "goblin", tier: 1, n: 1 },
    ]);
  });

  await t.test("runs per player and second runs", () => {
    assert.equal(data.players.total, 4);
    assert.equal(data.players.with_run, 2);
    assert.equal(data.players.second_run, 1);
    assert.equal(data.players.second_run_rate, 50);
    assert.equal(data.players.two_sessions, 1);
    assert.deepEqual(data.players.by_runs, [
      { runs: "0", players: 2 },
      { runs: "1", players: 1 },
      { runs: "2", players: 0 },
      { runs: "3", players: 1 },
      { runs: "4", players: 0 },
      { runs: "5+", players: 0 },
    ]);
    assert.deepEqual(data.players.rows[0], {
      anon: "aaaaaa", sessions: 2, minutes: 12, runs: 3, defeats: 1, left: 1, stopped: 1, deepest: 1,
    });
  });

  await t.test("session length", () => {
    assert.equal(data.sessions, 5);
    assert.equal(data.session_length.n, 5);
    assert.equal(data.session_length.median_min, 2);
    assert.equal(data.session_length.mean_min, 6.5);
    assert.deepEqual(data.session_length.buckets, [
      { label: "Under 1 min", n: 2 },
      { label: "1 to 5 min", n: 1 },
      { label: "5 to 15 min", n: 1 },
      { label: "15 to 30 min", n: 1 },
      { label: "30 to 60 min", n: 0 },
      { label: "Over an hour", n: 0 },
    ]);
  });

  await t.test("editor test plays appear only when asked for", async () => {
    assert.equal(monsters.lich, undefined);
    const withTest = (await call(db, "GET", "?view=telemetry&test=1")).data;
    assert.equal(byId(withTest.monsters).lich.seated, 1);
    assert.equal(withTest.runs.total, 5);
    assert.equal(withTest.players.total, 5);
  });
});

test("a flood of automated editor starts does not hide real plays", async () => {
  const db = await loadedDb();
  const before = (await call(db, "GET", "?view=telemetry")).data;
  const beforeTest = (await call(db, "GET", "?view=telemetry&test=1")).data;
  for (let i = 0; i < 5000; i += 1) {
    db.rows.push({
      id: db.rows.length + 1, received_at: new Date().toISOString(), anon_id: "bot" + i, session_id: "bot" + i,
      source: "editor", build: "", is_test: 1, name: "session_start", t_client: 1, payload: "{}",
    });
  }
  const live = (await call(db, "GET", "?view=telemetry")).data;
  assert.deepEqual(live.counts, before.counts);
  assert.equal(live.runs.total, before.runs.total);
  const withTest = (await call(db, "GET", "?view=telemetry&test=1")).data;
  assert.deepEqual(withTest.counts, beforeTest.counts);
  assert.ok(withTest.counts.fight_start > 0);
});

test("a run whose last event is minutes old counts as still being played", () => {
  const at = "2026-12-01T12:00:00.000Z";
  const rows = [
    ["run_start", { mode: "adventure", hp: 6 }],
    ["fight_start", { id: "goblin" }],
  ].map(([name, props], i) => ({
    id: i + 1, received_at: at, anon_id: "p", session_id: "s", is_test: 0, name, t_client: 1000 * i, payload: JSON.stringify(props),
  }));
  const soon = summarizeTelemetry(rows, { now: Date.parse(at) + 5 * 60 * 1000 });
  assert.equal(soon.runs.in_progress, 1);
  assert.equal(soon.runs.total, 0);
  assert.equal(soon.players.with_run, 1);
  const later = summarizeTelemetry(rows, { now: Date.parse(at) + 3 * 60 * 60 * 1000 });
  assert.equal(later.runs.in_progress, 0);
  assert.deepEqual(later.runs.outcomes, { dead: 0, leave: 0, win: 0, stopped: 1 });
});

// Events written as [minute, name, props], all from one player.
function timed(...sessions) {
  return sessions.flatMap((events, s) =>
    events.map(([min, name, props]) => ({
      anon_id: "p", session_id: "s" + s, name, t_client: 1000 + min * 60000, props: props || {},
    }))
  );
}
const enter = (n, more) => ["funnel", { step: "dungeon_enter", n, ...more }];
const dungeonTimes = (m) => m.dungeons.map((d) => [d.n, d.cleared, d.median_min, d.lost, d.lost_median_min]);

test("minutes: dungeons, the soup room between them, and the outing", () => {
  const m = summarizeMinutes(timed([
    [0, "session_start"],
    [2, "run_start", { mode: "campaign", n: 1 }],
    [2, ...enter(1)],
    [4, "fight_start"],
    [6, "dungeon_cleared", { n: 1 }],
    [7, ...enter(2)],
    [10, "fight_start"],
    [13, "run_end", { outcome: "dead", dungeons: 1 }],
    [14, "outing_end", { outcome: "lost" }],
    // Second outing sets out from dungeon 3, then goes home from the soup room.
    [15, "run_start", { mode: "campaign", n: 3 }],
    [15, ...enter(3)],
    [18, "dungeon_cleared", { n: 1 }],
    [20, "run_end", { outcome: "leave", dungeons: 1 }],
  ]));
  assert.deepEqual(dungeonTimes(m), [[1, 1, 4, 0, null], [2, 0, null, 1, 6], [3, 1, 3, 0, null]]);
  assert.deepEqual(m.soup_room, { n: 1, median_min: 1, low_min: 1, high_min: 1 });
  assert.equal(m.outing_defeated.median_min, 11);
  assert.equal(m.outing_home.median_min, 5);
  assert.deepEqual(m.outing, { n: 2, median_min: 8, low_min: 6.5, high_min: 9.5 });
  assert.equal(m.estimated, 0);
});

test("minutes: walking away counts as five minutes at most", () => {
  const m = summarizeMinutes(timed([
    [0, "run_start", { mode: "campaign", n: 1 }],
    [1, "fight_start"],
    [90, "fight_end"],
    [91, "dungeon_cleared", { n: 1 }],
  ]));
  assert.equal(m.dungeon.median_min, 7);
  assert.equal(m.outing_unfinished, 1);
  assert.equal(m.outing.n, 0);
});

test("minutes: an outing resumed after closing the game adds up both sittings", () => {
  const m = summarizeMinutes(timed(
    [[0, "run_start", { mode: "campaign", n: 1 }], [4, "dungeon_cleared", { n: 1 }]],
    [
      [0, "session_start"],
      [1, "funnel", { step: "hub_resume_descent" }],
      [2, ...enter(2)],
      [5, "dungeon_cleared", { n: 2 }],
      [5, "run_end", { outcome: "leave" }],
    ]
  ));
  assert.deepEqual(dungeonTimes(m), [[1, 1, 4, 0, null], [2, 1, 3, 0, null]]);
  assert.deepEqual([m.outing.n, m.outing.median_min, m.outing_unfinished], [1, 8, 0]);
});

test("minutes: taking back the losing move keeps the outing going", () => {
  const m = summarizeMinutes(timed([
    [0, "run_start", { mode: "campaign", n: 1 }],
    [3, "run_end", { outcome: "dead" }],
    [4, "item_used"],
    [5, "dungeon_cleared", { n: 1 }],
    [5, "run_end", { outcome: "leave" }],
  ]));
  assert.deepEqual(dungeonTimes(m), [[1, 1, 5, 0, null]]);
  assert.deepEqual([m.outing_home.n, m.outing_home.median_min, m.outing_defeated.n], [1, 5, 0]);
});

test("minutes: older builds are timed from the first draft, tutorial and endless kept apart", () => {
  const m = summarizeMinutes(timed([
    [0, "session_start"],
    [1, "draft_offered"],
    [9, "run_end", { outcome: "win", tutorial: true }],
    [10, "draft_offered"],
    [14, "dungeon_cleared", { n: 1 }],
    [15, ...enter(4)],
    [17, "run_end", { outcome: "dead" }],
    [18, "funnel", { step: "cabin" }],
    [20, "run_start", { mode: "endless", n: 1 }],
    [22, "dungeon_cleared", { n: 1, endless: true }],
    [22, "run_end", { outcome: "leave" }],
  ]));
  // The next dungeon was the fourth, so the unnumbered one was the third.
  assert.deepEqual(dungeonTimes(m), [[3, 1, 4, 0, null], [4, 0, null, 1, 2]]);
  assert.equal(m.estimated, 1);
  assert.deepEqual([m.outing.n, m.outing.median_min], [1, 7]);
  assert.deepEqual([m.endless_dungeon.median_min, m.endless_outing.median_min], [2, 2]);
});

test("minutes: history that starts partway through a dungeon is not timed", () => {
  const m = summarizeMinutes(timed([[30, "fight_start"], [31, "dungeon_cleared", { n: 2 }], [32, "run_end", { outcome: "leave" }]]));
  assert.deepEqual([m.dungeons, m.outing.n], [[], 0]);
});

test("a run that sets out from dungeon 3 and stops there ended in its first dungeon", () => {
  const rows = timed([[0, "run_start", { mode: "campaign", n: 3 }], [0, ...enter(3)], [1, "fight_start"]])
    .map((r, i) => ({ ...r, id: i + 1, received_at: "2026-12-01T12:00:00.000Z", is_test: 0, payload: JSON.stringify(r.props) }));
  const where = summarizeTelemetry(rows, { now: Date.parse("2026-12-02T12:00:00.000Z") }).runs.where_end;
  assert.deepEqual(where.map((d) => [d.n, d.stopped]), [[1, 1]]);
});

test("an empty database gives an empty but well-formed summary", () => {
  const empty = summarizeTelemetry([], {});
  assert.equal(empty.events, 0);
  assert.deepEqual(empty.items, []);
  assert.deepEqual(empty.runs.where_end, []);
  assert.equal(empty.session_length.median_min, null);
  assert.deepEqual(empty.minutes.dungeons, []);
  assert.equal(empty.minutes.outing.median_min, null);
});
