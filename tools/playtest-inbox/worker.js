import { DASHBOARDS } from "./dashboards.js";
import { summarizeTelemetry } from "./telemetry-summary.js";
import { BOARD_EVENT, BOARD_ROWS, buildBoard } from "./board.js";
import { saveFullFeedback, listFeedback, feedbackPage } from "./feedback-store.js";
import {
  insertMatchups,
  insertMatchupBoard,
  communityView,
  matchupsDashboard,
} from "./matchups.js";

const CORS_HEADERS = {
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers": "content-type, x-swipe-playtest, user-agent",
};

const LETTER_SCORE = { S: 5, A: 4, B: 3, C: 2, D: 1, F: 0 };
const LETTERS = ["S", "A", "B", "C", "D", "F"];

function cors(request) {
  const origin = request.headers.get("Origin") || "*";
  return {
    ...CORS_HEADERS,
    "Access-Control-Allow-Origin": origin === "null" ? "*" : origin,
    Vary: "Origin",
  };
}

function json(data, status, request) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json", ...cors(request) },
  });
}

function clip(s, n) {
  const t = String(s || "").trim();
  if (t.length <= n) return t;
  return t.slice(0, n - 1) + "…";
}

function authorized(request, env) {
  const url = new URL(request.url);
  const token =
    request.headers.get("x-swipe-playtest") || url.searchParams.get("k") || "";
  return (Boolean(env.PLAYTEST_TOKEN) && token === env.PLAYTEST_TOKEN) ||
    (Boolean(env.FEEDBACK_ADMIN_TOKEN) && token === env.FEEDBACK_ADMIN_TOKEN);
}

function issueTitle(payload) {
  const name = String(payload.card_name || "").trim();
  const kind = String(payload.kind || "").trim();
  if (kind === "ranks") return "[playtest] tier list";
  if (name) return clip(`[playtest] ${name}`, 80);
  const note = String(payload.note || "").trim().split("\n")[0];
  if (note) return clip(`[playtest] ${note}`, 80);
  return "[playtest] general";
}

// Answers that are not free text. The game's clipboard fallback prints the same list.
const PLAYER_FIELDS = [
  ["nickname", "nickname"],
  ["email", "email"],
  ["contact", "reach me at"],
  ["victory_code", "victory code"],
  ["rating", "fun (1-5)"],
  ["buy_price", "would buy at"],
  ["tell_friend", "tell a friend"],
  ["why_this_over_others", "pick this over others because"],
];

function playerLines(payload) {
  const out = [];
  for (const [key, label] of PLAYER_FIELDS) {
    const raw = payload[key];
    if (raw === undefined || raw === null) continue;
    const v = clip(String(raw), 1000);
    if (!v || (key === "rating" && v === "0")) continue;
    out.push(`- **${label}:** ${v}`);
  }
  return out;
}

function issueBody(payload) {
  const lines = [];
  const cardId = String(payload.card_id || "").trim();
  const cardName = String(payload.card_name || "").trim();
  if (cardId || cardName) {
    lines.push(`**card:** ${cardName} (\`${cardId}\`)`);
  }
  const preset = String(payload.preset || "").trim();
  if (preset) lines.push(`**preset:** ${preset}`);
  const when = String(payload.when || "").trim();
  if (when) lines.push(`**when:** ${when}`);
  const build = String(payload.build || "").trim();
  if (build) lines.push(`**build:** ${build}`);
  const note = String(payload.note || "").trim();
  if (note) {
    lines.push("");
    lines.push(note);
  }
  const player = playerLines(payload);
  if (player.length) {
    lines.push("");
    lines.push("### Player");
    lines.push(...player);
  }
  const fightLog = String(payload.log || "").trim();
  if (fightLog) {
    lines.push("");
    lines.push("### Log");
    lines.push("```");
    lines.push(clip(fightLog, 60000));
    lines.push("```");
  }
  if (payload.ranks && typeof payload.ranks === "object") {
    lines.push("");
    lines.push("### Ranking");
    lines.push("```json");
    lines.push(JSON.stringify(payload.ranks, null, 2).slice(0, 60000));
    lines.push("```");
  }
  if (lines.length === 0) lines.push("(empty)");
  return lines.join("\n");
}

