// Matchup mode storage + community aggregates for the playtest inbox Worker.
// Contract shapes: Pick, Rows, Community (see design handoff CONTRACT).

const PICK_BATCH_MAX = 40;
const LETTERS = ["S", "A", "B", "C", "D", "F"];
const BT_ITERS = 40;
const BT_PRIOR = 1.0; // soft games against a strength-0 prior (regularization)

function clip(s, n) {
  const t = String(s || "").trim();
  if (t.length <= n) return t;
  return t.slice(0, n - 1) + "…";
}

function isTestPayload(payload) {
  const source = String(payload.source || "").trim();
  return (
    payload.is_test === true ||
    payload.is_test === 1 ||
    source === "editor"
  );
}

/** Safe migration for existing D1 tables that predate the close column. */
async function ensureCloseColumn(env) {
  try {
    const info = await env.TIER_DB.prepare("PRAGMA table_info(matchup_picks)").all();
    const cols = (info.results || []).map((r) => String(r.name || ""));
    if (cols.includes("close")) return;
    await env.TIER_DB.prepare(
      "ALTER TABLE matchup_picks ADD COLUMN close INTEGER NOT NULL DEFAULT 0"
    ).run();
  } catch (_) {
    // Best-effort: new CREATE already has the column; older D1 may lack PRAGMA.
  }
}

export async function ensureMatchupTables(env) {
  if (!env.TIER_DB) return;
  await env.TIER_DB.prepare(
    `CREATE TABLE IF NOT EXISTS matchup_picks (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      received_at TEXT NOT NULL,
      session TEXT NOT NULL,
      round INTEGER NOT NULL,
      kind TEXT NOT NULL,
      card_group INTEGER NOT NULL,
      winner TEXT NOT NULL,
      loser TEXT NOT NULL,
      mode TEXT NOT NULL,
      ms INTEGER,
      source TEXT,
      build TEXT,
      player TEXT,
      is_test INTEGER NOT NULL DEFAULT 0,
      close INTEGER NOT NULL DEFAULT 0,
      UNIQUE(session, round)
    )`
  ).run();
  await ensureCloseColumn(env);
  await env.TIER_DB.prepare(
    "CREATE INDEX IF NOT EXISTS matchup_picks_cohort ON matchup_picks (kind, card_group, is_test)"
  ).run();
  await env.TIER_DB.prepare(
    `CREATE TABLE IF NOT EXISTS matchup_boards (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      received_at TEXT NOT NULL,
      session TEXT NOT NULL UNIQUE,
      kind TEXT NOT NULL,
      card_tier INTEGER NOT NULL,
      seeded TEXT,
      rows_json TEXT NOT NULL,
      source TEXT,
      build TEXT,
      player TEXT,
      is_test INTEGER NOT NULL DEFAULT 0
    )`
  ).run();
  await env.TIER_DB.prepare(
    "CREATE INDEX IF NOT EXISTS matchup_boards_cohort ON matchup_boards (kind, card_tier, is_test)"
  ).run();
}

function normalizePick(raw) {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) return null;
  const winner = clip(raw.winner, 80);
  const loser = clip(raw.loser, 80);
  const kind = String(raw.kind || "").trim();
  const group = Number(raw.group);
  const mode = String(raw.mode || "").trim();
  const round = Math.floor(Number(raw.round));
  const session = clip(raw.session, 120);
  const ms = Number(raw.ms);
  if (!winner || !loser || winner === loser) return null;
  if (kind !== "item" && kind !== "monster") return null;
  if (!(group >= 1 && group <= 3)) return null;
  if (mode !== "quick" && mode !== "full") return null;
  if (!(round >= 1 && round <= 500)) return null;
  if (!session) return null;
  const close = raw.close === true || raw.close === 1 || raw.close === "1";
  return {
    winner,
    loser,
    kind,
    group,
    mode,
    round,
    session,
    ms: Number.isFinite(ms) && ms >= 0 ? Math.min(Math.floor(ms), 3_600_000) : 0,
    close: Boolean(close),
  };
}

function parseRows(raw) {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) return null;
  const out = {};
  const seen = {};
  for (const letter of LETTERS) {
    const ids = raw[letter];
    const list = [];
    if (Array.isArray(ids)) {
      for (const id of ids.slice(0, 64)) {
        const cardId = clip(id, 80);
        if (!cardId || seen[cardId]) continue;
        seen[cardId] = true;
        list.push(cardId);
      }
    }
    out[letter] = list;
  }
  return out;
}

