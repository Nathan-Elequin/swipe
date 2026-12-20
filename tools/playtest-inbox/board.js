// The public board of playtesters (B03). Pure: turns stored "board_progress" events
// into the list the board page shows. Only players who set a nickname appear, and only
// their nickname and progress leave the worker: no ids, dates, builds or anything else.

export const BOARD_EVENT = "board_progress";
export const BOARD_ROWS = 5000;

const NICK_MAX = 24;
const AREA_MAX = 40;
const AREAS_MAX = 8;

function cleanText(s, n) {
  const t = String(s == null ? "" : s)
    .replace(/[\u0000-\u001f\u007f]/g, " ")
    .replace(/\s+/g, " ")
    .trim();
  return t.length <= n ? t : t.slice(0, n).trim();
}

function smallInt(v) {
  const n = Math.floor(Number(v));
  if (!Number.isFinite(n)) return 0;
  return Math.max(0, Math.min(99, n));
}

function parse(payload) {
  if (payload && typeof payload === "object") return payload;
  try {
    const p = JSON.parse(String(payload || "{}"));
    return p && typeof p === "object" ? p : {};
  } catch (e) {
    return {};
  }
}

// One player's line, or null when they have no nickname.
export function boardLine(props) {
  const nickname = cleanText(props.nickname, NICK_MAX);
  if (!nickname) return null;
  const areas = (Array.isArray(props.areas) ? props.areas : [])
    .map((a) => cleanText(a, AREA_MAX))
    .filter(Boolean)
    .slice(0, AREAS_MAX);
  const cabinets = (Array.isArray(props.cabinets) ? props.cabinets : [])
    .filter((c) => c && typeof c === "object")
    .slice(0, AREAS_MAX)
    .map((c) => ({ area: cleanText(c.area, AREA_MAX), have: smallInt(c.have), of: smallInt(c.of) }))
    .filter((c) => c.area);
  return { nickname, areas, cabinets, has_code: props.has_code === true };
}

// rows: newest first, each { anon_id, payload }. Each player's newest event decides
// their line, so clearing a nickname takes them off the board.
export function buildBoard(rows) {
  const seen = new Set();
  const players = [];
  for (const row of rows || []) {
    const who = String(row.anon_id || "");
    if (!who || seen.has(who)) continue;
    seen.add(who);
    const line = boardLine(parse(row.payload));
    if (line) players.push(line);
  }
  const filled = (p) => p.cabinets.reduce((n, c) => n + Math.min(c.have, c.of), 0);
  players.sort(
    (a, b) =>
      Number(b.has_code) - Number(a.has_code) ||
      b.areas.length - a.areas.length ||
      filled(b) - filled(a) ||
      a.nickname.localeCompare(b.nickname)
  );
  return { players };
}
