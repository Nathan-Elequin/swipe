// Run from this folder:  node --test matchups.test.js
import test from "node:test";
import assert from "node:assert/strict";

import worker from "./worker.js";
import {
  bradleyTerryRatings,
  buildCommunity,
  insertMatchups,
  insertMatchupBoard,
  communityView,
  pickOutcome,
} from "./matchups.js";

const TOKEN = "test-token";
const URL_BASE = "https://inbox.test/";

function fakeMatchupDb() {
  const picks = [];
  const boards = [];
  let pickId = 0;
  let boardId = 0;

  const statement = (sql, args) => ({
    bind: (...next) => statement(sql, next),
    async run() {
      if (/^\s*CREATE /i.test(sql)) return { meta: {} };
      if (/^\s*ALTER TABLE matchup_picks ADD COLUMN close/i.test(sql)) return { meta: {} };
      if (/INSERT INTO matchup_picks/i.test(sql)) {
        const [
          received_at, session, round, kind, card_group, winner, loser, mode, ms,
          source, build, player, is_test, close = 0,
        ] = args;
        const existing = picks.find((p) => p.session === session && p.round === round);
        if (existing && /ON CONFLICT/i.test(sql)) {
          Object.assign(existing, {
            received_at, session, round, kind, card_group, winner, loser, mode, ms,
            source, build, player, is_test, close: close ? 1 : 0,
          });
          return { meta: { changes: 1, last_row_id: existing.id } };
        }
        if (existing) throw new Error("UNIQUE constraint failed: matchup_picks.session, round");
        pickId += 1;
        picks.push({
          id: pickId, received_at, session, round, kind, card_group, winner, loser,
          mode, ms, source, build, player, is_test, close: close ? 1 : 0,
        });
        return { meta: { last_row_id: pickId, changes: 1 } };
      }
      if (/INSERT INTO matchup_boards/i.test(sql)) {
        const [
          received_at, session, kind, card_tier, seeded, rows_json, source, build, player, is_test,
        ] = args;
        const existing = boards.find((b) => b.session === session);
        if (existing && /ON CONFLICT/i.test(sql)) {
          Object.assign(existing, {
            received_at, session, kind, card_tier, seeded, rows_json, source, build, player, is_test,
          });
          return { meta: { changes: 1, last_row_id: existing.id } };
        }
        if (existing) throw new Error("UNIQUE constraint failed: matchup_boards.session");
        boardId += 1;
        boards.push({
          id: boardId, received_at, session, kind, card_tier, seeded, rows_json,
          source, build, player, is_test,
        });
        return { meta: { last_row_id: boardId, changes: 1 } };
      }
      throw new Error("fake db: unexpected statement: " + sql.slice(0, 120));
    },
    async all() {
      if (/PRAGMA table_info\(matchup_picks\)/i.test(sql)) {
        return {
          results: [
            { name: "id" }, { name: "received_at" }, { name: "session" }, { name: "round" },
            { name: "kind" }, { name: "card_group" }, { name: "winner" }, { name: "loser" },
            { name: "mode" }, { name: "ms" }, { name: "source" }, { name: "build" },
            { name: "player" }, { name: "is_test" }, { name: "close" },
          ],
        };
      }
      if (/FROM matchup_picks\s+WHERE kind = \? AND card_group = \? AND is_test = 0/i.test(sql)) {
        const [kind, group] = args;
        return {
          results: picks
            .filter((p) => p.kind === kind && p.card_group === group && !p.is_test)
            .sort((a, b) => a.id - b.id)
            .map((p) => ({
              winner: p.winner,
              loser: p.loser,
              close: p.close ? 1 : 0,
            })),
        };
      }
      if (/COUNT\(\*\) AS n FROM matchup_picks WHERE is_test = 0/i.test(sql)) {
        return { results: [{ n: picks.filter((p) => !p.is_test).length }] };
      }
      if (/FROM matchup_boards WHERE is_test = 0/i.test(sql)) {
        return {
          results: boards
            .filter((b) => !b.is_test)
            .sort((a, b) => b.id - a.id)
            .slice(0, 100)
            .map(({ id, received_at, session, kind, card_tier, source, build, player, is_test }) => ({
              id, received_at, session, kind, card_tier, source, build, player, is_test,
            })),
        };
      }
      throw new Error("fake db: unexpected query: " + sql.slice(0, 120));
    },
  });

  return {
    picks,
    boards,
    prepare: (sql) => statement(sql, []),
    batch: async (list) => Promise.all(list.map((s) => s.run())),
  };
}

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

