import {
  getIdentity,
  requireIdentity,
  requireTeamRole,
  type VerifiedIdentity,
} from "../../cursor/identity";

/** Soft cap for board/import JSON bodies (~markup strokes stay well under this). */
export const MAX_BODY_BYTES = 2 * 1024 * 1024;

/**
 * Shared board: only a verified person (or team member / allowed key).
 * Anonymous / public-guest callers are refused — the client falls back to a
 * seeded read-only copy when these routes return 401/403.
 */
export async function requireBoardAccess(
  request: Request,
): Promise<VerifiedIdentity | Response> {
  const identity = await requireIdentity(request);
  if (identity instanceof Response) return identity;

  if (identity.appVisibility === "public") {
    // Public visibility still requires a verified caller (person or key).
    // A bare anonymous browser request never gets here (requireIdentity 401s).
    if (identity.kind === "person") return identity;
    if (identity.kind === "key") return identity;
    return Response.json(
      { error: "forbidden", reason: "forbidden" },
      { status: 403 },
    );
  }

  if (identity.appVisibility === "private") {
    if (identity.kind === "person") return identity;
    if (identity.kind === "key" && identity.ownerUserId != null) {
      return identity;
    }
    return Response.json(
      { error: "forbidden", reason: "forbidden" },
      { status: 403 },
    );
  }

  const team = requireTeamRole(identity, ["admin", "member", "service"]);
  if (team instanceof Response) return team;
  return identity;
}

/** Optional identity for diagnostics; does not admit guests. */
export async function peekIdentity(request: Request) {
  return getIdentity(request);
}

/** @deprecated use requireBoardAccess */
export async function requireViewer(request: Request) {
  return requireBoardAccess(request);
}

export async function readJsonBody<T>(
  request: Request,
  maxBytes = MAX_BODY_BYTES,
): Promise<{ ok: true; body: T } | { ok: false; response: Response }> {
  const contentLength = request.headers.get("content-length");
  if (contentLength && Number(contentLength) > maxBytes) {
    return {
      ok: false,
      response: Response.json(
        { error: "Payload too large", maxBytes },
        { status: 413 },
      ),
    };
  }
  const raw = await request.arrayBuffer();
  if (raw.byteLength > maxBytes) {
    return {
      ok: false,
      response: Response.json(
        { error: "Payload too large", maxBytes },
        { status: 413 },
      ),
    };
  }
  try {
    const text = new TextDecoder("utf-8").decode(raw);
    const body = (text ? JSON.parse(text) : {}) as T;
    return { ok: true, body };
  } catch {
    return {
      ok: false,
      response: Response.json({ error: "Invalid JSON" }, { status: 400 }),
    };
  }
}