function asRanks(payload) {
  if (payload && typeof payload.ranks === "object" && payload.ranks) {
    return payload.ranks;
  }
  return payload && typeof payload === "object" ? payload : {};
}

function parsePlacements(ranks) {
  const kind = String(ranks.kind || "").trim();
  const cardTier = Number(ranks.card_tier || 0);
  const rows = ranks.rows && typeof ranks.rows === "object" ? ranks.rows : {};
  const out = [];
  const seen = {};
  for (const letter of LETTERS) {
    const ids = rows[letter];
    if (!Array.isArray(ids)) continue;
    for (const raw of ids) {
      const cardId = String(raw || "").trim();
      if (!cardId || seen[cardId]) continue;
      seen[cardId] = true;
      out.push({ card_id: cardId, letter, score: LETTER_SCORE[letter] });
    }
  }
  return { kind, cardTier, buckets: ranks.buckets || [], placements: out };
}

async function insertList(env, payload, extras) {
  if (!env.TIER_DB) {
    throw new Error("no-d1");
  }
  const ranks = asRanks(payload);
  const parsed = parsePlacements(ranks);
  if (parsed.kind !== "item" && parsed.kind !== "monster") {
    return { error: "kind" };
  }
  if (parsed.cardTier < 1 || parsed.cardTier > 3) {
    return { error: "card_tier" };
  }
  const source = String(extras.source || payload.source || "").trim() || "unknown";
  const isTest =
    extras.is_test === true ||
    extras.is_test === 1 ||
    payload.is_test === true ||
    source === "editor";
  const received = new Date().toISOString();
  const info = await env.TIER_DB.prepare(
    `INSERT INTO lists (received_at, kind, card_tier, buckets, source, build, preset, when_client, is_test, discarded, note, github_issue)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 0, ?, ?)`
  )
    .bind(
      received,
      parsed.kind,
      parsed.cardTier,
      JSON.stringify(parsed.buckets),
      source,
      String(payload.build || "").slice(0, 120),
      String(payload.preset || "").slice(0, 80),
      String(payload.when || "").slice(0, 40),
      isTest ? 1 : 0,
      String(extras.note || payload.note || "").slice(0, 240),
      extras.github_issue || null
    )
    .run();
  const listId = info.meta.last_row_id;
  if (parsed.placements.length > 0) {
    const stmt = env.TIER_DB.prepare(
      "INSERT INTO ranks (list_id, card_id, letter, score) VALUES (?, ?, ?, ?)"
    );
    const batch = parsed.placements.map((p) =>
      stmt.bind(listId, p.card_id, p.letter, p.score)
    );
    await env.TIER_DB.batch(batch);
  }
  return {
    ok: true,
    list_id: listId,
    placed: parsed.placements.length,
    is_test: isTest,
  };
}

function median(nums) {
  if (!nums.length) return null;
  const s = [...nums].sort((a, b) => a - b);
  const mid = Math.floor(s.length / 2);
  if (s.length % 2) return s[mid];
  return (s[mid - 1] + s[mid]) / 2;
}

