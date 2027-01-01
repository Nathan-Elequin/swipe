"use client";

import { useMemo, useRef, useState } from "react";
import type { Scene, SceneGroup, SceneStatus } from "@/lib/types";
import { STATUS_COLOR } from "@/lib/speakers";

const GROUPS: SceneGroup[] = [
  "Arrival & Inheritance",
  "Tutorial",
  "Biome Journey",
  "Lantern Quest",
  "Endings",
  "Cabin/Gazette",
  "Legacy",
];

export function Flowchart({
  scenes,
  filterStatus,
  filterSpeaker,
  query,
  onOpen,
  tutorialTrackTitles,
}: {
  scenes: Scene[];
  filterStatus: SceneStatus | "All";
  filterSpeaker: string;
  query: string;
  onOpen: (id: string) => void;
  /** Shown on the Tutorial node so the switch includes proposed tracks. */
  tutorialTrackTitles?: string[];
}) {
  const [zoom, setZoom] = useState(0.55);
  const [pan, setPan] = useState({ x: 12, y: 12 });
  const drag = useRef<{ x: number; y: number; px: number; py: number } | null>(
    null,
  );
  const pointers = useRef<Map<number, { x: number; y: number }>>(new Map());
  const pinch = useRef<{ dist: number; zoom: number } | null>(null);

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    return scenes.filter((s) => {
      if (filterStatus !== "All" && s.status !== filterStatus) return false;
      if (filterSpeaker !== "All") {
        const has = s.panels.some((p) =>
          p.lines.some((l) => l.speaker === filterSpeaker),
        );
        if (!has) return false;
      }
      if (!q) return true;
      const blob = [
        s.title,
        s.trigger,
        ...s.panels.flatMap((p) => [
          p.direction,
          ...p.lines.map((l) => l.text),
        ]),
      ]
        .join(" ")
        .toLowerCase();
      return blob.includes(q);
    });
  }, [scenes, filterStatus, filterSpeaker, query]);

  const byId = useMemo(
    () => Object.fromEntries(scenes.map((s) => [s.id, s])),
    [scenes],
  );

  const edges = filtered.flatMap((s) =>
    s.edges
      .filter((e) => byId[e.to])
      .map((e) => ({
        from: s,
        to: byId[e.to],
        label: e.label,
        branch: e.branch,
      })),
  );

  const width = Math.max(
    900,
    ...filtered.map((s) => s.flowchart.x + 220),
  );
  const height = Math.max(
    700,
    ...filtered.map((s) => s.flowchart.y + 140),
  );

  return (
    <div className="flow-wrap">
      <div className="flow-toolbar">
        <button type="button" onClick={() => setZoom((z) => Math.max(0.3, z - 0.1))}>
          −
        </button>
        <span>{Math.round(zoom * 100)}%</span>
        <button type="button" onClick={() => setZoom((z) => Math.min(1.4, z + 0.1))}>
          +
        </button>
        <button
          type="button"
          onClick={() => {
            setZoom(0.55);
            setPan({ x: 12, y: 12 });
          }}
        >
          Reset view
        </button>
      </div>
      <div
        className="flow-canvas"
        onPointerDown={(e) => {
          (e.target as HTMLElement).setPointerCapture?.(e.pointerId);
          pointers.current.set(e.pointerId, { x: e.clientX, y: e.clientY });
          if (pointers.current.size === 2) {
            const pts = [...pointers.current.values()];
            pinch.current = {
              dist: Math.hypot(pts[0].x - pts[1].x, pts[0].y - pts[1].y),
              zoom,
            };
            drag.current = null;
            return;
          }
          drag.current = {
            x: e.clientX,
            y: e.clientY,
            px: pan.x,
            py: pan.y,
          };
        }}
        onPointerMove={(e) => {
          pointers.current.set(e.pointerId, { x: e.clientX, y: e.clientY });
          if (pointers.current.size === 2 && pinch.current) {
            const pts = [...pointers.current.values()];
            const dist = Math.hypot(pts[0].x - pts[1].x, pts[0].y - pts[1].y);
            setZoom(
              Math.min(
                1.4,
                Math.max(0.3, (pinch.current.zoom * dist) / pinch.current.dist),
              ),
            );
            return;
          }
          if (!drag.current) return;
          setPan({
            x: drag.current.px + (e.clientX - drag.current.x),
            y: drag.current.py + (e.clientY - drag.current.y),
          });
        }}
        onPointerUp={(e) => {
          pointers.current.delete(e.pointerId);
          if (pointers.current.size < 2) pinch.current = null;
          drag.current = null;
        }}
      >
        <div
          className="flow-world"
          style={{
            width,
            height,
            transform: `translate(${pan.x}px, ${pan.y}px) scale(${zoom})`,
          }}
        >
          <svg className="flow-edges" width={width} height={height}>
            {edges.map((e, i) => {
              const x1 = e.from.flowchart.x + 100;
              const y1 = e.from.flowchart.y + 44;
              const x2 = e.to.flowchart.x + 100;
              const y2 = e.to.flowchart.y + 10;
              const midY = (y1 + y2) / 2;
              const color =
                e.branch === "true"
                  ? "#2f6f4e"
                  : e.branch === "missing"
                    ? "#b06a12"
                    : "#8a7358";
              return (
                <g key={`${e.from.id}-${e.to.id}-${i}`}>
                  <path
                    d={`M ${x1} ${y1} C ${x1} ${midY}, ${x2} ${midY}, ${x2} ${y2}`}
                    stroke={color}
                    strokeWidth={2}
                    fill="none"
                    markerEnd="url(#arrow)"
                  />
                  <text
                    x={(x1 + x2) / 2}
                    y={midY - 4}
                    textAnchor="middle"
                    className="edge-label"
                  >
                    {e.label.length > 42 ? `${e.label.slice(0, 40)}…` : e.label}
                  </text>
                </g>
              );
            })}
            <defs>
              <marker
                id="arrow"
                markerWidth="8"
                markerHeight="8"
                refX="6"
                refY="3"
                orient="auto"
              >
                <path d="M0,0 L6,3 L0,6 Z" fill="#8a7358" />
              </marker>
            </defs>
          </svg>
          {GROUPS.map((g) => {
            const nodes = filtered.filter((s) => s.group === g);
            if (!nodes.length) return null;
            const minX = Math.min(...nodes.map((n) => n.flowchart.x)) - 16;
            const minY = Math.min(...nodes.map((n) => n.flowchart.y)) - 28;
            const maxX = Math.max(...nodes.map((n) => n.flowchart.x)) + 216;
            const maxY = Math.max(...nodes.map((n) => n.flowchart.y)) + 100;
            return (
              <div
                key={g}
                className="flow-group"
                style={{
                  left: minX,
                  top: minY,
                  width: maxX - minX,
                  height: maxY - minY,
                }}
              >
                <span>{g}</span>
              </div>
            );
          })}
          {filtered.map((s) => (
            <button
              key={s.id}
              type="button"
              className="flow-node"
              style={{
                left: s.flowchart.x,
                top: s.flowchart.y,
                borderColor: STATUS_COLOR[s.status],
              }}
              onClick={(e) => {
                e.stopPropagation();
                onOpen(s.id);
              }}
            >
              <span
                className="status-pill"
                style={{ background: STATUS_COLOR[s.status] }}
              >
                {s.status}
              </span>
              <strong>{s.title}</strong>
              <em>
                {s.id === "tutorial" && tutorialTrackTitles?.length
                  ? `${tutorialTrackTitles.length} tracks`
                  : `${s.panels.length} panels · ${s.panels.reduce((a, p) => a + p.hold, 0).toFixed(0)}s`}
              </em>
              {s.id === "tutorial" && tutorialTrackTitles && tutorialTrackTitles.length > 0 && (
                <span className="track-switch">
                  Switch: {tutorialTrackTitles.join(" · ")}
                </span>
              )}
            </button>
          ))}
        </div>
      </div>
    </div>
  );
}
