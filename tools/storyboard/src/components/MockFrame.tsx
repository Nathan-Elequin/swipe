"use client";

import type { CharacterId, Framing, Mood, PanelMarkup } from "@/lib/types";
import { MOOD_TINT } from "@/lib/speakers";
import { MarkupOverlay } from "./MarkupOverlay";

const CHAR_LABEL: Record<CharacterId, string> = {
  nib: "Nib",
  sprout: "Sprout",
  lantern: "Lantern",
  mantel: "Mantel",
  map: "Map",
  mountain: "Mt. Grumblegut",
  abyss: "Abyss",
  creature: "Keeper",
  letter: "Letter",
  cabin: "Cabin",
  will: "Will",
  keys: "Keys",
  fire: "Fire",
};

function scaleFor(framing: Framing): number {
  switch (framing) {
    case "wide":
      return 0.72;
    case "medium":
      return 0.9;
    case "close":
      return 1.18;
    case "overhead":
      return 0.8;
    case "two-shot":
      return 0.95;
    case "insert":
      return 1.05;
    default:
      return 0.9;
  }
}

function isDark(mood: Mood): boolean {
  return mood === "ominous" || mood === "tense";
}

export function MockFrame({
  framing,
  mood,
  characters,
  markup,
  compact,
  highlightedPinId,
  onOpenMarkup,
}: {
  framing: Framing;
  mood: Mood;
  characters: CharacterId[];
  markup?: PanelMarkup;
  compact?: boolean;
  highlightedPinId?: string | null;
  onOpenMarkup?: () => void;
}) {
  const tint = MOOD_TINT[mood] ?? MOOD_TINT.neutral;
  const dark = isDark(mood);
  const scale = scaleFor(framing);
  const ink = dark ? "#f4e8d4" : "#2a2118";
  const soft = dark ? "#9a8a78" : "#7a6550";

  return (
    <button
      type="button"
      className={`mock-frame ${compact ? "compact" : ""}`}
      style={{ background: tint, color: ink }}
      onClick={onOpenMarkup}
      aria-label="Open frame markup"
    >
      <div className="mock-stage" style={{ transform: `scale(${scale})` }}>
        {framing === "overhead" && <div className="mock-overhead-ring" />}
        {characters.includes("mountain") && (
          <div className="sil mountain" style={{ borderBottomColor: soft }} />
        )}
        {characters.includes("cabin") && <div className="sil cabin" />}
        {characters.includes("mantel") && <div className="sil mantel" />}
        {characters.includes("fire") && <div className="sil fire" />}
        {characters.includes("map") && <div className="sil map" />}
        {characters.includes("abyss") && <div className="sil abyss" />}
        {characters.includes("creature") && <div className="sil creature" />}
        {characters.includes("will") && <div className="sil will" />}
        {characters.includes("letter") && <div className="sil letter" />}
        {characters.includes("keys") && <div className="sil keys" />}
        {characters.includes("nib") && (
          <div className="sil nib">
            <span>N</span>
          </div>
        )}
        {characters.includes("sprout") && (
          <div className="sil sprout">
            <span>S</span>
          </div>
        )}
        {characters.includes("lantern") && (
          <div className={`sil lantern ${dark ? "glow-dark" : "glow"}`}>
            <span>★</span>
          </div>
        )}
        {!characters.length && (
          <div className="sil empty" style={{ color: soft }}>
            empty frame
          </div>
        )}
      </div>
      <div className="mock-labels" style={{ color: soft }}>
        {characters.slice(0, 4).map((c) => (
          <span key={c}>{CHAR_LABEL[c]}</span>
        ))}
        <span className="framing-tag">{framing}</span>
      </div>
      {markup && markup.showMarkup !== false && (
        <MarkupOverlay
          markup={markup}
          highlightedPinId={highlightedPinId}
          preview
        />
      )}
      {!compact && <span className="markup-cue">Tap to mark up</span>}
    </button>
  );
}