async function summary(env) {
  const lists = await env.TIER_DB.prepare(
    `SELECT id, received_at, kind, card_tier, buckets, source, build, preset, when_client, is_test, discarded, note, github_issue
     FROM lists ORDER BY id DESC LIMIT 200`
  ).all();
  const ranks = await env.TIER_DB.prepare(
    `SELECT r.list_id, r.card_id, r.letter, r.score, l.kind, l.card_tier, l.is_test, l.discarded
     FROM ranks r JOIN lists l ON l.id = r.list_id`
  ).all();
  const cards = {};
  for (const row of ranks.results || []) {
    if (row.is_test || row.discarded) continue;
    const key = `${row.kind}|${row.card_tier}|${row.card_id}`;
    if (!cards[key]) {
      cards[key] = {
        card_id: row.card_id,
        kind: row.kind,
        card_tier: row.card_tier,
        n: 0,
        scores: [],
        hist: { S: 0, A: 0, B: 0, C: 0, D: 0, F: 0 },
      };
    }
    const c = cards[key];
    c.n += 1;
    c.scores.push(row.score);
    if (c.hist[row.letter] != null) c.hist[row.letter] += 1;
  }
  const cardRows = Object.values(cards).map((c) => {
    const sum = c.scores.reduce((a, b) => a + b, 0);
    return {
      card_id: c.card_id,
      kind: c.kind,
      card_tier: c.card_tier,
      n: c.n,
      mean: c.n ? Math.round((sum / c.n) * 100) / 100 : null,
      median: median(c.scores),
      hist: c.hist,
    };
  });
  cardRows.sort((a, b) => {
    if (a.kind !== b.kind) return a.kind.localeCompare(b.kind);
    if (a.card_tier !== b.card_tier) return a.card_tier - b.card_tier;
    const am = a.mean == null ? -1 : a.mean;
    const bm = b.mean == null ? -1 : b.mean;
    if (bm !== am) return bm - am;
    return a.card_id.localeCompare(b.card_id);
  });
  return {
    score_map: LETTER_SCORE,
    counted: "live lists only (not test, not discarded)",
    lists: lists.results || [],
    cards: cardRows,
  };
}

async function ensureTelemetry(env) {
  await env.TIER_DB.prepare(
    "CREATE TABLE IF NOT EXISTS telemetry_events (id INTEGER PRIMARY KEY AUTOINCREMENT, received_at TEXT NOT NULL, anon_id TEXT NOT NULL, session_id TEXT NOT NULL, source TEXT, build TEXT, is_test INTEGER NOT NULL DEFAULT 0, name TEXT NOT NULL, t_client INTEGER, payload TEXT)"
  ).run();
  await env.TIER_DB.prepare(
    "CREATE INDEX IF NOT EXISTS telemetry_name ON telemetry_events (name, is_test, received_at)"
  ).run();
  await env.TIER_DB.prepare(
    "CREATE INDEX IF NOT EXISTS telemetry_anon ON telemetry_events (anon_id, received_at)"
  ).run();
}

function clipPayload(raw) {
  const s = typeof raw === "string" ? raw : JSON.stringify(raw || {});
  if (s.length <= 8000) return clip(s, 8000);
  return JSON.stringify({ truncated: true, n: s.length });
}

