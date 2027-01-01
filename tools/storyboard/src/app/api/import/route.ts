import { NextResponse } from "next/server";
import { readJsonBody, requireBoardAccess } from "@/lib/auth";
import { loadDoc, saveDoc } from "@/lib/board";
import { importTrack, TRACK_IDS } from "@/lib/tutorial";
import type {
  Scene,
  StoryboardDoc,
  TutorialBeatLine,
  TutorialTrackId,
} from "@/lib/types";

export const dynamic = "force-dynamic";

export async function POST(request: Request) {
  const identity = await requireBoardAccess(request);
  if (identity instanceof Response) return identity;

  const parsed = await readJsonBody<{
    doc?: StoryboardDoc;
    scene?: Scene;
    trackId?: TutorialTrackId;
    beats?: TutorialBeatLine[];
    lines?: TutorialBeatLine[];
  }>(request);
  if (!parsed.ok) return parsed.response;
  const body = parsed.body;

  if (body.doc?.scenes) {
    const saved = await saveDoc(body.doc, "import-board");
    return NextResponse.json(saved, {
      headers: { "cache-control": "private, no-store" },
    });
  }
  if (body.scene?.id) {
    const doc = await loadDoc();
    const idx = doc.scenes.findIndex((s) => s.id === body.scene!.id);
    if (idx >= 0) doc.scenes[idx] = body.scene;
    else doc.scenes.push(body.scene);
    const saved = await saveDoc(doc, "import-scene");
    return NextResponse.json(saved, {
      headers: { "cache-control": "private, no-store" },
    });
  }
  const beats = body.beats ?? body.lines;
  if (body.trackId && Array.isArray(beats)) {
    if (!TRACK_IDS.includes(body.trackId)) {
      return NextResponse.json({ error: "Unknown trackId" }, { status: 400 });
    }
    const doc = await loadDoc();
    doc.tutorial = importTrack(
      doc.tutorial!,
      body.trackId,
      beats as TutorialBeatLine[],
    );
    const saved = await saveDoc(doc, `import-tutorial-${body.trackId}`);
    return NextResponse.json(saved, {
      headers: { "cache-control": "private, no-store" },
    });
  }
  return NextResponse.json(
    { error: "Need doc, scene, or trackId+beats" },
    { status: 400 },
  );
}