test("bradley-terry ranks a clear favorite higher", () => {
  const ratings = bradleyTerryRatings([
    { winner: "a", loser: "b" },
    { winner: "a", loser: "b" },
    { winner: "a", loser: "c" },
    { winner: "b", loser: "c" },
  ]);
  assert.ok(ratings.a > ratings.b);
  assert.ok(ratings.b > ratings.c);
});


test("close win outcome is 0.75 and moves ratings less than a normal win", () => {
  assert.equal(pickOutcome({}), 1.0);
  assert.equal(pickOutcome({ close: true }), 0.75);
  assert.equal(pickOutcome({ close: 0 }), 1.0);
  const normal = bradleyTerryRatings([{ winner: "a", loser: "b" }]);
  const close = bradleyTerryRatings([{ winner: "a", loser: "b", close: true }]);
  assert.ok(normal.a > close.a, "close win should boost winner less");
  assert.ok(Math.abs(normal.a - normal.b) > Math.abs(close.a - close.b));
});

test("old picks without close still fit; close keeps integer win counts", () => {
  const community = buildCommunity("item", 1, [
    { winner: "net", loser: "shield" },
    { winner: "shield", loser: "da_boot", close: 1 },
  ]);
  assert.equal(community.total_picks, 2);
  assert.equal(community.cards.net.wins, 1);
  assert.equal(community.cards.shield.wins, 1);
  assert.equal(community.cards.shield.games, 2);
  assert.ok(Number.isInteger(community.cards.net.wins));
  assert.ok(Number.isInteger(community.cards.shield.games));
});

test("community shape matches the contract", () => {
  const community = buildCommunity("item", 1, [
    { winner: "net", loser: "shield" },
    { winner: "shield", loser: "da_boot" },
    { winner: "net", loser: "da_boot" },
  ]);
  assert.equal(community.kind, "item");
  assert.equal(community.group, 1);
  assert.equal(community.total_picks, 3);
  assert.ok(community.cards.net.wins >= 1);
  assert.ok(community.cards.net.games >= 1);
  assert.ok(typeof community.cards.net.rating === "number");
  assert.deepEqual(community.pairs["da_boot|net"], [0, 1]);
  assert.deepEqual(community.pairs["da_boot|shield"], [0, 1]);
  assert.deepEqual(community.pairs["net|shield"], [1, 0]);
});

test("empty community when no picks", () => {
  assert.deepEqual(buildCommunity("item", 1, []), {});
});

test("POST matchups stores picks and GET returns community", async () => {
  const db = fakeMatchupDb();
  const post = await call(db, "POST", "", {
    kind: "matchups",
    source: "export",
    build: "Web wasm32",
    player: "anon-1",
    picks: [
      { winner: "net", loser: "shield", kind: "item", group: 1, mode: "quick", round: 1, ms: 900, session: "s1" },
      { winner: "net", loser: "da_boot", kind: "item", group: 1, mode: "quick", round: 2, ms: 800, session: "s1" },
      { winner: "shield", loser: "da_boot", kind: "item", group: 1, mode: "quick", round: 3, ms: 700, session: "s1" },
    ],
  });
  assert.equal(post.status, 201, JSON.stringify(post.data));
  assert.equal(post.data.ok, true);
  assert.equal(post.data.stored, 3);
  assert.equal(db.picks.length, 3);

  const get = await call(db, "GET", "?view=matchups&card_kind=item&card_tier=1");
  assert.equal(get.status, 200);
  assert.equal(get.data.matchup_api, true, "community GET stamps matchup_api");
  assert.equal(get.data.kind, "item");
  assert.equal(get.data.group, 1);
  assert.equal(get.data.total_picks, 3);
  assert.ok(get.data.cards.net.rating > get.data.cards.da_boot.rating);

  const dash = await call(db, "GET", "?view=matchups");
  assert.equal(dash.status, 200);
  assert.equal(dash.data.matchup_api, true, "dashboard GET stamps matchup_api");
});