async function insertTelemetry(env, payload) {
  if (!env.TIER_DB) return { error: "no-d1" };
  await ensureTelemetry(env);
  const events = Array.isArray(payload.events) ? payload.events : [];
  if (events.length === 0) return { error: "events" };
  const received = new Date().toISOString();
  const anon = clip(payload.anon_id, 80) || "anon";
  const session = clip(payload.session_id, 80) || "session";
  const source = clip(payload.source, 40) || "unknown";
  const build = clip(payload.build, 120);
  const isTest =
    payload.is_test === true ||
    payload.is_test === 1 ||
    source === "editor";
  if (events.slice(0, 40).some(ev => ev && typeof ev === "object" && ev.eid)) {
    await env.TIER_DB.prepare("CREATE TABLE IF NOT EXISTS telemetry_event_ids (event_id TEXT PRIMARY KEY)").run();
    const rows = [];
    const seen = new Set();
    for (const ev of events.slice(0, 40)) {
      if (!ev || typeof ev !== "object") continue;
      const name = clip(ev.name, 64);
      if (!name) continue;
      const eid = clip(ev.eid, 120);
      if (eid && seen.has(eid)) continue;
      if (eid) seen.add(eid);
      rows.push({
        eid,
        session: clip(ev.session, 80) || session,
        build: ev.build ? clip(ev.build, 120) : build,
        name,
        t: Number(ev.t) || 0,
        payload: clipPayload(ev.props || {})
      });
    }
    if (!rows.length) return { error: "events" };
    const packed = JSON.stringify(rows);
    const insert = env.TIER_DB.prepare(
      "INSERT INTO telemetry_events (received_at, anon_id, session_id, source, build, is_test, name, t_client, payload) " +
      "SELECT ?, ?, json_extract(j.value, '$.session'), ?, json_extract(j.value, '$.build'), ?, json_extract(j.value, '$.name'), json_extract(j.value, '$.t'), json_extract(j.value, '$.payload') " +
      "FROM json_each(?) AS j WHERE json_extract(j.value, '$.eid') = '' OR NOT EXISTS " +
      "(SELECT 1 FROM telemetry_event_ids d WHERE d.event_id = json_extract(j.value, '$.eid')) ORDER BY j.key"
    ).bind(received, anon, source, isTest ? 1 : 0, packed);
    const mark = env.TIER_DB.prepare(
      "INSERT OR IGNORE INTO telemetry_event_ids (event_id) SELECT json_extract(value, '$.eid') FROM json_each(?) WHERE json_extract(value, '$.eid') != ''"
    ).bind(packed);
    const results = await env.TIER_DB.batch([insert, mark]);
    const stored = Number(results?.[0]?.meta?.changes ?? rows.length);
    return { ok: true, stored, is_test: isTest };
  }
  const stmt = env.TIER_DB.prepare(
    `INSERT INTO telemetry_events (received_at, anon_id, session_id, source, build, is_test, name, t_client, payload)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`
  );
  const batch = [];
  for (const ev of events.slice(0, 40)) {
    if (!ev || typeof ev !== "object") continue;
    const name = clip(ev.name, 64);
    if (!name) continue;
    batch.push(
      stmt.bind(
        received,
        anon,
        session,
        source,
        build,
        isTest ? 1 : 0,
        name,
        Number(ev.t) || 0,
        clipPayload(ev.props || {})
      )
    );
  }
  if (batch.length === 0) return { error: "events" };
  await env.TIER_DB.batch(batch);
  return { ok: true, stored: batch.length, is_test: isTest };
}

// The dashboard reads the newest events only. One long run is a few hundred
// events, so the default is roughly the last twenty runs. The dashboard can ask
// for more with ?rows=; the cap keeps one load inside the worker's time budget.
// The filter runs in the database, before the limit: self-tests once stored thousands
// of editor "session_start" rows in a row, and filtering afterwards left nothing real.
// So editor rows are skipped unless asked for, and an editor start on its own never counts.
const TELEMETRY_ROWS_DEFAULT = 4000;
const TELEMETRY_ROWS_MAX = 20000;

async function telemetrySummary(env, includeTest, wanted) {
  await ensureTelemetry(env);
  const limit = Math.max(
    100,
    Math.min(TELEMETRY_ROWS_MAX, Math.floor(Number(wanted)) || TELEMETRY_ROWS_DEFAULT)
  );
  const keep = includeTest
    ? "NOT (is_test = 1 AND name = 'session_start')"
    : "is_test = 0";
  const rows = await env.TIER_DB.prepare(
    `SELECT id, received_at, anon_id, session_id, source, is_test, name, t_client, payload
     FROM telemetry_events WHERE ${keep} ORDER BY id DESC LIMIT ${limit}`
  ).all();
  return summarizeTelemetry(rows.results || [], { includeTest, limit });
}

