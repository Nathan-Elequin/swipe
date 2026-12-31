import {
  getIdentity,
  requireTeamRole,
  type VerifiedIdentity,
} from "../../cursor/identity";

/** Soft cap for board/import JSON bodies (~markup strokes stay well under this). */
export const MAX_BODY_BYTES = 2 * 1024 * 1024;

export type BoardCaller = VerifiedIdentity | { kind: "public_guest" };

/**
 * Shared board access for whoever can open the app:
 * - Public app / no identity header → guest (link-openers; public apps send no person header)
 * - Private app → signed-in person or their personal API key
 * - Team app → admin / member / service
 */
export async function requireBoardAccess(
  request: Request,
): Promise<BoardCaller | Response> {
  const identity = await getIdentity(request);

  if (!identity.verified) {
    // Public published apps do not attach an identity header for people.
    // Local/dev without CURSOR_APP_ID uses the simulated viewer instead.
    if (
      identity.reason === "missing_header" ||
      identity.reason === "app_id_unset"
    ) {
      return { kind: "public_guest" };
    }
    return Response.json(
      { error: "unauthorized", reason: identity.reason },
      { status: 401 },
    );
  }

  if (identity.appVisibility === "public") {
    return identity;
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