test("POST accepts close flag; omitted close stays a normal win", async () => {
  const db = fakeMatchupDb();
  const post = await call(db, "POST", "", {
    kind: "matchups",
    source: "export",
    picks: [
      {
        winner: "net",
        loser: "shield",
        kind: "item",
        group: 1,
        mode: "quick",
        round: 1,
        ms: 400,
        session: "close-s",
        close: true,
      },
      {
        winner: "shield",
        loser: "da_boot",
        kind: "item",
        group: 1,
        mode: "quick",
        round: 2,
        ms: 400,
        session: "close-s",
      },
    ],
  });
  assert.equal(post.status, 201, JSON.stringify(post.data));
  assert.equal(db.picks.length, 2);
  assert.equal(db.picks[0].close, 1);
  assert.equal(db.picks[1].close || 0, 0);
  const get = await call(db, "GET", "?view=matchups&card_kind=item&card_tier=1");
  assert.equal(get.status, 200);
  assert.equal(get.data.total_picks, 2);
  assert.ok(Number.isInteger(get.data.cards.net.wins));
});

test("editor/test picks are excluded from community", async () => {
  const db = fakeMatchupDb();
  await call(db, "POST", "", {
    kind: "matchups",
    source: "editor",
    is_test: true,
    picks: [
      { winner: "goblin", loser: "skeleton", kind: "monster", group: 1, mode: "quick", round: 1, ms: 1, session: "ed" },
    ],
  });
  const get = await call(db, "GET", "?view=matchups&card_kind=monster&card_tier=1");
  assert.equal(get.status, 200);
  // Empty community still carries the capability marker ({} alone is ambiguous).
  assert.deepEqual(get.data, { matchup_api: true });
});

test("same session+round upserts instead of duplicating", async () => {
  const db = fakeMatchupDb();
  const body = {
    kind: "matchups",
    source: "export",
    picks: [
      { winner: "net", loser: "shield", kind: "item", group: 1, mode: "quick", round: 1, ms: 100, session: "same" },
    ],
  };
  await call(db, "POST", "", body);
  body.picks[0].winner = "shield";
  body.picks[0].loser = "net";
  const again = await call(db, "POST", "", body);
  assert.equal(again.status, 201);
  assert.equal(db.picks.length, 1);
  assert.equal(db.picks[0].winner, "shield");
  assert.equal(db.picks[0].loser, "net");
});

test("matchup_board upserts by session", async () => {
  const db = fakeMatchupDb();
  const rows = { S: ["net"], A: ["shield"], B: [], C: [], D: [], F: ["da_boot"] };
  const first = await call(db, "POST", "", {
    kind: "matchup_board",
    source: "export",
    build: "Web",
    player: "p",
    session: "board-1",
    card_kind: "item",
    card_tier: 1,
    seeded: { S: [], A: ["net"], B: ["shield"], C: [], D: [], F: ["da_boot"] },
    rows,
  });
  assert.equal(first.status, 201, JSON.stringify(first.data));
  assert.equal(first.data.ok, true);
  assert.equal(db.boards.length, 1);

  const updatedRows = { S: ["shield"], A: ["net"], B: [], C: [], D: [], F: ["da_boot"] };
  const second = await call(db, "POST", "", {
    kind: "matchup_board",
    source: "export",
    session: "board-1",
    card_kind: "item",
    card_tier: 1,
    seeded: rows,
    rows: updatedRows,
  });
  assert.equal(second.status, 201);
  assert.equal(db.boards.length, 1);
  assert.deepEqual(JSON.parse(db.boards[0].rows_json), updatedRows);
});