// What of a feedback Send is kept for the dashboard: its kind, goal, rating, and the
// typed answers, each cut to a readable length so the stored JSON stays whole. The
// GitHub Issue still gets everything.
const ANSWER_CAP = 600;
const ANSWER_KEY = /buy|price|pay|why|over/i;

export function feedbackProps(payload) {
  const out = { kind: clip(payload.kind || payload.type, 40) || "note" };
  if (payload.milestone != null) out.milestone = clip(payload.milestone, 40);
  if (payload.rating != null && typeof payload.rating !== "object") out.rating = clip(payload.rating, 40);
  const answers = {};
  if (payload.answers && typeof payload.answers === "object" && !Array.isArray(payload.answers)) {
    for (const [k, v] of Object.entries(payload.answers).slice(0, 12)) {
      if (v == null || typeof v === "object") continue;
      answers[clip(k, 60)] = clip(v, ANSWER_CAP);
    }
  }
  out.answers = answers;
  // The buying questions may also arrive as top-level fields.
  for (const [k, v] of Object.entries(payload)) {
    if (k === "answers" || v == null || typeof v === "object") continue;
    if (ANSWER_KEY.test(k)) out[clip(k, 60)] = clip(v, ANSWER_CAP);
  }
  return out;
}

// Keeps a copy of a feedback Send in the events table, so the dashboard can read the
// answers. Never stops the Send: a database hiccup only loses the copy.
async function storeFeedback(env, payload, feedbackId = null) {
  if (!env.TIER_DB) return;
  try {
    await ensureTelemetry(env);
    const source = clip(payload.source, 40) || "unknown";
    const isTest = payload.is_test === true || payload.is_test === 1 || source === "editor";
    await env.TIER_DB.prepare(
      `INSERT INTO telemetry_events (received_at, anon_id, session_id, source, build, is_test, name, t_client, payload)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`
    )
      .bind(
        new Date().toISOString(),
        clip(payload.anon_id, 80) || "anon",
        "feedback",
        source,
        clip(payload.build, 120),
        isTest ? 1 : 0,
        "feedback",
        0,
        JSON.stringify(feedbackId !== null ? { ...feedbackProps(payload), feedback_id: feedbackId } : feedbackProps(payload))
      )
      .run();
  } catch (e) {
    // Keep going: the GitHub Issue is the record that matters.
  }
}

// The public board of playtesters. Reads only the game's "board_progress" events and
// hands back nickname and progress for players who set a nickname. No token needed:
// nothing in it is private, and the board page is public.
async function playtesterBoard(env) {
  await ensureTelemetry(env);
  const rows = await env.TIER_DB.prepare(
    `SELECT anon_id, payload FROM telemetry_events
     WHERE name = ? AND is_test = 0 ORDER BY id DESC LIMIT ${BOARD_ROWS}`
  )
    .bind(BOARD_EVENT)
    .all();
  return buildBoard(rows.results || []);
}

async function setDiscard(env, listId, discarded) {
  const id = Number(listId);
  if (!id) return { error: "list_id" };
  await env.TIER_DB.prepare(
    "UPDATE lists SET discarded = ?, discarded_at = ? WHERE id = ?"
  )
    .bind(discarded ? 1 : 0, discarded ? new Date().toISOString() : null, id)
    .run();
  return { ok: true, list_id: id, discarded: Boolean(discarded) };
}

