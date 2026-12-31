import type { Speaker } from "./types";

export const SPEAKER_META: Record<
  Speaker,
  { label: string; color: string; bg: string }
> = {
  nib: { label: "Nib", color: "#1f6b4a", bg: "#d8f3e4" },
  grandpa: { label: "Grandpa Bartleby", color: "#6b4a16", bg: "#f5e6c8" },
  narration: { label: "Narration", color: "#3d3a55", bg: "#e8e6f5" },
  caption: { label: "Caption", color: "#3d3a55", bg: "#e8e6f5" },
  direction: { label: "Scene direction", color: "#5a4632", bg: "#f0e6d8" },
  sprout: { label: "Sprout", color: "#2a5f8f", bg: "#d9ecfb" },
  other: { label: "Other", color: "#444", bg: "#eee" },
};

export const MOOD_TINT: Record<string, string> = {
  warm: "#fff0d6",
  ominous: "#1a1520",
  cozy: "#f3e2c7",
  playful: "#ffe8c8",
  uncertain: "#e8e0d4",
  determined: "#e6efe8",
  wonder: "#efe8ff",
  tense: "#2a1c24",
  fond: "#f7e7d2",
  dawn: "#ffd9b8",
  neutral: "#efe6d8",
};

export const STATUS_COLOR: Record<string, string> = {
  Existing: "#2f6f4e",
  Draft: "#b06a12",
  Planned: "#3a5f8f",
  Legacy: "#7a6a5a",
};
