import { requireIdentity } from "../../cursor/identity";

/** Soft cap for board/import JSON bodies (~markup strokes stay well under this). */
export const MAX_BODY_BYTES = 2 * 1024 * 1024;

export async function requireViewer(request: Request) {
  return requireIdentity(request);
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
