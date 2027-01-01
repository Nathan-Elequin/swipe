import { NextResponse } from "next/server";
import { readJsonBody, requireBoardAccess } from "@/lib/auth";
import { loadDoc, resetToSeed, saveDoc, undoDoc } from "@/lib/board";
import type { StoryboardDoc } from "@/lib/types";

export const dynamic = "force-dynamic";

export async function GET(request: Request) {
  const identity = await requireBoardAccess(request);
  if (identity instanceof Response) return identity;

  const doc = await loadDoc();
  return NextResponse.json(doc, {
    headers: { "cache-control": "private, no-store" },
  });
}

export async function PUT(request: Request) {
  const identity = await requireBoardAccess(request);
  if (identity instanceof Response) return identity;

  const parsed = await readJsonBody<{
    doc?: StoryboardDoc;
    label?: string;
    undo?: boolean;
    reset?: boolean;
  }>(request);
  if (!parsed.ok) return parsed.response;
  const body = parsed.body;

  if (body.reset) {
    const seeded = await resetToSeed();
    return NextResponse.json(seeded, {
      headers: { "cache-control": "private, no-store" },
    });
  }
  if (body.undo) {
    const restored = await undoDoc();
    if (!restored) {
      return NextResponse.json({ error: "Nothing to undo" }, { status: 400 });
    }
    return NextResponse.json(restored, {
      headers: { "cache-control": "private, no-store" },
    });
  }
  if (!body.doc) {
    return NextResponse.json({ error: "Missing doc" }, { status: 400 });
  }
  const saved = await saveDoc(body.doc, body.label ?? "edit");
  return NextResponse.json(saved, {
    headers: { "cache-control": "private, no-store" },
  });
}
