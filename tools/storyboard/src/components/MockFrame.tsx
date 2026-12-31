"use client";

import type {
  CharacterId,
  CombatMock,
  Framing,
  Mood,
  PanelMarkup,
} from "@/lib/types";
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

function CombatStage({ combat }: { combat: CombatMock }) {
  return (
    <div className={`combat-stage ${combat.boss ? "boss" : ""}`}>
      <div className="combat-top">
        <div className="combat-wheel">
          {(combat.wheel.length ? combat.wheel : ["—"]).map((name) => (
            <span
              key={name}
              className={[
                "wheel-seat",
                combat.focusedMonster === name ? "focused" : "",
                combat.boss && name === combat.focusedMonster ? "boss-seat" : "",
              ]
                .filter(Boolean)
                .join(" ")}
            >
              {name}
            </span>
          ))}
        </div>
        {combat.spinVisible && <span className="spin-pill">SPIN</span>}
        {combat.moveArrows && <span className="move-pill">← Move →</span>}
      </div>
      <div className="combat-mid">
        <div className="monster-plate">
          {combat.monsterLabel || combat.focusedMonster || "—"}
        </div>
        <div className="hp-plate">HP {combat.playerHp ?? "?"}</div>
        {combat.nibPresent ? (
          <div className="sil nib combat-nib">
            <span>N</span>
          </div>
        ) : (
          <div className="nib-absent">Nib off-screen</div>
        )}
      </div>
      {combat.lootOptions && combat.lootOptions.length > 0 && (
        <div className="loot-row">
          {combat.lootOptions.map((opt) => (
            <span
              key={opt}
              className={
                combat.highlightedItem && opt.includes(combat.highlightedItem)
                  ? "loot-chip hi"
                  : "loot-chip"
              }
            >
              {opt}
            </span>
          ))}
        </div>
      )}
      <div className="combat-hand">
        {combat.hand.map((item) => (
          <span
            key={item}
            className={
              combat.highlightedItem &&
              (item === combat.highlightedItem ||
                item.startsWith(combat.highlightedItem))
                ? "hand-chip hi"
                : "hand-chip"
            }
          >
            {item}
          </span>
        ))}
      </div>
    </div>
  );
}

export function MockFrame({
  framing,
  mood,
  characters,
  combat,
  markup,
  compact,
  highlightedPinId,
  onOpenMarkup,
}: {
  framing: Framing;
  mood: Mood;
  characters: CharacterId[];
  combat?: CombatMock;
  markup?: PanelMarkup;
  compact?: boolean;
  highlightedPinId?: string | null;
  onOpenMarkup?: () => void;
}) {
  const tint = combat?.boss
    ? "linear-gradient(180deg, #5a1818 0%, #2a0e0e 100%)"
    : (MOOD_TINT[mood] ?? MOOD_TINT.neutral);
  const dark = isDark(mood) || !!combat?.boss;
  const scale = scaleFor(framing);
  const ink = dark ? "#f4e8d4" : "#2a2118";
  const soft = dark ? "#9a8a78" : "#7a6550";

  return (
    <button
      type="button"
      className={`mock-frame ${compact ? "compact" : ""} ${combat ? "has-combat" : ""}`}
      style={{ background: tint, color: ink }}
      onClick={onOpenMarkup}
      aria-label="Open frame markup"
    >
      {combat ? (
        <CombatStage combat={combat} />
      ) : (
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
      )}
      <div className="mock-labels" style={{ color: soft }}>
        {combat ? (
          <>
            <span>{combat.nibPresent ? "Nib on" : "No Nib"}</span>
            {combat.highlightedItem && <span>Highlight: {combat.highlightedItem}</span>}
            {combat.boss && <span>Boss</span>}
          </>
        ) : (
          characters.slice(0, 4).map((c) => <span key={c}>{CHAR_LABEL[c]}</span>)
        )}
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
