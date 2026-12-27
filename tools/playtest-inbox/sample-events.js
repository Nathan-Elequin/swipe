// A sample of the events the game sends today, plus a little old-format history,
// and a stand-in for the Cloudflare database. Used by worker.test.js.
// The expected numbers for this sample are spelled out in that test.

// Stand-in for the Cloudflare database: just enough for the telemetry statements.
export function fakeDb() {
  const rows = [];
  const feedback = [];
  const statement = (sql, args) => ({
    bind: (...next) => statement(sql, next),
    async run() {
      if (/^\s*CREATE /i.test(sql)) return { meta: {} };
      if (/INSERT INTO telemetry_events/i.test(sql)) {
        const [received_at, anon_id, session_id, source, build, is_test, name, t_client, payload] = args;
        rows.push({ id: rows.length + 1, received_at, anon_id, session_id, source, build, is_test, name, t_client, payload });
        return { meta: { last_row_id: rows.length } };
      }
      if (/INSERT INTO feedback_submissions/i.test(sql)) {
        const [received_at, kind, source, build, is_test, payload, telemetry_id] = args;
        feedback.push({ id: feedback.length + 1, received_at, kind, source, build, is_test, payload, telemetry_id });
        return { meta: { last_row_id: feedback.length } };
      }
      if (/UPDATE feedback_submissions/i.test(sql)) {
        const row = feedback.find(r => r.id === args[2]);
        if (row) { row.github_issue = args[0]; row.github_error = args[1]; }
        return { meta: {} };
      }
      throw new Error("fake db: unexpected statement: " + sql);
    },
    async all() {
      if (/FROM feedback_submissions/i.test(sql)) {
        return { results: feedback.filter(r => !/WHERE is_test = 0/.test(sql) || !r.is_test).slice().reverse() };
      }
      if (/FROM telemetry_events WHERE name = 'feedback'/i.test(sql)) {
        return { results: rows.filter(r => r.name === "feedback" && (!/AND is_test = 0/.test(sql) || !r.is_test)) };
      }
      const b = /WHERE name = \? AND is_test = 0 ORDER BY id DESC LIMIT (\d+)/i.exec(sql);
      if (b) {
        const wanted = rows.filter((r) => r.name === args[0] && !r.is_test);
        return { results: wanted.reverse().slice(0, Number(b[1])) };
      }
      const m = /FROM telemetry_events WHERE (.+) ORDER BY id DESC LIMIT (\d+)/i.exec(sql);
      if (!m) throw new Error("fake db: unexpected query: " + sql);
      const keep = {
        "is_test = 0": (r) => !r.is_test,
        "NOT (is_test = 1 AND name = 'session_start')": (r) => !(r.is_test && r.name === "session_start"),
      }[m[1]];
      if (!keep) throw new Error("fake db: unexpected filter: " + m[1]);
      return { results: rows.filter(keep).reverse().slice(0, Number(m[2])) };
    },
  });
  return {
    rows,
    feedback,
    prepare: (sql) => statement(sql, []),
    batch: async (list) => Promise.all(list.map((s) => s.run())),
  };
}

// One play session, sent the way the game sends it: batches of at most 25 events.
function session(anon, id, endMs, events, opts = {}) {
  const step = events.length > 1 ? (endMs - 1000) / (events.length - 1) : 0;
  const stamped = events.map(([name, props], i) => ({ t: Math.round(1000 + i * step), name, props: props || {} }));
  const batches = [];
  for (let i = 0; i < stamped.length; i += 25) {
    batches.push({
      kind: "telemetry",
      anon_id: anon,
      session_id: id,
      source: opts.editor ? "editor" : "export",
      is_test: Boolean(opts.editor),
      build: "Web wasm32",
      events: stamped.slice(i, i + 25),
    });
  }
  return batches;
}

const pack = (monster, item) => [
  ["draft_offered", { kind: "starter", offered: [monster, item] }],
  ["draft_picked", { id: monster, kind: "monster", offered: [monster, item], slot: "n" }],
  ["draft_picked", { id: item, kind: "item", offered: [monster, item] }],
];
const fight = (monster, won = true) => [
  ["fight_start", { id: monster, hp: 3, atk: 2, player_hp: 6, hand: 3 }],
  ...(won ? [["fight_end", { id: monster, outcome: "win", hp: 5, blk: 0 }]] : []),
];
const runStart = [
  ["mode", { step: "adventure", kind: "adventure" }],
  ["run_start", { mode: "adventure", hp: 6 }],
];

