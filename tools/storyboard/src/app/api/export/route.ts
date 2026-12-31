import { NextResponse } from "next/server";
import { requireBoardAccess } from "@/lib/auth";
import { loadDoc } from "@/lib/board";
import type { TutorialTrackId } from "@/lib/types";

export const dynamic = "force-dynamic";

export async function GET(request: Request) {
  const identity = await requireBoardAccess(request);
  if (identity instanceof Response) return identity;

  const url = new URL(request.url);
  const sceneId = url.searchParams.get("scene");
  const tutorialTrack = url.searchParams.get(
    "tutorial",
  ) as TutorialTrackId | null;
  const doc = await loadDoc();
  let payload: unknown = doc;
  let filename = "spinheritance-storyboard.json";
  if (tutorialTrack && doc.tutorial) {
    payload = {
      trackId: tutorialTrack,
      meta: doc.tutorial.meta[tutorialTrack],
      beats: doc.tutorial.versions[tutorialTrack] ?? [],
    };
    filename = `spinheritance-tutorial-${tutorialTrack}.json`;
  } else if (sceneId) {
    payload = {
      version: doc.version,
      updatedAt: doc.updatedAt,
      scene: doc.scenes.find((s) => s.id === sceneId) ?? null,
    };
    filename = `spinheritance-storyboard-${sceneId}.json`;
  }
  return new NextResponse(JSON.stringify(payload, null, 2), {
    headers: {
      "content-type": "application/json; charset=utf-8",
      "content-disposition": `attachment; filename="${filename}"`,
      "cache-control": "private, no-store",
    },
  });
}
