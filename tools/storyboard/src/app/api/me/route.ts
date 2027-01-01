import { NextResponse } from "next/server";
import { getIdentity } from "../../../../cursor/identity";

export const dynamic = "force-dynamic";

export async function GET(request: Request) {
  const identity = await getIdentity(request);
  if (!identity.verified) {
    return NextResponse.json(
      { verified: false, reason: identity.reason },
      { headers: { "cache-control": "private, no-store" } },
    );
  }
  const name =
    (identity.name && identity.name.trim()) ||
    (identity.email && identity.email.trim()) ||
    "Signed in";
  return NextResponse.json(
    {
      verified: true,
      name,
      email: identity.email || "",
      kind: identity.kind,
      appVisibility: identity.appVisibility,
    },
    { headers: { "cache-control": "private, no-store" } },
  );
}
