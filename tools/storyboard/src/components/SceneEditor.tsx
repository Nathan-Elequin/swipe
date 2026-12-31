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
import type {
  CharacterId,
  Framing,
  Mood,
  Scene,
  Speaker,
  StoryPanel,
} from "@/lib/types";
import { CommentsThread } from "./Comments";
import { Legend } from "./Legend";
import { MarkupEditor } from "./MarkupEditor";
import { PanelCard } from "./PanelCard";
import { SPEAKER_META } from "@/lib/speakers";

const FRAMINGS: Framing[] = [
  "wide",
  "medium",
  "close",
  "overhead",
  "two-shot",
  "insert",
];
const MOODS: Mood[] = [
  "warm",
  "ominous",
  "cozy",
  "playful",
  "uncertain",
  "determined",
  "wonder",
  "tense",
  "fond",
  "dawn",
  "neutral",
];
const CHARS: CharacterId[] = [
  "nib",
  "sprout",
  "lantern",
  "mantel",
  "map",
  "mountain",
  "abyss",
  "creature",
  "letter",
  "cabin",
  "will",
  "keys",
  "fire",
];

function blankPanel(section?: string): StoryPanel {
  return {
    id: uid("panel"),
    order: 0,
    framing: "medium",
    artNote: "New panel",
    artReuse: false,
    motion: "",
    hold: 5,
    mood: "neutral",
    direction: "",
    characters: ["nib"],
    lines: [
      {
        id: uid("line"),
        speaker: "nib",
        text: "",
        isNew: true,
        kind: "dialogue",
      },
    ],
    section,
    comments: [],
    markup: { items: [], showMarkup: true, showResolvedPins: true },
  };
}

