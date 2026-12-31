"use client";

import { useMemo, useState } from "react";
import {
  DndContext,
  PointerSensor,
  TouchSensor,
  closestCenter,
  useSensor,
  useSensors,
  type DragEndEvent,
} from "@dnd-kit/core";
import {
  SortableContext,
  arrayMove,
  verticalListSortingStrategy,
} from "@dnd-kit/sortable";
import { uid } from "@/lib/ids";
import {
  TRACK_IDS,
  beatsToPanels,
  diffTracks,
  importTrack,
} from "@/lib/tutorial";
import type {
  PanelComment,
  StoryPanel,
  TutorialBeatLine,
  TutorialTrackId,
  TutorialTracksDoc,
} from "@/lib/types";
import { CommentsThread } from "./Comments";
import { Legend } from "./Legend";
import { MarkupEditor } from "./MarkupEditor";
import { PanelCard } from "./PanelCard";

function panelsToBeats(
  panels: StoryPanel[],
  prior: TutorialBeatLine[],
): TutorialBeatLine[] {
  const byKey = new Map(prior.map((b) => [b.key, b]));
  return panels.map((p, i) => {
    const key =
      p.lines.find((l) => l.copyKey)?.copyKey ||
      prior[i]?.key ||
      `tutorial.line.custom.${i + 1}`;
    const prev = byKey.get(key) ?? prior[i];
    const spoken =
      p.lines.find((l) => l.kind !== "direction" && l.speaker === "nib")
        ?.text ??
      (p.lines[0]?.kind === "direction" ? "" : p.lines[0]?.text) ??
      "";
    const beatMatch =
      p.section || prev?.beat || `B${String(i + 1).padStart(2, "0")}`;
    return {
      key,
      beat: beatMatch,
      line: prev?.line ?? 1,
      text: spoken,
      wait: prev?.wait ?? "continue",
      focus: prev?.focus ?? "",
      hint: prev?.hint ?? "",
      go: prev?.go ?? "Next",
      force: prev?.force ?? "",
      then_focus: prev?.then_focus ?? "",
      allow: prev?.allow ?? [],
      trigger: prev?.trigger ?? "",
      tiny: prev?.tiny ?? false,
      desk_notes: prev?.desk_notes ?? {},
      teaches:
        p.direction
          .split("\n")
          .find((l) => l.startsWith("Teaches:"))
          ?.replace("Teaches: ", "") ||
        prev?.teaches ||
        "Story / continue",
      isNew: p.lines.some((l) => l.isNew) || prev?.isNew,
      combat: p.combat ?? prev?.combat,
      markup: p.markup,
      comments: p.comments,
      hold: p.hold,
      framing: p.framing,
      mood: p.mood,
      direction: p.direction,
      characters: p.characters,
      branch:
        p.direction
          .split("\n")
          .find((l) => l.startsWith("Branch:"))
          ?.replace("Branch: ", "") ||
        prev?.branch ||
        "",
      rig:
        p.direction
          .split("\n")
          .find((l) => l.startsWith("RIG change needed:"))
          ?.replace("RIG change needed: ", "") ||
        prev?.rig ||
        "",
    };
  });
}

