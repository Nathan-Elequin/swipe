import { NextResponse } from "next/server";
import { loadDoc, resetToSeed, saveDoc, undoDoc } from "@/lib/board";
import type { StoryboardDoc } from "@/lib/types";

export const dynamic = "force-dynamic";

export async function GET() {
  const doc = await loadDoc();
  return NextResponse.json(doc, {
    headers: { "cache-control": "private, no-store" },
  });
}

export async function PUT(request: Request) {
  const body = (await request.json()) as {
    doc?: StoryboardDoc;
    label?: string;
    undo?: boolean;
    reset?: boolean;
  };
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
