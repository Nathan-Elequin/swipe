"use client";

import { SPEAKER_META } from "@/lib/speakers";

export function Legend() {
  return (
    <details className="legend" open>
      <summary>Color legend</summary>
      <div className="legend-grid">
        {Object.entries(SPEAKER_META).map(([k, v]) => (
          <span key={k} style={{ background: v.bg, color: v.color }}>
            {v.label}
          </span>
        ))}
        <span className="new-mark">NEW line = proposed copy</span>
      </div>
    </details>
  );
}
