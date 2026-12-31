"use client";

import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { uid } from "@/lib/ids";
import type {
  MarkupPin,
  MarkupShape,
  MarkupStroke,
  MarkupTool,
  PanelComment,
  PanelMarkup,
  StoryPanel,
} from "@/lib/types";
import { MockFrame } from "./MockFrame";
import { MarkupOverlay } from "./MarkupOverlay";

const COLORS = ["#c45c26", "#1f6b4a", "#2a5f8f", "#fff8e8", "#1a120c"];
const WIDTHS = [2, 4, 7];

type Draft =
  | { kind: "stroke"; item: MarkupStroke }
  | { kind: "shape"; item: MarkupShape }
  | null;

function cloneMarkup(m: PanelMarkup): PanelMarkup {
  return JSON.parse(JSON.stringify(m));
}

export function MarkupEditor({
  panel,
  author,
  onClose,
  onSave,
  highlightPinId,
}: {
  panel: StoryPanel;
  author: "Nathan" | "Annie";
  onClose: () => void;
  onSave: (panel: StoryPanel) => void;
  highlightPinId?: string | null;
}) {
  const [markup, setMarkup] = useState<PanelMarkup>(() =>
    cloneMarkup(
      panel.markup ?? { items: [], showMarkup: true, showResolvedPins: true },
    ),
  );
  const [comments, setComments] = useState<PanelComment[]>([
    ...(panel.comments ?? []),
  ]);
  const [tool, setTool] = useState<MarkupTool>("pen");
  const [color, setColor] = useState(COLORS[0]);
  const [width, setWidth] = useState(WIDTHS[1]);
  const [past, setPast] = useState<PanelMarkup[]>([]);
  const [future, setFuture] = useState<PanelMarkup[]>([]);
  const [draft, setDraft] = useState<Draft>(null);
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [activePinId, setActivePinId] = useState<string | null>(
    highlightPinId ?? null,
  );
  const [pinDraft, setPinDraft] = useState<{
    x: number;
    y: number;
    text: string;
  } | null>(null);
  const [labelDraft, setLabelDraft] = useState<{
    x: number;
    y: number;
    text: string;
  } | null>(null);
  const [zoom, setZoom] = useState(1);
  const [pan, setPan] = useState({ x: 0, y: 0 });
  const stageRef = useRef<HTMLDivElement>(null);
  const pointers = useRef<Map<number, { x: number; y: number }>>(new Map());
  const pinch = useRef<{ dist: number; zoom: number } | null>(null);
  const drawing = useRef(false);
  const dragSelect = useRef<{
    id: string;
    startX: number;
    startY: number;
    ox: number;
    oy: number;
  } | null>(null);

  const resolvedPinIds = useMemo(() => {
    const set = new Set<string>();
    for (const c of comments) {
      if (c.resolved && c.pinId) set.add(c.pinId);
    }
    return set;
  }, [comments]);

  const pushHistory = useCallback((next: PanelMarkup) => {
    setPast((p) => [...p.slice(-30), cloneMarkup(markup)]);
    setFuture([]);
    setMarkup(next);
  }, [markup]);

  const undo = () => {
    setPast((p) => {
      if (!p.length) return p;
      const prev = p[p.length - 1];
      setFuture((f) => [cloneMarkup(markup), ...f]);
      setMarkup(prev);
      return p.slice(0, -1);
    });
  };

  const redo = () => {
    setFuture((f) => {
      if (!f.length) return f;
      const [next, ...rest] = f;
      setPast((p) => [...p, cloneMarkup(markup)]);
      setMarkup(next);
      return rest;
    });
  };

  const normPoint = (clientX: number, clientY: number) => {
    const el = stageRef.current;
    if (!el) return { x: 0, y: 0 };
    const r = el.getBoundingClientRect();
    const x = (clientX - r.left) / r.width;
    const y = (clientY - r.top) / r.height;
    return {
      x: Math.min(1, Math.max(0, x)),
      y: Math.min(1, Math.max(0, y)),
    };
  };

  const hitTest = (x: number, y: number): string | null => {
    for (let i = markup.items.length - 1; i >= 0; i--) {
      const item = markup.items[i];
      if (item.type === "pin") {
        const d = Math.hypot(item.x - x, item.y - y);
        if (d < 0.04) return item.id;
      } else if (item.type === "label") {
        if (Math.abs(item.x - x) < 0.08 && Math.abs(item.y - y) < 0.05)
          return item.id;
      } else if (item.type === "stroke") {
        for (const p of item.points) {
          if (Math.hypot(p.x - x, p.y - y) < 0.03) return item.id;
        }
      } else {
        const minx = Math.min(item.x1, item.x2) - 0.02;
        const maxx = Math.max(item.x1, item.x2) + 0.02;
        const miny = Math.min(item.y1, item.y2) - 0.02;
        const maxy = Math.max(item.y1, item.y2) + 0.02;
        if (x >= minx && x <= maxx && y >= miny && y <= maxy) return item.id;
      }
    }
    return null;
  };

  const eraseNear = (x: number, y: number) => {
    const nextItems = markup.items.filter((item) => {
      if (item.type === "stroke") {
        return !item.points.some((p) => Math.hypot(p.x - x, p.y - y) < 0.035);
      }
      if (item.type === "pin" || item.type === "label") {
        return Math.hypot(item.x - x, item.y - y) >= 0.04;
      }
      const cx = (item.x1 + item.x2) / 2;
      const cy = (item.y1 + item.y2) / 2;
      return Math.hypot(cx - x, cy - y) >= 0.05;
    });
    if (nextItems.length !== markup.items.length) {
      pushHistory({ ...markup, items: nextItems });
    }
  };

  const onPointerDown = (e: React.PointerEvent) => {
    (e.target as HTMLElement).setPointerCapture?.(e.pointerId);
    pointers.current.set(e.pointerId, { x: e.clientX, y: e.clientY });
    if (pointers.current.size === 2) {
      const pts = [...pointers.current.values()];
      pinch.current = {
        dist: Math.hypot(pts[0].x - pts[1].x, pts[0].y - pts[1].y),
        zoom,
      };
      drawing.current = false;
      return;
    }
    const p = normPoint(e.clientX, e.clientY);
    if (tool === "select") {
      const id = hitTest(p.x, p.y);
      setSelectedId(id);
      if (id) {
        const item = markup.items.find((i) => i.id === id);
        if (item?.type === "pin") setActivePinId(item.id);
        dragSelect.current = {
          id,
          startX: p.x,
          startY: p.y,
          ox: p.x,
          oy: p.y,
        };
      }
      return;
    }
    if (tool === "eraser") {
      eraseNear(p.x, p.y);
      drawing.current = true;
      return;
    }
    if (tool === "pin") {
      setPinDraft({ x: p.x, y: p.y, text: "" });
      return;
    }
    if (tool === "label") {
      setLabelDraft({ x: p.x, y: p.y, text: "" });
      return;
    }
    drawing.current = true;
    if (tool === "pen") {
      setDraft({
        kind: "stroke",
        item: {
          id: uid("stroke"),
          type: "stroke",
          color,
          width,
          points: [p],
        },
      });
    } else {
      setDraft({
        kind: "shape",
        item: {
          id: uid("shape"),
          type: tool as MarkupShape["type"],
          color,
          width,
          x1: p.x,
          y1: p.y,
          x2: p.x,
          y2: p.y,
        },
      });
    }
  };

  const onPointerMove = (e: React.PointerEvent) => {
    pointers.current.set(e.pointerId, { x: e.clientX, y: e.clientY });
    if (pointers.current.size === 2 && pinch.current) {
      const pts = [...pointers.current.values()];
      const dist = Math.hypot(pts[0].x - pts[1].x, pts[0].y - pts[1].y);
      const next = Math.min(
        3,
        Math.max(1, (pinch.current.zoom * dist) / pinch.current.dist),
      );
      setZoom(next);
      return;
    }
    const p = normPoint(e.clientX, e.clientY);
    if (tool === "select" && dragSelect.current) {
      const dx = p.x - dragSelect.current.ox;
      const dy = p.y - dragSelect.current.oy;
      dragSelect.current.ox = p.x;
      dragSelect.current.oy = p.y;
      setMarkup((m) => ({
        ...m,
        items: m.items.map((item) => {
          if (item.id !== dragSelect.current!.id) return item;
          if (item.type === "stroke") {
            return {
              ...item,
              points: item.points.map((pt) => ({
                x: pt.x + dx,
                y: pt.y + dy,
              })),
            };
          }
          if (item.type === "pin" || item.type === "label") {
            return { ...item, x: item.x + dx, y: item.y + dy };
          }
          return {
            ...item,
            x1: item.x1 + dx,
            y1: item.y1 + dy,
            x2: item.x2 + dx,
            y2: item.y2 + dy,
          };
        }),
      }));
      return;
    }
    if (!drawing.current) return;
    if (tool === "eraser") {
      eraseNear(p.x, p.y);
      return;
    }
    setDraft((d) => {
      if (!d) return d;
      if (d.kind === "stroke") {
        return {
          kind: "stroke",
          item: { ...d.item, points: [...d.item.points, p] },
        };
      }
      return {
        kind: "shape",
        item: { ...d.item, x2: p.x, y2: p.y },
      };
    });
  };

  const onPointerUp = (e: React.PointerEvent) => {
    pointers.current.delete(e.pointerId);
    if (pointers.current.size < 2) pinch.current = null;
    if (dragSelect.current) {
      dragSelect.current = null;
      // commit select move into history
      pushHistory(markup);
      return;
    }
    if (!drawing.current) return;
    drawing.current = false;
    if (draft) {
      pushHistory({
        ...markup,
        items: [...markup.items, draft.item],
      });
      setDraft(null);
    }
  };

  const deleteSelected = () => {
    if (!selectedId) return;
    const pin = markup.items.find(
      (i) => i.id === selectedId && i.type === "pin",
    ) as MarkupPin | undefined;
    pushHistory({
      ...markup,
      items: markup.items.filter((i) => i.id !== selectedId),
    });
    if (pin) {
      setComments((cs) => cs.filter((c) => c.pinId !== pin.id));
    }
    setSelectedId(null);
  };

  const commitPin = () => {
    if (!pinDraft || !pinDraft.text.trim()) {
      setPinDraft(null);
      return;
    }
    const number =
      markup.items.filter((i) => i.type === "pin").length + 1;
    const commentId = uid("cmt");
    const pinId = uid("pin");
    const comment: PanelComment = {
      id: commentId,
      author,
      body: pinDraft.text.trim(),
      createdAt: new Date().toISOString(),
      pinId,
      replies: [],
    };
    const pin: MarkupPin = {
      id: pinId,
      type: "pin",
      x: pinDraft.x,
      y: pinDraft.y,
      number,
      commentId,
    };
    pushHistory({ ...markup, items: [...markup.items, pin] });
    setComments((c) => [...c, comment]);
    setActivePinId(pinId);
    setPinDraft(null);
    setTool("select");
  };

  const commitLabel = () => {
    if (!labelDraft || !labelDraft.text.trim()) {
      setLabelDraft(null);
      return;
    }
    pushHistory({
      ...markup,
      items: [
        ...markup.items,
        {
          id: uid("label"),
          type: "label",
          text: labelDraft.text.trim(),
          color,
          x: labelDraft.x,
          y: labelDraft.y,
          fontSize: 4.5,
        },
      ],
    });
    setLabelDraft(null);
    setTool("select");
  };

  const saveAndClose = () => {
    onSave({
      ...panel,
      markup,
      comments,
    });
    onClose();
  };

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key === "z") {
        e.preventDefault();
        if (e.shiftKey) redo();
        else undo();
      }
      if (e.key === "Escape") onClose();
      if (e.key === "Backspace" || e.key === "Delete") deleteSelected();
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [markup, selectedId, past, future]);

  const liveMarkup: PanelMarkup = {
    ...markup,
    items: draft ? [...markup.items, draft.item] : markup.items,
  };

  return (
    <div className="markup-modal">
      <header className="markup-top">
        <button type="button" className="ghost" onClick={onClose}>
          Cancel
        </button>
        <strong>Frame markup</strong>
        <button type="button" className="primary" onClick={saveAndClose}>
          Save
        </button>
      </header>

      <div className="markup-tools">
        {(
          [
            ["pen", "Pen"],
            ["arrow", "Arrow"],
            ["rect", "Box"],
            ["ellipse", "Oval"],
            ["label", "Text"],
            ["pin", "Pin"],
            ["select", "Move"],
            ["eraser", "Erase"],
          ] as const
        ).map(([t, label]) => (
          <button
            key={t}
            type="button"
            className={tool === t ? "tool on" : "tool"}
            onClick={() => setTool(t)}
          >
            {label}
          </button>
        ))}
      </div>

      <div className="markup-tools secondary">
        {COLORS.map((c) => (
          <button
            key={c}
            type="button"
            className={color === c ? "swatch on" : "swatch"}
            style={{ background: c }}
            onClick={() => setColor(c)}
            aria-label={c}
          />
        ))}
        {WIDTHS.map((w) => (
          <button
            key={w}
            type="button"
            className={width === w ? "tool on" : "tool"}
            onClick={() => setWidth(w)}
          >
            {w}px
          </button>
        ))}
        <button type="button" className="tool" onClick={undo}>
          Undo
        </button>
        <button type="button" className="tool" onClick={redo}>
          Redo
        </button>
        <button type="button" className="tool" onClick={deleteSelected}>
          Del
        </button>
        <button
          type="button"
          className="tool"
          onClick={() =>
            setMarkup((m) => ({ ...m, showMarkup: !m.showMarkup }))
          }
        >
          {markup.showMarkup ? "Hide ink" : "Show ink"}
        </button>
        <button
          type="button"
          className="tool"
          onClick={() =>
            setMarkup((m) => ({
              ...m,
              showResolvedPins: !m.showResolvedPins,
            }))
          }
        >
          {markup.showResolvedPins ? "Hide ✓ pins" : "Show ✓ pins"}
        </button>
      </div>

      <div className="markup-viewport">
        <div
          className="markup-zoom-layer"
          style={{
            transform: `translate(${pan.x}px, ${pan.y}px) scale(${zoom})`,
          }}
        >
          <div
            ref={stageRef}
            className="markup-stage"
            onPointerDown={onPointerDown}
            onPointerMove={onPointerMove}
            onPointerUp={onPointerUp}
            onPointerCancel={onPointerUp}
          >
            <div className="markup-base" aria-hidden>
              <MockFrame
                framing={panel.framing}
                mood={panel.mood}
                characters={panel.characters}
                combat={panel.combat}
                compact
              />
            </div>
            {markup.showMarkup && (
              <MarkupOverlay
                markup={liveMarkup}
                highlightedPinId={activePinId}
                resolvedPinIds={resolvedPinIds}
              />
            )}
            {selectedId && (
              <div className="selected-hint">Selected · drag to move</div>
            )}
          </div>
        </div>
      </div>

      <div className="markup-zoom-bar">
        <button type="button" onClick={() => setZoom((z) => Math.max(1, z - 0.25))}>
          −
        </button>
        <span>{Math.round(zoom * 100)}%</span>
        <button type="button" onClick={() => setZoom((z) => Math.min(3, z + 0.25))}>
          +
        </button>
        <button
          type="button"
          onClick={() => {
            setZoom(1);
            setPan({ x: 0, y: 0 });
          }}
        >
          Reset
        </button>
      </div>

      <div className="markup-comments">
        <h3>Pins & comments</h3>
        {comments.filter((c) => c.pinId).length === 0 && (
          <p className="muted">Tap Pin, then tap the frame to drop a note.</p>
        )}
        {comments
          .filter((c) => c.pinId)
          .map((c) => {
            const pin = markup.items.find(
              (i) => i.type === "pin" && i.id === c.pinId,
            ) as MarkupPin | undefined;
            return (
              <button
                key={c.id}
                type="button"
                className={
                  activePinId === c.pinId ? "pin-cmt active" : "pin-cmt"
                }
                onClick={() => setActivePinId(c.pinId ?? null)}
              >
                <span className="pin-num">{pin?.number ?? "?"}</span>
                <span>
                  <strong>{c.author}</strong> · {c.body}
                  {c.resolved ? " ✓" : ""}
                </span>
              </button>
            );
          })}
      </div>

      {pinDraft && (
        <div className="draft-sheet">
          <h3>Pin comment</h3>
          <textarea
            autoFocus
            rows={3}
            value={pinDraft.text}
            onChange={(e) =>
              setPinDraft({ ...pinDraft, text: e.target.value })
            }
            placeholder="What should change here?"
          />
          <div className="row">
            <button type="button" className="ghost" onClick={() => setPinDraft(null)}>
              Cancel
            </button>
            <button type="button" className="primary" onClick={commitPin}>
              Drop pin
            </button>
          </div>
        </div>
      )}

      {labelDraft && (
        <div className="draft-sheet">
          <h3>Text label</h3>
          <input
            autoFocus
            value={labelDraft.text}
            onChange={(e) =>
              setLabelDraft({ ...labelDraft, text: e.target.value })
            }
            placeholder="Label on frame"
          />
          <div className="row">
            <button
              type="button"
              className="ghost"
              onClick={() => setLabelDraft(null)}
            >
              Cancel
            </button>
            <button type="button" className="primary" onClick={commitLabel}>
              Place
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
