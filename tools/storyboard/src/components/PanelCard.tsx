"use client";

import { useSortable } from "@dnd-kit/sortable";
import { CSS } from "@dnd-kit/utilities";
import type { DialogueLine, StoryPanel } from "@/lib/types";
import { SPEAKER_META } from "@/lib/speakers";
import { MockFrame } from "./MockFrame";

function LineView({ line }: { line: DialogueLine }) {
  const meta = SPEAKER_META[line.speaker] ?? SPEAKER_META.other;
  const kind = line.kind ?? "dialogue";
  return (
    <div
      className={`line-chip kind-${kind}`}
      style={{ borderColor: meta.color, background: meta.bg, color: meta.color }}
    >
      <span className="speaker">
        {kind === "direction"
          ? "DIR"
          : kind === "caption"
            ? "CAP"
            : meta.label}
        {line.isNew ? " · NEW" : ""}
      </span>
      <span className="text">{line.text}</span>
    </div>
  );
}

export function PanelCard({
  panel,
  index,
  highlightedPinId,
  onOpen,
  onMarkup,
  onDuplicate,
  onDelete,
}: {
  panel: StoryPanel;
  index: number;
  highlightedPinId?: string | null;
  onOpen: () => void;
  onMarkup: () => void;
  onDuplicate: () => void;
  onDelete: () => void;
}) {
  const { attributes, listeners, setNodeRef, transform, transition, isDragging } =
    useSortable({ id: panel.id });

  const style = {
    transform: CSS.Transform.toString(transform),
    transition,
    opacity: isDragging ? 0.85 : 1,
  };

  const openComments = panel.comments.filter((c) => !c.resolved).length;
  const markupCount = panel.markup?.items?.length ?? 0;

  return (
    <article
      ref={setNodeRef}
      style={style}
      className={`panel-card ${isDragging ? "dragging" : ""}`}
    >
      {panel.section && <div className="section-tag">{panel.section}</div>}
      <div className="panel-head">
        <button
          type="button"
          className="drag-handle"
          aria-label="Drag to reorder"
          {...attributes}
          {...listeners}
        >
          ⋮⋮
        </button>
        <strong>#{index + 1}</strong>
        <span className="hold">{panel.hold}s</span>
        {openComments > 0 && <span className="badge">{openComments}</span>}
        {markupCount > 0 && (
          <span className="badge muted-badge">{markupCount} marks</span>
        )}
        <div className="spacer" />
        <button type="button" className="ghost" onClick={onMarkup}>
          Mark up
        </button>
        <button type="button" className="ghost" onClick={onDuplicate}>
          Dup
        </button>
        <button type="button" className="ghost danger" onClick={onDelete}>
          Del
        </button>
      </div>
      <MockFrame
        framing={panel.framing}
        mood={panel.mood}
        characters={panel.characters}
        combat={panel.combat}
        markup={panel.markup}
        highlightedPinId={highlightedPinId}
        onOpenMarkup={onMarkup}
      />
      <button type="button" className="panel-body-btn" onClick={onOpen}>
        <div className="meta-row">
          <span>{panel.mood}</span>
          <span>{panel.motion || "no motion"}</span>
        </div>
        {panel.direction && (
          <p className="direction">{panel.direction}</p>
        )}
        <div className="lines">
          {panel.lines.map((l) => (
            <LineView key={l.id} line={l} />
          ))}
        </div>
        <p className="art-note">
          {panel.artReuse === false ? "New art" : "Reuse"} · {panel.artNote}
          {panel.artFilename ? ` · ${panel.artFilename}` : ""}
        </p>
      </button>
    </article>
  );
}