test("rejects oversized pick batches and bad fields", async () => {
  const db = fakeMatchupDb();
  const tooMany = await call(db, "POST", "", {
    kind: "matchups",
    source: "export",
    picks: Array.from({ length: 41 }, (_, i) => ({
      winner: "a", loser: "b", kind: "item", group: 1, mode: "quick", round: i + 1, ms: 1, session: "x",
    })),
  });
  assert.equal(tooMany.status, 400);
  assert.equal(tooMany.data.error, "batch");

  const atCap = await call(db, "POST", "", {
    kind: "matchups",
    source: "export",
    picks: Array.from({ length: 40 }, (_, i) => ({
      winner: "a", loser: "b", kind: "item", group: 1, mode: "quick", round: i + 1, ms: 1, session: `cap-${i}`,
    })),
  });
  assert.equal(atCap.status, 201, JSON.stringify(atCap.data));
  assert.equal(atCap.data.stored, 40);

  const bad = await call(db, "POST", "", {
    kind: "matchups",
    source: "export",
    picks: [{ winner: "a", loser: "a", kind: "item", group: 1, mode: "quick", round: 1, ms: 1, session: "x" }],
  });
  assert.equal(bad.status, 400);
  assert.equal(bad.data.error, "pick");
});

test("reserved API kinds never become GitHub Issues", async () => {
  const db = fakeMatchupDb();
  let githubHits = 0;
  const env = {
    PLAYTEST_TOKEN: TOKEN,
    TIER_DB: db,
    GITHUB_TOKEN: "ghs_test",
    GITHUB_REPO: "Nathan-Elequin/swipe",
  };
  const origFetch = globalThis.fetch;
  globalThis.fetch = async () => {
    githubHits += 1;
    return new Response(JSON.stringify({ number: 99, html_url: "https://x/99" }), { status: 201 });
  };
  try {
    // Reserved matchup kinds must 400 from their handlers (or the fallthrough guard)
    // and never call GitHub — even when the payload is invalid.
    const empty = await worker.fetch(
      new Request(URL_BASE, {
        method: "POST",
        headers: { "X-Swipe-Playtest": TOKEN, "Content-Type": "application/json" },
        body: JSON.stringify({ kind: "matchups", source: "export", picks: [] }),
      }),
      env
    );
    assert.equal(empty.status, 400);
    assert.equal((await empty.json()).error, "picks");
    assert.equal(githubHits, 0);

    const boardBad = await worker.fetch(
      new Request(URL_BASE, {
        method: "POST",
        headers: { "X-Swipe-Playtest": TOKEN, "Content-Type": "application/json" },
        body: JSON.stringify({ kind: "matchup_board", source: "export", session: "" }),
      }),
      env
    );
    assert.equal(boardBad.status, 400);
    assert.equal(githubHits, 0);
  } finally {
    globalThis.fetch = origFetch;
  }
});

test("dashboard aggregate lists only live cohorts", async () => {
  const db = fakeMatchupDb();
  await insertMatchups({ TIER_DB: db }, {
    source: "export",
    picks: [
      { winner: "net", loser: "shield", kind: "item", group: 1, mode: "full", round: 1, ms: 1, session: "d1" },
    ],
  });
  await insertMatchups({ TIER_DB: db }, {
    source: "editor",
    picks: [
      { winner: "dragon", loser: "lich", kind: "monster", group: 3, mode: "full", round: 1, ms: 1, session: "t1" },
    ],
  });
  const dash = await call(db, "GET", "?view=matchups");
  assert.equal(dash.status, 200);
  assert.equal(dash.data.total_picks, 1);
  assert.equal(dash.data.cohorts.length, 1);
  assert.equal(dash.data.cohorts[0].kind, "item");
});

test("direct insert helpers validate board kind/tier", async () => {
  const db = fakeMatchupDb();
  const bad = await insertMatchupBoard({ TIER_DB: db }, {
    session: "s",
    card_kind: "weapon",
    card_tier: 1,
    rows: { S: [], A: [], B: [], C: [], D: [], F: [] },
  });
  assert.equal(bad.error, "card_kind");

  const empty = await communityView({ TIER_DB: db }, "item", 2);
  assert.deepEqual(empty, {});
});