/** Soft outcome for a pick: close win → 0.75 for the winner (0.25 for the loser). */
export function pickOutcome(p) {
  if (!p || typeof p !== "object") return 1.0;
  if (p.close === true || p.close === 1 || p.close === "1") return 0.75;
  const y = Number(p.y);
  if (Number.isFinite(y) && y > 0 && y <= 1) return y;
  return 1.0;
}

/** Regularized Bradley–Terry ratings. Higher = stronger. Mean-centered near 0.
 *  Close wins contribute a 0.75/0.25 soft outcome instead of 1/0. */
export function bradleyTerryRatings(pairs, { iterations = BT_ITERS, prior = BT_PRIOR } = {}) {
  const ids = new Set();
  for (const p of pairs) {
    ids.add(p.winner);
    ids.add(p.loser);
  }
  const players = [...ids].sort();
  if (!players.length) return {};

  const rating = Object.fromEntries(players.map((id) => [id, 0]));
  const wins = Object.fromEntries(players.map((id) => [id, 0]));
  const opp = Object.fromEntries(players.map((id) => [id, []]));

  for (const p of pairs) {
    const y = pickOutcome(p);
    wins[p.winner] += y;
    wins[p.loser] += 1 - y;
    opp[p.winner].push(p.loser);
    opp[p.loser].push(p.winner);
  }

  for (let iter = 0; iter < iterations; iter++) {
    const next = {};
    for (const i of players) {
      // MM update with prior games vs a fictitious strength-0 opponent.
      let denom = prior / (1 + Math.exp(0 - rating[i]));
      for (const j of opp[i]) {
        denom += 1 / (1 + Math.exp(rating[j] - rating[i]));
      }
      const w = wins[i] + prior * 0.5;
      next[i] = Math.log(Math.max(1e-12, w / Math.max(1e-12, denom)));
    }
    // Center ratings so they stay identifiable / comparable across groups.
    const mean = players.reduce((s, id) => s + next[id], 0) / players.length;
    for (const id of players) rating[id] = next[id] - mean;
  }
  return rating;
}

function pairKey(a, b) {
  return a < b ? `${a}|${b}` : `${b}|${a}`;
}

export function buildCommunity(kind, group, pickRows) {
  const pairsList = [];
  const cards = {};
  const pairWins = {};

  for (const row of pickRows) {
    const winner = String(row.winner || "").trim();
    const loser = String(row.loser || "").trim();
    if (!winner || !loser || winner === loser) continue;
    const close =
      row.close === true || row.close === 1 || row.close === "1";
    pairsList.push({ winner, loser, close });
    if (!cards[winner]) cards[winner] = { wins: 0, games: 0 };
    if (!cards[loser]) cards[loser] = { wins: 0, games: 0 };
    // Integer win/game counts — a close pick still counts as one win.
    cards[winner].wins += 1;
    cards[winner].games += 1;
    cards[loser].games += 1;
    const key = pairKey(winner, loser);
    if (!pairWins[key]) pairWins[key] = [0, 0];
    const [left, right] = key.split("|");
    if (winner === left) pairWins[key][0] += 1;
    else pairWins[key][1] += 1;
  }

  if (!pairsList.length) return {};

  const ratings = bradleyTerryRatings(pairsList);
  const outCards = {};
  for (const id of Object.keys(cards).sort()) {
    outCards[id] = {
      rating: Math.round((ratings[id] || 0) * 1000) / 1000,
      wins: cards[id].wins,
      games: cards[id].games,
    };
  }
  return {
    kind,
    group,
    total_picks: pairsList.length,
    cards: outCards,
    pairs: pairWins,
  };
}

export async function insertMatchups(env, payload) {
  if (!env.TIER_DB) return { error: "no-d1" };
  await ensureMatchupTables(env);

  const picksRaw = Array.isArray(payload.picks) ? payload.picks : null;
  if (!picksRaw || picksRaw.length === 0) return { error: "picks" };
  if (picksRaw.length > PICK_BATCH_MAX) return { error: "batch" };

  const picks = [];
  const seen = new Set();
  for (const raw of picksRaw) {
    const p = normalizePick(raw);
    if (!p) return { error: "pick" };
    const key = `${p.session}\0${p.round}`;
    if (seen.has(key)) continue; // in-batch dedupe
    seen.add(key);
    picks.push(p);
  }
  if (!picks.length) return { error: "picks" };

  const source = clip(payload.source, 40) || "unknown";
  const build = clip(payload.build, 120);
  const player = clip(payload.player, 80);
  const test = isTestPayload(payload) ? 1 : 0;
  const received = new Date().toISOString();

  // UPSERT so a retry of the same (session, round) updates rather than duplicates.
  const stmt = env.TIER_DB.prepare(
    `INSERT INTO matchup_picks
      (received_at, session, round, kind, card_group, winner, loser, mode, ms, source, build, player, is_test, close)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
     ON CONFLICT(session, round) DO UPDATE SET
      received_at = excluded.received_at,
      kind = excluded.kind,
      card_group = excluded.card_group,
      winner = excluded.winner,
      loser = excluded.loser,
      mode = excluded.mode,
      ms = excluded.ms,
      source = excluded.source,
      build = excluded.build,
      player = excluded.player,
      is_test = excluded.is_test,
      close = excluded.close`
  );
  const batch = picks.map((p) =>
    stmt.bind(
      received,
      p.session,
      p.round,
      p.kind,
      p.group,
      p.winner,
      p.loser,
      p.mode,
      p.ms,
      source,
      build,
      player,
      test,
      p.close ? 1 : 0
    )
  );
  await env.TIER_DB.batch(batch);
  return { ok: true, stored: picks.length, is_test: Boolean(test) };
}