export function SceneEditor({
  scene,
  author,
  onChange,
  onBack,
}: {
  scene: Scene;
  author: "Nathan" | "Annie";
  onChange: (scene: Scene) => void;
  onBack: () => void;
}) {
  const [editingId, setEditingId] = useState<string | null>(null);
  const [markupId, setMarkupId] = useState<string | null>(null);
  const [highlightPinId, setHighlightPinId] = useState<string | null>(null);

  const sensors = useSensors(
    useSensor(PointerSensor, { activationConstraint: { distance: 6 } }),
    useSensor(TouchSensor, {
      activationConstraint: { delay: 180, tolerance: 8 },
    }),
  );

  const runtime = useMemo(
    () => scene.panels.reduce((a, p) => a + (Number(p.hold) || 0), 0),
    [scene.panels],
  );

  const ordered = [...scene.panels].sort((a, b) => a.order - b.order);
  const editing = ordered.find((p) => p.id === editingId) ?? null;
  const markupPanel = ordered.find((p) => p.id === markupId) ?? null;

  const setPanels = (panels: StoryPanel[]) => {
    onChange({
      ...scene,
      panels: panels.map((p, i) => ({ ...p, order: i })),
    });
  };

  const onDragEnd = (event: DragEndEvent) => {
    const { active, over } = event;
    if (!over || active.id === over.id) return;
    const oldIndex = ordered.findIndex((p) => p.id === active.id);
    const newIndex = ordered.findIndex((p) => p.id === over.id);
    setPanels(arrayMove(ordered, oldIndex, newIndex));
  };

  const updatePanel = (id: string, patch: Partial<StoryPanel>) => {
    setPanels(ordered.map((p) => (p.id === id ? { ...p, ...patch } : p)));
  };

  return (
    <div className="scene-editor">
      <header className="scene-top">
        <button type="button" className="ghost" onClick={onBack}>
          ← Flowchart
        </button>
        <div>
          <h1>{scene.title}</h1>
          <p className="muted">
            {scene.status} · {scene.group} · ~{runtime.toFixed(1)}s
          </p>
        </div>
        <a className="ghost" href={`/api/export?scene=${scene.id}`}>
          Export JSON
        </a>
      </header>

      <p className="trigger">{scene.trigger}</p>
      {scene.notes && <p className="notes-box">{scene.notes}</p>}
      <p className="sources">
        {scene.sourceFiles.map((f) => (
          <code key={f}>{f}</code>
        ))}
      </p>

      <Legend />

      <div className="scene-actions">
        <button
          type="button"
          className="primary"
          onClick={() => setPanels([...ordered, blankPanel()])}
        >
          Add panel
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
                  const copy: StoryPanel = {
                    ...JSON.parse(JSON.stringify(panel)),
                    id: uid("panel"),
                    comments: [],
                  };
                  const next = [...ordered];
                  next.splice(index + 1, 0, copy);
                  setPanels(next);
                }}
                onDelete={() => {
                  if (!confirm("Delete this panel?")) return;
                  setPanels(ordered.filter((p) => p.id !== panel.id));
                }}
              />
            ))}
          </div>
        </SortableContext>
      </DndContext>

      <CommentsThread
        title="Scene comments"
        comments={scene.sceneComments}
        author={author}
        onChange={(sceneComments) => onChange({ ...scene, sceneComments })}
      />

      {editing && (
        <div className="sheet">
          <header>
            <strong>Edit panel</strong>
            <button type="button" className="ghost" onClick={() => setEditingId(null)}>
              Done
            </button>
          </header>
          <label>
            Section / movement
            <input
              value={editing.section ?? ""}
              onChange={(e) =>
                updatePanel(editing.id, {
                  section: e.target.value || undefined,
                })
              }
              placeholder="e.g. Descent"
            />
          </label>
          <div className="grid2">
            <label>
              Framing
              <select
                value={editing.framing}
                onChange={(e) =>
                  updatePanel(editing.id, {
                    framing: e.target.value as Framing,
                  })
                }
              >
                {FRAMINGS.map((f) => (
                  <option key={f}>{f}</option>
                ))}
              </select>
            </label>
            <label>
              Mood
              <select
                value={editing.mood}
                onChange={(e) =>
                  updatePanel(editing.id, { mood: e.target.value as Mood })
                }
              >
                {MOODS.map((m) => (
                  <option key={m}>{m}</option>
                ))}
              </select>
            </label>
          </div>
          <label>
            Hold (seconds)
            <input
              type="number"
              step="0.5"
              min="0"
              value={editing.hold}
              onChange={(e) =>
                updatePanel(editing.id, {
                  hold: Number(e.target.value) || 0,
                })
              }
            />
          </label>
          <label>
            Motion / effect
            <input
              value={editing.motion}
              onChange={(e) =>
                updatePanel(editing.id, { motion: e.target.value })
              }
            />
          </label>
          <label>
            Art note
            <input
              value={editing.artNote}
              onChange={(e) =>
                updatePanel(editing.id, { artNote: e.target.value })
              }
            />
          </label>
          <label>
            Art filename
            <input
              value={editing.artFilename ?? ""}
              onChange={(e) =>
                updatePanel(editing.id, { artFilename: e.target.value })
              }
            />
          </label>
          <label className="check">
            <input
              type="checkbox"
              checked={editing.artReuse !== false}
              onChange={(e) =>
                updatePanel(editing.id, { artReuse: e.target.checked })
              }
            />
            Reuse existing art
          </label>
          <label>
            Scene direction
            <textarea
              rows={2}
              value={editing.direction}
              onChange={(e) =>
                updatePanel(editing.id, { direction: e.target.value })
              }
            />
          </label>
          <fieldset>
            <legend>Characters in frame</legend>
            <div className="chip-grid">
              {CHARS.map((c) => {
                const on = editing.characters.includes(c);
                return (
                  <button
                    key={c}
                    type="button"
                    className={on ? "chip on" : "chip"}
                    onClick={() => {
                      const characters = on
                        ? editing.characters.filter((x) => x !== c)
                        : [...editing.characters, c];
                      updatePanel(editing.id, { characters });
                    }}
                  >
                    {c}
                  </button>
                );
              })}
            </div>
          </fieldset>
          <fieldset>
            <legend>Dialogue / captions</legend>
            {editing.lines.map((line, li) => (
              <div key={line.id} className="line-edit">
                <select
                  value={line.speaker}
                  onChange={(e) => {
                    const lines = editing.lines.map((l, i) =>
                      i === li
                        ? { ...l, speaker: e.target.value as Speaker }
                        : l,
                    );
                    updatePanel(editing.id, { lines });
                  }}
                >
                  {Object.entries(SPEAKER_META).map(([k, v]) => (
                    <option key={k} value={k}>
                      {v.label}
                    </option>
                  ))}
                </select>
                <label className="check">
                  <input
                    type="checkbox"
                    checked={!!line.isNew}
                    onChange={(e) => {
                      const lines = editing.lines.map((l, i) =>
                        i === li ? { ...l, isNew: e.target.checked } : l,
                      );
                      updatePanel(editing.id, { lines });
                    }}
                  />
                  NEW
                </label>
                <textarea
                  rows={2}
                  value={line.text}
                  onChange={(e) => {
                    const lines = editing.lines.map((l, i) =>
                      i === li ? { ...l, text: e.target.value } : l,
                    );
                    updatePanel(editing.id, { lines });
                  }}
                />
                <button
                  type="button"
                  className="ghost danger"
                  onClick={() =>
                    updatePanel(editing.id, {
                      lines: editing.lines.filter((l) => l.id !== line.id),
                    })
                  }
                >
                  Remove line
                </button>
              </div>
            ))}
            <button
              type="button"
              className="ghost"
              onClick={() =>
                updatePanel(editing.id, {
                  lines: [
                    ...editing.lines,
                    {
                      id: uid("line"),
                      speaker: "nib",
                      text: "",
                      isNew: true,
                      kind: "dialogue",
                    },
                  ],
                })
              }
            >
              Add line
            </button>
          </fieldset>
          <CommentsThread
            comments={editing.comments}
            author={author}
            activePinId={highlightPinId}
            onHighlightPin={(id) => {
              setHighlightPinId(id);
              setMarkupId(editing.id);
            }}
            onChange={(comments) => updatePanel(editing.id, { comments })}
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
            updatePanel(panel.id, panel);
            setMarkupId(null);
          }}
        />
      )}
    </div>
  );
}
