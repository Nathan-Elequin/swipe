import { NextResponse } from "next/server";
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
  const body = (await request.json()) as {
    doc?: StoryboardDoc;
    scene?: Scene;
    trackId?: TutorialTrackId;
    beats?: TutorialBeatLine[];
    lines?: TutorialBeatLine[];
  };
  if (body.doc?.scenes) {
    const saved = await saveDoc(body.doc, "import-board");
    return NextResponse.json(saved);
  }
  if (body.scene?.id) {
    const doc = await loadDoc();
    const idx = doc.scenes.findIndex((s) => s.id === body.scene!.id);
    if (idx >= 0) doc.scenes[idx] = body.scene;
    else doc.scenes.push(body.scene);
    const saved = await saveDoc(doc, "import-scene");
    return NextResponse.json(saved);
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
    return NextResponse.json(saved);
  }
  return NextResponse.json(
    { error: "Need doc, scene, or trackId+beats" },
    { status: 400 },
  );
}
