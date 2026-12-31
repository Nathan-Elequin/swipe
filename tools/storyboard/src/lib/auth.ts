import {
  requireIdentity,
  requireTeamRole,
  type VerifiedIdentity,
} from "../../cursor/identity";

/** Soft cap for board/import JSON bodies (~markup strokes stay well under this). */
export const MAX_BODY_BYTES = 2 * 1024 * 1024;

/**
 * Shared board access: verified private-app viewers, or team admin/member
 * (and team service keys). Public visibility is refused — this board is
 * for the owner and invited teammates only.
 */
export async function requireBoardAccess(
  request: Request,
): Promise<VerifiedIdentity | Response> {
  const identity = await requireIdentity(request);
  if (identity instanceof Response) return identity;

  if (identity.appVisibility === "public") {
    return Response.json(
      { error: "forbidden", reason: "public_not_allowed" },
      { status: 403 },
    );
  }

  if (identity.appVisibility === "private") {
    if (identity.kind === "person") return identity;
    // Personal API key on a private app (has ownerUserId).
    if (identity.kind === "key" && identity.ownerUserId != null) {
      return identity;
    }
    return Response.json(
      { error: "forbidden", reason: "forbidden" },
      { status: 403 },
    );
  }

  // Team app: members and admins; service keys/bots only when the team granted the app.
  const team = requireTeamRole(identity, ["admin", "member", "service"]);
  if (team instanceof Response) return team;
  return identity;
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