export async function insertMatchupBoard(env, payload) {
  if (!env.TIER_DB) return { error: "no-d1" };
  await ensureMatchupTables(env);

  const session = clip(payload.session, 120);
  if (!session) return { error: "session" };

  const kind = String(payload.card_kind || payload.kind || "").trim();
  if (kind !== "item" && kind !== "monster") return { error: "card_kind" };

  const cardTier = Number(payload.card_tier ?? payload.group);
  if (!(cardTier >= 1 && cardTier <= 3)) return { error: "card_tier" };

  const rows = parseRows(payload.rows);
  if (!rows) return { error: "rows" };
  const seeded = payload.seeded != null ? parseRows(payload.seeded) : { S: [], A: [], B: [], C: [], D: [], F: [] };
  if (!seeded) return { error: "seeded" };

  const source = clip(payload.source, 40) || "unknown";
  const build = clip(payload.build, 120);
  const player = clip(payload.player, 80);
  const test = isTestPayload(payload) ? 1 : 0;
  const received = new Date().toISOString();

  await env.TIER_DB.prepare(
    `INSERT INTO matchup_boards
      (received_at, session, kind, card_tier, seeded, rows_json, source, build, player, is_test)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
     ON CONFLICT(session) DO UPDATE SET
      received_at = excluded.received_at,
      kind = excluded.kind,
      card_tier = excluded.card_tier,
      seeded = excluded.seeded,
      rows_json = excluded.rows_json,
      source = excluded.source,
      build = excluded.build,
      player = excluded.player,
      is_test = excluded.is_test`
  )
    .bind(
      received,
      session,
      kind,
      cardTier,
      JSON.stringify(seeded),
      JSON.stringify(rows),
      source,
      build,
      player,
      test
    )
    .run();

  return { ok: true, session, is_test: Boolean(test) };
}

export async function communityView(env, cardKind, cardTier) {
  if (!env.TIER_DB) return { error: "no-d1" };
  await ensureMatchupTables(env);

  const kind = String(cardKind || "").trim();
  const group = Number(cardTier);
  if (kind !== "item" && kind !== "monster") return { error: "card_kind" };
  if (!(group >= 1 && group <= 3)) return { error: "card_tier" };

  const rows = await env.TIER_DB.prepare(
    `SELECT winner, loser, close FROM matchup_picks
     WHERE kind = ? AND card_group = ? AND is_test = 0
     ORDER BY id ASC`
  )
    .bind(kind, group)
    .all();

  return buildCommunity(kind, group, rows.results || []);
}

/** Private dashboard payload: one community blob per (kind, group) that has live picks. */
export async function matchupsDashboard(env) {
  if (!env.TIER_DB) return { error: "no-d1" };
  await ensureMatchupTables(env);

  const cohorts = [];
  for (const kind of ["item", "monster"]) {
    for (const group of [1, 2, 3]) {
      const community = await communityView(env, kind, group);
      if (community && !community.error && community.total_picks) {
        cohorts.push(community);
      }
    }
  }

  const boards = await env.TIER_DB.prepare(
    `SELECT id, received_at, session, kind, card_tier, source, build, player, is_test
     FROM matchup_boards WHERE is_test = 0 ORDER BY id DESC LIMIT 100`
  ).all();

  const pickCount = await env.TIER_DB.prepare(
    "SELECT COUNT(*) AS n FROM matchup_picks WHERE is_test = 0"
  ).all();

  return {
    matchup_api: true,
    counted: "live matchup picks only (not test, not editor)",
    total_picks: Number(pickCount.results?.[0]?.n || 0),
    cohorts,
    boards: boards.results || [],
  };
}
