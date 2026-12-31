"use client";

import type { MarkupItem, MarkupPin, PanelMarkup } from "@/lib/types";

function pathFrom(points: { x: number; y: number }[]) {
  if (!points.length) return "";
  return points
    .map((p, i) => `${i === 0 ? "M" : "L"} ${p.x * 100} ${p.y * 100}`)
    .join(" ");
}

function renderItem(
  item: MarkupItem,
  highlightedPinId?: string | null,
  showResolvedPins = true,
  resolvedPinIds?: Set<string>,
) {
  if (item.type === "stroke") {
    return (
      <path
        key={item.id}
        d={pathFrom(item.points)}
        fill="none"
        stroke={item.color}
        strokeWidth={item.width}
        strokeLinecap="round"
        strokeLinejoin="round"
        vectorEffect="non-scaling-stroke"
      />
    );
  }
  if (item.type === "rect") {
    const x = Math.min(item.x1, item.x2) * 100;
    const y = Math.min(item.y1, item.y2) * 100;
    const w = Math.abs(item.x2 - item.x1) * 100;
    const h = Math.abs(item.y2 - item.y1) * 100;
    return (
      <rect
        key={item.id}
        x={x}
        y={y}
        width={w}
        height={h}
        fill="none"
        stroke={item.color}
        strokeWidth={item.width}
        vectorEffect="non-scaling-stroke"
      />
    );
  }
  if (item.type === "ellipse") {
    const cx = ((item.x1 + item.x2) / 2) * 100;
    const cy = ((item.y1 + item.y2) / 2) * 100;
    const rx = (Math.abs(item.x2 - item.x1) / 2) * 100;
    const ry = (Math.abs(item.y2 - item.y1) / 2) * 100;
    return (
      <ellipse
        key={item.id}
        cx={cx}
        cy={cy}
        rx={rx}
        ry={ry}
        fill="none"
        stroke={item.color}
        strokeWidth={item.width}
        vectorEffect="non-scaling-stroke"
      />
    );
  }
  if (item.type === "arrow") {
    const x1 = item.x1 * 100;
    const y1 = item.y1 * 100;
    const x2 = item.x2 * 100;
    const y2 = item.y2 * 100;
    const angle = Math.atan2(y2 - y1, x2 - x1);
    const head = 4;
    const ax = x2 - head * Math.cos(angle - Math.PI / 6);
    const ay = y2 - head * Math.sin(angle - Math.PI / 6);
    const bx = x2 - head * Math.cos(angle + Math.PI / 6);
    const by = y2 - head * Math.sin(angle + Math.PI / 6);
    return (
      <g key={item.id}>
        <line
          x1={x1}
          y1={y1}
          x2={x2}
          y2={y2}
          stroke={item.color}
          strokeWidth={item.width}
          vectorEffect="non-scaling-stroke"
        />
        <polyline
          points={`${ax},${ay} ${x2},${y2} ${bx},${by}`}
          fill="none"
          stroke={item.color}
          strokeWidth={item.width}
          strokeLinejoin="round"
          vectorEffect="non-scaling-stroke"
        />
      </g>
    );
  }
  if (item.type === "label") {
    return (
      <text
        key={item.id}
        x={item.x * 100}
        y={item.y * 100}
        fill={item.color}
        fontSize={item.fontSize}
        fontFamily="Georgia, serif"
      >
        {item.text}
      </text>
    );
  }
  if (item.type === "pin") {
    const pin = item as MarkupPin;
    if (!showResolvedPins && resolvedPinIds?.has(pin.id)) return null;
    const active = highlightedPinId === pin.id;
    return (
      <g key={pin.id}>
        <circle
          cx={pin.x * 100}
          cy={pin.y * 100}
          r={active ? 3.2 : 2.6}
          fill={active ? "#c45c26" : "#8b3a1a"}
          stroke="#fff8e8"
          strokeWidth={0.6}
        />
        <text
          x={pin.x * 100}
          y={pin.y * 100 + 1}
          textAnchor="middle"
          fill="#fff8e8"
          fontSize={2.4}
          fontWeight={700}
          fontFamily="system-ui, sans-serif"
        >
          {pin.number}
        </text>
      </g>
    );
  }
  return null;
}

export function MarkupOverlay({
  markup,
  highlightedPinId,
  preview,
  resolvedPinIds,
}: {
  markup: PanelMarkup;
  highlightedPinId?: string | null;
  preview?: boolean;
  resolvedPinIds?: Set<string>;
}) {
  if (!markup.showMarkup && preview) return null;
  return (
    <svg
      className={`markup-overlay ${preview ? "preview" : ""}`}
      viewBox="0 0 100 56.25"
      preserveAspectRatio="none"
      aria-hidden
    >
      {markup.items.map((item) =>
        renderItem(
          item,
          highlightedPinId,
          markup.showResolvedPins,
          resolvedPinIds,
        ),
      )}
    </svg>
  );
}