export function TutorialBoard({
  tutorial,
  author,
  onChange,
  onBack,
}: {
  tutorial: TutorialTracksDoc;
  author: "Nathan" | "Annie";
  onChange: (next: TutorialTracksDoc) => void;
  onBack: () => void;
}) {
  const [trackId, setTrackId] = useState<TutorialTrackId>(
    tutorial.activeTrack || "proposed_short",
  );
  const [diffA, setDiffA] = useState<TutorialTrackId>("proposed_short");
  const [diffB, setDiffB] = useState<TutorialTrackId>("shortened_guided");
  const [showDiff, setShowDiff] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [markupId, setMarkupId] = useState<string | null>(null);
  const [highlightPinId, setHighlightPinId] = useState<string | null>(null);

  const lines = tutorial.versions[trackId] ?? [];
  const [panels, setPanels] = useState<StoryPanel[]>(() => beatsToPanels(lines));
  const sceneComments = tutorial.sceneComments ?? [];

  const reloadTrack = (id: TutorialTrackId) => {
    setTrackId(id);
    setPanels(beatsToPanels(tutorial.versions[id] ?? []));
    onChange({ ...tutorial, activeTrack: id });
  };

  const commitPanels = (nextPanels: StoryPanel[]) => {
    setPanels(nextPanels);
    const beats = panelsToBeats(nextPanels, tutorial.versions[trackId] ?? []);
    onChange(
      importTrack({ ...tutorial, activeTrack: trackId }, trackId, beats),
    );
  };

  const setSceneComments = (next: PanelComment[]) => {
    onChange({ ...tutorial, sceneComments: next });
  };

  const sensors = useSensors(
    useSensor(PointerSensor, { activationConstraint: { distance: 6 } }),
    useSensor(TouchSensor, {
      activationConstraint: { delay: 180, tolerance: 8 },
    }),
  );

  const meta = tutorial.meta[trackId];
  const ordered = [...panels].sort((a, b) => a.order - b.order);
  const editing = ordered.find((p) => p.id === editingId) ?? null;
  const markupPanel = ordered.find((p) => p.id === markupId) ?? null;
  const runtime = ordered.reduce((a, p) => a + (Number(p.hold) || 0), 0);

  const diff = useMemo(
    () =>
      diffTracks(
        tutorial.versions[diffA] ?? [],
        tutorial.versions[diffB] ?? [],
      ),
    [tutorial.versions, diffA, diffB],
  );

  const onDragEnd = (event: DragEndEvent) => {
    const { active, over } = event;
    if (!over || active.id === over.id) return;
    const oldIndex = ordered.findIndex((p) => p.id === active.id);
    const newIndex = ordered.findIndex((p) => p.id === over.id);
    commitPanels(
      arrayMove(ordered, oldIndex, newIndex).map((p, i) => ({
        ...p,
        order: i,
      })),
    );
  };

  const importJson = async () => {
    const input = document.createElement("input");
    input.type = "file";
    input.accept = "application/json";
    input.onchange = async () => {
      const file = input.files?.[0];
      if (!file) return;
      const parsed = JSON.parse(await file.text());
      const beats: TutorialBeatLine[] = Array.isArray(parsed)
        ? parsed
        : parsed.beats || parsed.lines || parsed.versions?.[trackId] || [];
      if (!Array.isArray(beats)) {
        alert("JSON must be an array of beats, or { beats: [...] }");
        return;
      }
      const normalized = beats.map((b, i) => ({
        key: b.key || `tutorial.line.import.${i + 1}`,
        beat: b.beat || `B${String(i + 1).padStart(2, "0")}`,
        line: b.line ?? 1,
        text: b.text ?? "",
        wait: b.wait ?? "continue",
        focus: b.focus ?? "",
        hint: b.hint ?? "",
        go: b.go ?? "Next",
        branch: b.branch ?? "",
        force: b.force ?? "",
        then_focus: b.then_focus ?? "",
        rig: b.rig ?? "",
        allow: b.allow ?? [],
        trigger: b.trigger ?? "",
        tiny: !!b.tiny,
        desk_notes: b.desk_notes ?? {},
        teaches: b.teaches || "Story / continue",
      }));
      const target =
        (parsed.trackId as TutorialTrackId) ||
        trackId ||
        "proposed_short";
      const next = importTrack(tutorial, target, normalized);
      onChange(next);
      setTrackId(target);
      setPanels(beatsToPanels(normalized));
    };
    input.click();
  };

  return (
    <div className="scene-editor">
      <header className="scene-top">
        <button type="button" className="ghost" onClick={onBack}>
          ← Flowchart
        </button>
        <div>
          <h1>Tutorial beats</h1>
          <p className="muted">
            {meta?.title} · {meta?.spokenCount ?? 0} spoken ·{" "}
            {meta?.autoSpinCount ?? 0} auto_spin · ~{runtime.toFixed(0)}s holds
          </p>
        </div>
        <button type="button" className="ghost" onClick={() => void importJson()}>
          Import track JSON
        </button>
      </header>

      <p className="trigger">{meta?.source}</p>
      {tutorial.note && <p className="notes-box">{tutorial.note}</p>}
      {meta?.notes && (
        <details className="notes-box" open>
          <summary>
            Track notes — MUST TEACH / LEARN BY PLAYING / CUT
          </summary>
          <pre className="track-notes">{meta.notes}</pre>
        </details>
      )}

      <div className="filters">
        <label>
          Track{" "}
          <select
            value={trackId}
            onChange={(e) => reloadTrack(e.target.value as TutorialTrackId)}
          >
            {TRACK_IDS.map((id) => (
              <option key={id} value={id}>
                {tutorial.meta[id]?.title ?? id} (
                {tutorial.meta[id]?.spokenCount ?? 0})
              </option>
            ))}
          </select>
        </label>
        <button
          type="button"
          className={showDiff ? "primary" : "ghost"}
          onClick={() => setShowDiff((v) => !v)}
        >
          {showDiff ? "Hide diff" : "Diff tracks"}
        </button>
        <button
          type="button"
          className="ghost"
          onClick={() => {
            setDiffA("proposed_short");
            setDiffB("shortened_guided");
            setShowDiff(true);
          }}
        >
          Diff vs Current
        </button>
        <a
          className="ghost"
          href={`/api/export?tutorial=${trackId}`}
        >
          Export this track
        </a>
      </div>

      {lines.some((l) => l.branch && !l.branch.includes("|")) && (
        <p className="muted">
          Branch edges:{" "}
          {[
            ...new Set(
              lines
                .filter((l) => l.branch && !l.branch.includes("|"))
                .map((l) => `${l.beat}→${l.branch}`),
            ),
          ].map((edge) => (
            <span key={edge} className="branch-edge">
              {edge}
            </span>
          ))}
        </p>
      )}

      {showDiff && (
        <section className="diff-panel">
          <div className="filters">
            <label>
              A{" "}
              <select
                value={diffA}
                onChange={(e) => setDiffA(e.target.value as TutorialTrackId)}
              >
                {TRACK_IDS.map((id) => (
                  <option key={id} value={id}>
                    {tutorial.meta[id]?.title ?? id}
                  </option>
                ))}
              </select>
            </label>
            <label>
              B{" "}
              <select
                value={diffB}
                onChange={(e) => setDiffB(e.target.value as TutorialTrackId)}
              >
                {TRACK_IDS.map((id) => (
                  <option key={id} value={id}>
                    {tutorial.meta[id]?.title ?? id}
                  </option>
                ))}
              </select>
            </label>
          </div>
          <div className="diff-grid">
            <div>
              <h3>Only in A ({diff.onlyA.length})</h3>
              <ul>
                {diff.onlyA.map((l) => (
                  <li key={l.key}>
                    <code>{l.beat}</code> · {l.teaches}
                    <div className="muted">{l.text.slice(0, 80)}</div>
                  </li>
                ))}
              </ul>
              <h4>Teaches only in A</h4>
              <p>{diff.teachesOnlyA.join(", ") || "—"}</p>
            </div>
            <div>
              <h3>Only in B ({diff.onlyB.length})</h3>
              <ul>
                {diff.onlyB.map((l) => (
                  <li key={l.key}>
                    <code>{l.beat}</code> · {l.teaches}
                    <div className="muted">{l.text.slice(0, 80)}</div>
                  </li>
                ))}
              </ul>
              <h4>Teaches only in B</h4>
              <p>{diff.teachesOnlyB.join(", ") || "—"}</p>
            </div>
          </div>
          <h3>
            Shared with text/teaches changes (
            {
              diff.shared.filter((s) => s.textChanged || s.teachesChanged)
                .length
            }
            )
          </h3>
          <ul>
            {diff.shared
              .filter((s) => s.textChanged || s.teachesChanged)
              .slice(0, 40)
              .map((s) => (
                <li key={s.key}>
                  <code>{s.key}</code>
                  {s.teachesChanged && (
                    <div>
                      teaches: {s.a.teaches} → {s.b.teaches}
                    </div>
                  )}
                  {s.textChanged && (
                    <div className="muted">
                      “{s.a.text.slice(0, 60)}” → “{s.b.text.slice(0, 60)}”
                    </div>
                  )}
                </li>
              ))}
          </ul>
        </section>
      )}

      <Legend />

      <div className="scene-actions">
        <button
          type="button"
          className="primary"
          onClick={() => {
            const beat = `B${String(ordered.length + 1).padStart(2, "0")}`;
            const blank: TutorialBeatLine = {
              key: `tutorial.line.${beat}.1`,
              beat,
              line: 1,
              text: "",
              wait: "continue",
              focus: "",
              hint: "",
              go: "Next",
              branch: "",
              force: "",
              then_focus: "",
              rig: "",
              allow: [],
              trigger: "",
              tiny: false,
              desk_notes: {},
              teaches: "Story / continue",
            };
            commitPanels([
              ...ordered,
              ...beatsToPanels([blank]).map((p) => ({
                ...p,
                id: uid("panel"),
              })),
            ]);
          }}
        >
          Add beat
        </button>
      </div>

      <DndContext
        sensors={sensors}
        collisionDetection={closestCenter}
        onDragEnd={onDragEnd}
      >
        <SortableContext
          items={ordered.map((p) => p.id)}
          strategy={verticalListSortingStrategy}
        >
          <div className="panel-list">
            {ordered.map((panel, index) => (
              <PanelCard
                key={panel.id}
                panel={panel}
                index={index}
                highlightedPinId={highlightPinId}
                onOpen={() => setEditingId(panel.id)}
                onMarkup={() => setMarkupId(panel.id)}
                onDuplicate={() => {
                  const copy = {
                    ...JSON.parse(JSON.stringify(panel)),
                    id: uid("panel"),
                    comments: [],
                  };
                  const next = [...ordered];
                  next.splice(index + 1, 0, copy);
                  commitPanels(next);
                }}
                onDelete={() => {
                  if (!confirm("Delete this beat?")) return;
                  commitPanels(ordered.filter((p) => p.id !== panel.id));
                }}
              />
            ))}
          </div>
        </SortableContext>
      </DndContext>

      <CommentsThread
        title="Open questions (Spin) — reply / resolve"
        comments={sceneComments}
        author={author}
        onChange={setSceneComments}
      />

      {editing && (
        <div className="sheet">
          <header>
            <strong>Edit beat {editing.section}</strong>
            <button
              type="button"
              className="ghost"
              onClick={() => setEditingId(null)}
            >
              Done
            </button>
          </header>
          <label>
            Beat ID
            <input
              value={editing.section ?? ""}
              onChange={(e) =>
                commitPanels(
                  ordered.map((p) =>
                    p.id === editing.id
                      ? { ...p, section: e.target.value }
                      : p,
                  ),
                )
              }
            />
          </label>
          <label>
            Teaches
            <input
              value={
                editing.direction
                  .split("\n")
                  .find((l) => l.startsWith("Teaches:"))
                  ?.replace("Teaches: ", "") ?? ""
              }
              onChange={(e) => {
                const lines = editing.direction
                  .split("\n")
                  .filter((l) => !l.startsWith("Teaches:"));
                lines.splice(1, 0, `Teaches: ${e.target.value}`);
                commitPanels(
                  ordered.map((p) =>
                    p.id === editing.id
                      ? { ...p, direction: lines.join("\n") }
                      : p,
                  ),
                );
              }}
            />
          </label>
          <label>
            Scene direction / action
            <textarea
              rows={5}
              value={editing.direction}
              onChange={(e) =>
                commitPanels(
                  ordered.map((p) =>
                    p.id === editing.id
                      ? { ...p, direction: e.target.value }
                      : p,
                  ),
                )
              }
            />
          </label>
          <label>
            Nib line
            <textarea
              rows={3}
              value={editing.lines[0]?.text ?? ""}
              onChange={(e) =>
                commitPanels(
                  ordered.map((p) =>
                    p.id === editing.id
                      ? {
                          ...p,
                          lines: [
                            {
                              ...(p.lines[0] ?? {
                                id: uid("line"),
                                speaker: "nib",
                                kind: "dialogue",
                              }),
                              text: e.target.value,
                              speaker: "nib",
                              kind: "dialogue",
                            },
                          ],
                        }
                      : p,
                  ),
                )
              }
            />
          </label>
          <label>
            Hold (seconds)
            <input
              type="number"
              step="0.5"
              value={editing.hold}
              onChange={(e) =>
                commitPanels(
                  ordered.map((p) =>
                    p.id === editing.id
                      ? { ...p, hold: Number(e.target.value) || 0 }
                      : p,
                  ),
                )
              }
            />
          </label>
          <CommentsThread
            comments={editing.comments}
            author={author}
            activePinId={highlightPinId}
            onHighlightPin={(id) => {
              setHighlightPinId(id);
              setMarkupId(editing.id);
            }}
            onChange={(comments) =>
              commitPanels(
                ordered.map((p) =>
                  p.id === editing.id ? { ...p, comments } : p,
                ),
              )
            }
          />
        </div>
      )}

      {markupPanel && (
        <MarkupEditor
          panel={markupPanel}
          author={author}
          highlightPinId={highlightPinId}
          onClose={() => setMarkupId(null)}
          onSave={(panel) => {
            commitPanels(
              ordered.map((p) => (p.id === panel.id ? panel : p)),
            );
            setMarkupId(null);
          }}
        />
      )}
    </div>
  );
}
