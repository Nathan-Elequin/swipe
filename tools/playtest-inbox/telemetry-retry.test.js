import test from "node:test";
import assert from "node:assert/strict";
import { DatabaseSync } from "node:sqlite";
import worker from "./worker.js";

function database() {
  const db = new DatabaseSync(":memory:");
  return {
    db,
    prepare(sql) {
      const make = (args) => ({
        bind: (...next) => make(next),
        async run() {
          const r = db.prepare(sql).run(...args);
          return { meta: { changes: Number(r.changes), last_row_id: Number(r.lastInsertRowid) } };
        },
        async all() { return { results: db.prepare(sql).all(...args) }; },
        async first() { return db.prepare(sql).get(...args) || null; }
      });
      return make([]);
    },
    async batch(list) {
      db.exec("BEGIN");
      try {
        const out = [];
        for (const s of list) out.push(await s.run());
        db.exec("COMMIT");
        return out;
      } catch (e) {
        db.exec("ROLLBACK");
        throw e;
      }
    }
  };
}

test("retried telemetry is stored once and keeps the original session", async () => {
  const db = database();
  const env = { PLAYTEST_TOKEN: "test-token", TIER_DB: db };
  const send = async (events) => {
    const res = await worker.fetch(new Request("https://example.test/", {
      method: "POST",
      headers: { "X-Swipe-Playtest": "test-token" },
      body: JSON.stringify({ kind: "telemetry", anon_id: "a", session_id: "new", source: "test", is_test: true, build: "new-build", events })
    }), env);
    return { status: res.status, data: await res.json() };
  };
  const first = { t: 1, name: "fight_end", eid: "old:1", session: "old", build: "old-build", props: { detail: "x".repeat(6000) } };
  const second = { t: 2, name: "item_used", eid: "new:1", session: "new", props: { id: "potion" } };
  assert.equal((await send([first, first, second])).data.stored, 2);
  const retry = await send([first, second]);
  assert.equal(retry.status, 201);
  assert.equal(retry.data.stored, 0);
  assert.equal((await send([{ t: 3, name: "run_end", props: {} }])).data.stored, 1);
  const rows = db.db.prepare("SELECT * FROM telemetry_events ORDER BY id").all();
  assert.equal(rows.length, 3);
  assert.equal(rows[0].session_id, "old");
  assert.equal(rows[0].build, "old-build");
  assert.equal(JSON.parse(rows[0].payload).detail.length, 6000);
  assert.equal(rows[2].session_id, "new");
});
