// Run from this folder:  node --test
//
// Sends the worker a sample of the events the game sends today (plus a little
// old-format history), then reads the dashboard summary back and checks every
// number. Nothing here touches the live worker or its database.

import test from "node:test";
import assert from "node:assert/strict";

import worker from "./worker.js";
import { summarizeTelemetry } from "./telemetry-summary.js";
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

test("an empty database gives an empty but well-formed summary", () => {
  const empty = summarizeTelemetry([], {});
  assert.equal(empty.events, 0);
  assert.deepEqual(empty.items, []);
  assert.deepEqual(empty.runs.where_end, []);
  assert.equal(empty.session_length.median_min, null);
});


// The public board of playtesters: only nickname and progress, only for players with a
// nickname, newest line per player, no token needed to read it.
async function board(db) {
  const res = await worker.fetch(new Request(URL_BASE + "?view=board"), { PLAYTEST_TOKEN: TOKEN, TIER_DB: db });
  return { status: res.status, data: await res.json() };
}

const progress = (nickname, areas, filled, hasCode, extra = {}) => ({
  nickname,
  areas,
  cabinets: ["Verdant Hollow", "Crystal Cavern"].map((area, i) => ({ area, have: filled[i] || 0, of: 5 })),
  has_code: hasCode,
  ...extra,
});

const sendBoard = (db, anon, props, opts = {}) =>
  call(db, "POST", "", {
    kind: "telemetry",
    anon_id: anon,
    session_id: "s-" + anon,
    source: opts.editor ? "editor" : "export",
    is_test: Boolean(opts.editor),
    build: "Web wasm32",
    events: [{ t: 1, name: "board_progress", props }],
  });

test("the board shows only nicknamed players, and only their progress", async () => {
  const db = await loadedDb();
  await sendBoard(db, "anon-pip", progress("Pip", ["Verdant Hollow"], [3], false));
  await sendBoard(db, "anon-pip", progress("Pip", ["Verdant Hollow", "Crystal Cavern"], [5, 1], false, { secret: "x" }));
  await sendBoard(db, "anon-quiet", progress("", ["Verdant Hollow"], [5], false));
  await sendBoard(db, "anon-gone", progress("Gone", ["Verdant Hollow"], [2], false));
  await sendBoard(db, "anon-gone", progress("", ["Verdant Hollow"], [2], false));
  await sendBoard(db, "anon-hero", progress("Hero", ["Verdant Hollow", "Crystal Cavern"], [5, 5], true));
  await sendBoard(db, "anon-nathan", progress("Nathan", ["Verdant Hollow"], [5], true), { editor: true });

  const res = await worker.fetch(new Request(URL_BASE + "?view=board"), { PLAYTEST_TOKEN: TOKEN, TIER_DB: db });
  assert.equal(res.status, 200, "no token needed");
  const { players } = await res.json();
  assert.deepEqual(players.map((p) => p.nickname), ["Hero", "Pip"]);
  assert.deepEqual(players[1], {
    nickname: "Pip",
    areas: ["Verdant Hollow", "Crystal Cavern"],
    cabinets: [
      { area: "Verdant Hollow", have: 5, of: 5 },
      { area: "Crystal Cavern", have: 1, of: 5 },
    ],
    has_code: false,
  });
  assert.equal(players[0].has_code, true);
  const text = JSON.stringify(players);
  assert.ok(!text.includes("anon-"), "no player ids leak");
  assert.ok(!text.includes("secret"), "no other fields leak");
});

test("the board cleans what it is sent", async () => {
  const db = fakeDb();
  await sendBoard(db, "anon-x", {
    nickname: "  A\nvery   long nickname that goes on and on  ",
    areas: ["Verdant Hollow", 7, ""],
    cabinets: [{ area: "Verdant Hollow", have: 500, of: "5" }, null],
    has_code: "yes",
  });
  const { status, data } = await board(db);
  assert.equal(status, 200);
  assert.equal(data.players.length, 1);
  const p = data.players[0];
  assert.ok(p.nickname.length <= 24);
  assert.ok(!p.nickname.includes("\n"));
  assert.deepEqual(p.areas, ["Verdant Hollow", "7"]);
  assert.deepEqual(p.cabinets, [{ area: "Verdant Hollow", have: 99, of: 5 }]);
  assert.equal(p.has_code, false);
});

test("an empty board is an empty list", async () => {
  const { status, data } = await board(fakeDb());
  assert.equal(status, 200);
  assert.deepEqual(data, { players: [] });
});