export const SAMPLE = [
  // Player A, first sitting (10 minutes): a run that dies in dungeon 2,
  // then a second run that clears dungeon 1 and leaves.
  ...session("aaaaaa-player", "a-1", 601000, [
    ["session_start", { web: true, editor: false }],
    ["funnel", { step: "hub_new_game" }],
    ...runStart,
    ...pack("goblin", "shield"),
    ...pack("skeleton", "throwing_knife"),
    ["fight_start", { id: "goblin", hp: 3, atk: 2, player_hp: 6, hand: 2 }],
    ["item_used", { id: "shield", phase: "fighting", hp: 6 }],
    ["fight_end", { id: "goblin", outcome: "win", hp: 6, blk: 1 }],
    ["draft_offered", { kind: "challenge", offered: ["healing_potion", "net"] }],
    ["draft_picked", { id: "healing_potion", kind: "item", offered: ["healing_potion", "net"] }],
    ...fight("skeleton"),
    ["dungeon_cleared", { n: 1, hp: 5, hand: 3 }],
    ["carry_portal", { kept: 3, saved: 0, fizzled: 0, expired: 0 }],
    ["draft_offered", { kind: "challenge", offered: ["net", "da_boot"] }], // rerolled
    ["draft_offered", { kind: "challenge", offered: ["sai", "da_boot"] }],
    ["draft_picked", { id: "sai", kind: "item", offered: ["sai", "da_boot"] }],
    ["funnel", { step: "dungeon_enter", n: 2 }],
    ["draft_offered", { kind: "mill", offered: ["dragon", "grimoire"] }],
    ["draft_picked", { id: "dragon", kind: "monster", offered: ["dragon", "grimoire"], slot: "s" }],
    ["draft_picked", { id: "grimoire", kind: "item", offered: ["dragon", "grimoire"] }],
    ["fight_start", { id: "dragon", hp: 9, atk: 4, player_hp: 5, hand: 4 }],
    ["item_used", { id: "sai", phase: "fighting", hp: 2 }],
    ["run_end", { outcome: "dead", dungeons: 1, hp: 0, hand: 3, tutorial: false }],
    ["funnel", { step: "cabin", kind: "dead", walk_in: true }],
    ...runStart,
    ...pack("goblin", "shield"),
    ...fight("goblin"),
    ["dungeon_cleared", { n: 1, hp: 6, hand: 1 }],
    ["run_end", { outcome: "leave", dungeons: 1, hp: 6, hand: 1 }],
  ]),
  // Player A comes back later (2 minutes), starts a third run and closes the game mid-fight.
  ...session("aaaaaa-player", "a-2", 121000, [
    ["session_start", { web: true, editor: false }],
    ...runStart,
    ...pack("skeleton", "throwing_knife"),
    ...fight("skeleton", false),
  ]),
  // Player B (20 minutes): the tutorial, then one run that dies in dungeon 1.
  ...session("bbbbbb-player", "b-1", 1201000, [
    ["session_start", { web: true, editor: false }],
    ["draft_picked", { id: "goblin", kind: "monster", offered: ["goblin", "shield"], slot: "n" }],
    ["draft_offered", { kind: "challenge", offered: ["net", "da_boot"] }],
    ["draft_picked", { id: "net", kind: "item", offered: ["net", "da_boot"] }],
    ...fight("goblin"),
    ["run_end", { outcome: "win", tutorial: true, hp: 6 }],
    ...runStart,
    ...pack("goblin", "shield"),
    ...fight("goblin", false),
    ["run_end", { outcome: "dead", dungeons: 0, hp: 0, hand: 1, tutorial: false }],
  ]),
  // Player C opens the game and does nothing.
  ...session("cccccc-player", "c-1", 1000, [["session_start", { web: true, editor: false }]]),
  // An editor test play (F5): hidden unless the dashboard asks for it.
  ...session(
    "dddddd-editor",
    "d-1",
    61000,
    [
      ["session_start", { web: false, editor: true }],
      ...runStart,
      ...pack("lich", "napalm"),
      ...fight("lich", false),
      ["run_end", { outcome: "dead", dungeons: 0, hp: 0, hand: 1, tutorial: false }],
    ],
    { editor: true }
  ),
  // Stored history from an older build (half a minute).
  ...session("eeeeee-player", "e-1", 31000, [
    ["draft_trial", { id: "healing_potion", tier: 1, taken: true }],
    ["draft_trial", { id: "net", tier: 1, taken: false }],
    [
      "dungeon_end",
      {
        outcome: "win",
        held: [{ id: "healing_potion", tier: 1 }, { id: "shield", tier: 1 }],
        claimed: [{ id: "shield", tier: 1 }],
        monsters: [{ id: "goblin", tier: 1 }, { id: "dragon", tier: 3 }],
      },
    ],
  ]),
];