async function openGithubIssue(payload, env) {
  const res = await fetch(`https://api.github.com/repos/${env.GITHUB_REPO}/issues`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${env.GITHUB_TOKEN}`,
      Accept: "application/vnd.github+json",
      "User-Agent": "swipe-playtest-inbox",
      "X-GitHub-Api-Version": "2022-11-28",
    },
    body: JSON.stringify({
      title: issueTitle(payload),
      body: issueBody(payload),
      labels: ["playtest"],
    }),
  });
  const text = await res.text();
  if (!res.ok) {
    return { error: "github", status: res.status, detail: clip(text, 500) };
  }
  let issue = {};
  try {
    issue = JSON.parse(text);
  } catch (e) {
    issue = {};
  }
  return { ok: true, number: issue.number || 0, html_url: issue.html_url || "" };
}

export default {
  async fetch(request, env, ctx) {
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: cors(request) });
    }
    const url = new URL(request.url);
    const view = url.searchParams.get("view") || "";
    if (request.method === "GET" && url.pathname.startsWith("/dashboard/")) {
      const name = url.pathname.slice("/dashboard/".length);
      if (!Object.prototype.hasOwnProperty.call(DASHBOARDS, name)) return json({ error: "not found" }, 404, request);
      const type = name.endsWith(".html") ? "text/html" : name.endsWith(".json") ? "application/json" : "application/javascript";
      return new Response(DASHBOARDS[name], { headers: { "Content-Type": type + "; charset=utf-8", "Cache-Control": "no-store", "Referrer-Policy": "no-referrer" } });
    }
    if (request.method === "GET" && url.pathname === "/feedback") {
      return feedbackPage();
    }
    // Full feedback can contain contact details. The game's shared token cannot read it.
    if (request.method === "GET" && view === "feedback") {
      const auth = request.headers.get("Authorization") || "";
      if (!env.FEEDBACK_ADMIN_TOKEN || auth !== "Bearer " + env.FEEDBACK_ADMIN_TOKEN) {
        return json({ error: "unauthorized" }, 401, request);
      }
      if (!env.TIER_DB) return json({ error: "no-d1" }, 500, request);
      await ensureTelemetry(env);
      const out = json(await listFeedback(env, url.searchParams.get("test") === "1"), 200, request);
      out.headers.set("Cache-Control", "no-store");
      return out;
    }
    if (request.method === "GET" && view === "board") {
      if (!env.TIER_DB) return json({ error: "no-d1" }, 500, request);
      return json(await playtesterBoard(env), 200, request);
    }
    if (!authorized(request, env)) {
      return json({ error: "unauthorized" }, 401, request);
    }

    if (request.method === "GET") {
      if (!env.TIER_DB) return json({ error: "no-d1" }, 500, request);
      if (view === "tier" || view === "summary") {
        return json(await summary(env), 200, request);
      }
      if (view === "telemetry") {
        const includeTest = url.searchParams.get("test") === "1";
        const wanted = url.searchParams.get("rows");
        return json(await telemetrySummary(env, includeTest, wanted), 200, request);
      }
      if (view === "matchups") {
        const cardKind = url.searchParams.get("card_kind") || "";
        const cardTier = url.searchParams.get("card_tier") || "";
        // Without filters: private aggregate dashboard (all live cohorts).
        // Always stamp matchup_api so clients can tell a real matchups Worker
        // from an older build (or an empty {} community) before they POST.
        if (!cardKind && !cardTier) {
          const dash = await matchupsDashboard(env);
          if (dash && dash.error) return json(dash, 400, request);
          return json({ matchup_api: true, ...dash }, 200, request);
        }
        const community = await communityView(env, cardKind, cardTier);
        if (community.error) return json(community, 400, request);
        return json({ matchup_api: true, ...community }, 200, request);
      }
      return json({ error: "view" }, 400, request);
    }

    if (request.method !== "POST") {
      return json({ error: "method" }, 405, request);
    }

    let payload = {};
    try {
      const text = await request.text();
      payload = text ? JSON.parse(text) : {};
    } catch (e) {
      return json({ error: "json" }, 400, request);
    }

    const kind = String(payload.kind || "").trim();

    if (kind === "telemetry") {
      try {
        const result = await insertTelemetry(env, payload);
        if (result.error) return json(result, 400, request);
        return json(result, 201, request);
      } catch (e) {
        return json({ error: "d1", detail: clip(String(e && e.message), 200) }, 500, request);
      }
    }

    if (kind === "ranks" || kind === "tier_import") {
      try {
        const extras = {
          source: payload.source,
          is_test: kind === "tier_import" ? payload.is_test !== false : payload.is_test,
          note: payload.note,
          github_issue: payload.github_issue || null,
        };
        const result = await insertList(env, payload, extras);
        if (result.error) return json(result, 400, request);
        return json(result, 201, request);
      } catch (e) {
        return json({ error: "d1", detail: clip(String(e && e.message), 200) }, 500, request);
      }
    }

    if (kind === "matchups") {
      try {
        const result = await insertMatchups(env, payload);
        if (result.error) return json(result, 400, request);
        return json(result, 201, request);
      } catch (e) {
        return json({ error: "d1", detail: clip(String(e && e.message), 200) }, 500, request);
      }
    }

    if (kind === "matchup_board") {
      try {
        const result = await insertMatchupBoard(env, payload);
        if (result.error) return json(result, 400, request);
        return json(result, 201, request);
      } catch (e) {
        return json({ error: "d1", detail: clip(String(e && e.message), 200) }, 500, request);
      }
    }

    if (kind === "tier_discard") {
      if (!env.TIER_DB) return json({ error: "no-d1" }, 500, request);
      const result = await setDiscard(env, payload.list_id, payload.discarded !== false);
      if (result.error) return json(result, 400, request);
      return json(result, 200, request);
    }

    // Reserved API kinds must never fall through into GitHub Issues / feedback.
    // If a handler above is missing or returns early without answering, reject here.
    const RESERVED_KINDS = new Set([
      "telemetry",
      "ranks",
      "tier_import",
      "tier_discard",
      "matchups",
      "matchup_board",
    ]);
    if (RESERVED_KINDS.has(kind)) {
      return json({ error: "kind", detail: "unhandled reserved kind" }, 400, request);
    }

    if (!payload || typeof payload !== "object" || Array.isArray(payload)) {
      return json({ error: "json" }, 400, request);
    }
    if (new TextEncoder().encode(JSON.stringify(payload)).length > 500000) {
      return json({ error: "too large" }, 413, request);
    }
    let feedbackId = null;
    if (env.TIER_DB) {
      try {
        feedbackId = await saveFullFeedback(env, payload);
      } catch (e) {
        console.error("feedback storage failed", String(e && e.message));
      }
    }
    await storeFeedback(env, payload, feedbackId);
    const isTest = payload.is_test === true || payload.is_test === 1 || payload.source === "editor";
    if (feedbackId !== null && isTest) {
      return json({ ok: true, feedback_id: feedbackId, stored: "database" }, 201, request);
    }
    const mirror = async () => {
      let gh;
      if (!env.GITHUB_TOKEN || !env.GITHUB_REPO) {
        gh = { error: "server" };
      } else {
        try {
          gh = await openGithubIssue(payload, env);
        } catch (e) {
          gh = { error: "github", detail: clip(String(e && e.message), 200) };
        }
      }
      if (feedbackId !== null) {
        try {
          await env.TIER_DB.prepare(
            "UPDATE feedback_submissions SET github_issue = ?, github_error = ? WHERE id = ?"
          ).bind(
            gh.error ? null : gh.number,
            gh.error ? String(gh.error + (gh.status ? " " + gh.status : "")) : null,
            feedbackId
          ).run();
        } catch (e) {
          // The full submission is already stored.
        }
      }
      return gh;
    };
    if (feedbackId !== null) {
      // The database already has the full submission. Do not make the player wait for GitHub.
      if (ctx && typeof ctx.waitUntil === "function") ctx.waitUntil(mirror());
      else await mirror();
      return json({ ok: true, feedback_id: feedbackId, stored: "database" }, 201, request);
    }
    const gh = await mirror();
    if (gh.error) {
      return json(gh, gh.error === "server" ? 500 : 502, request);
    }
    return json(gh, 201, request);
  },
};
