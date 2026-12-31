import { sql } from "./db";
import { buildSeedDoc } from "./seed-data";
import { normalizeTutorial } from "./tutorial";
import type { StoryboardDoc } from "./types";

export const DOC_ID = "main";
const HISTORY_KEEP = 40;

export async function loadDoc(): Promise<StoryboardDoc> {
  const rows = await sql<{ data: StoryboardDoc }>(
    "select data from storyboard_docs where id = $1",
    [DOC_ID],
  );
  if (rows[0]?.data) {
    return normalizeDoc(rows[0].data);
  }
  const seed = buildSeedDoc();
  await sql(
    "insert into storyboard_docs (id, data, updated_at) values ($1, $2::jsonb, now()) on conflict (id) do nothing",
    [DOC_ID, JSON.stringify(seed)],
  );
  return normalizeDoc(seed);
}

export async function saveDoc(
  doc: StoryboardDoc,
  label = "edit",
): Promise<StoryboardDoc> {
  const next = normalizeDoc({
    ...doc,
    version: (doc.version ?? 1) + 1,
    updatedAt: new Date().toISOString(),
  });
  const current = await sql<{ data: StoryboardDoc }>(
    "select data from storyboard_docs where id = $1",
    [DOC_ID],
  );
  if (current[0]?.data) {
    await sql(
      "insert into storyboard_history (doc_id, label, snapshot) values ($1, $2, $3::jsonb)",
      [DOC_ID, label, JSON.stringify(current[0].data)],
    );
    await sql(
      `delete from storyboard_history where id in (
         select id from storyboard_history
         where doc_id = $1
         order by created_at desc
         offset $2
       )`,
      [DOC_ID, HISTORY_KEEP],
    );
  }
  await sql(
    `insert into storyboard_docs (id, data, updated_at)
     values ($1, $2::jsonb, now())
     on conflict (id) do update set data = excluded.data, updated_at = now()`,
    [DOC_ID, JSON.stringify(next)],
  );
  return next;
}

/** Wipe shared board back to clean seed (keeps real lantern/finale/tutorial content). */
export async function resetToSeed(): Promise<StoryboardDoc> {
  const seed = buildSeedDoc();
  const next = normalizeDoc({
    ...seed,
    version: 1,
    updatedAt: new Date().toISOString(),
  });
  const current = await sql<{ data: StoryboardDoc }>(
    "select data from storyboard_docs where id = $1",
    [DOC_ID],
  );
  if (current[0]?.data) {
    await sql(
      "insert into storyboard_history (doc_id, label, snapshot) values ($1, $2, $3::jsonb)",
      [DOC_ID, "before-reset-to-seed", JSON.stringify(current[0].data)],
    );
  }
  await sql(
    `insert into storyboard_docs (id, data, updated_at)
     values ($1, $2::jsonb, now())
     on conflict (id) do update set data = excluded.data, updated_at = now()`,
    [DOC_ID, JSON.stringify(next)],
  );
  return next;
}

export async function undoDoc(): Promise<StoryboardDoc | null> {
  const hist = await sql<{ id: string; snapshot: StoryboardDoc }>(
    `select id, snapshot from storyboard_history
     where doc_id = $1
     order by created_at desc
     limit 1`,
    [DOC_ID],
  );
  if (!hist[0]) return null;
  const snapshot = normalizeDoc(hist[0].snapshot);
  await sql("delete from storyboard_history where id = $1", [hist[0].id]);
  await sql(
    `insert into storyboard_docs (id, data, updated_at)
     values ($1, $2::jsonb, now())
     on conflict (id) do update set data = excluded.data, updated_at = now()`,
    [DOC_ID, JSON.stringify(snapshot)],
  );
  return snapshot;
}

export async function listHistory(limit = 12) {
  return sql<{ id: string; label: string; created_at: string }>(
    `select id::text, label, created_at
     from storyboard_history
     where doc_id = $1
     order by created_at desc
     limit $2`,
    [DOC_ID, limit],
  );
}

function normalizeDoc(raw: StoryboardDoc): StoryboardDoc {
  const seed = buildSeedDoc();
  const scenes = (raw.scenes?.length ? raw.scenes : seed.scenes).map(
    (scene) => ({
      ...scene,
      sceneComments: scene.sceneComments ?? [],
      edges: scene.edges ?? [],
      panels: (scene.panels ?? []).map((panel, i) => ({
        ...panel,
        order: panel.order ?? i,
        comments: panel.comments ?? [],
        lines: panel.lines ?? [],
        characters: panel.characters ?? [],
        markup: panel.markup ?? {
          items: [],
          showMarkup: true,
          showResolvedPins: true,
        },
      })),
    }),
  );
  // Ensure tutorial flowchart node exists once.
  if (!scenes.some((s) => s.id === "tutorial")) {
    const tut = seed.scenes.find((s) => s.id === "tutorial");
    if (tut) scenes.splice(1, 0, tut);
  }
  return {
    version: raw.version ?? 1,
    updatedAt: raw.updatedAt ?? new Date().toISOString(),
    scenes,
    tutorial: normalizeTutorial(raw.tutorial ?? seed.tutorial),
  };
}
