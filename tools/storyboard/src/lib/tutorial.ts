import seed from "./tutorial-versions.json";
import type {
  TutorialBeatLine,
  TutorialTrackId,
  TutorialTracksDoc,
} from "./types";
import { uid } from "./ids";
import type { CharacterId, Framing, Mood, StoryPanel } from "./types";

const TRACK_IDS: TutorialTrackId[] = [
  "shortened_guided",
  "original_long",
  "popin",
  "proposed_short",
];

export function defaultTutorialTracks(): TutorialTracksDoc {
  const raw = seed as unknown as TutorialTracksDoc & {
    versions: Record<string, TutorialBeatLine[]>;
    meta: Record<string, TutorialTracksDoc["meta"][TutorialTrackId]>;
  };
  return {
    activeTrack: "shortened_guided",
    meta: raw.meta as TutorialTracksDoc["meta"],
    versions: {
      shortened_guided: raw.versions.shortened_guided ?? [],
      original_long: raw.versions.original_long ?? [],
      popin: raw.versions.popin ?? [],
      proposed_short: raw.versions.proposed_short ?? [],
    },
    visuals: raw.visuals ?? {},
    cutKeysLongToShort: raw.cutKeysLongToShort ?? [],
    note: raw.note,
  };
}

export function normalizeTutorial(
  raw?: TutorialTracksDoc | null,
): TutorialTracksDoc {
  const base = defaultTutorialTracks();
  if (!raw) return base;
  const versions = { ...base.versions };
  for (const id of TRACK_IDS) {
    if (Array.isArray(raw.versions?.[id])) {
      versions[id] = raw.versions[id].map((b) => ({
        ...b,
        teaches: b.teaches || "Story / continue",
        allow: b.allow ?? [],
        desk_notes: b.desk_notes ?? {},
      }));
    }
  }
  const meta = { ...base.meta, ...(raw.meta ?? {}) } as TutorialTracksDoc["meta"];
  for (const id of TRACK_IDS) {
    const lines = versions[id];
    meta[id] = {
      ...meta[id],
      id,
      lineCount: lines.length,
      beatCount: new Set(lines.map((l) => l.beat)).size,
      spokenCount: lines.filter((l) => l.text.trim()).length,
      autoSpinCount: lines.filter((l) => l.wait === "auto_spin").length,
    };
  }
  return {
    activeTrack: TRACK_IDS.includes(raw.activeTrack)
      ? raw.activeTrack
      : "shortened_guided",
    meta,
    versions,
    visuals: { ...base.visuals, ...(raw.visuals ?? {}) },
    cutKeysLongToShort: raw.cutKeysLongToShort ?? base.cutKeysLongToShort,
    note: raw.note ?? base.note,
  };
}

export function importTrack(
  doc: TutorialTracksDoc,
  trackId: TutorialTrackId,
  lines: TutorialBeatLine[],
): TutorialTracksDoc {
  const next = normalizeTutorial({
    ...doc,
    versions: { ...doc.versions, [trackId]: lines },
  });
  next.activeTrack = trackId;
  return next;
}

function framingFor(b: TutorialBeatLine): Framing {
  if (b.focus.includes("item") || b.wait.startsWith("item:")) return "close";
  if (b.focus === "wheel" || b.force) return "wide";
  if (b.wait === "choice") return "medium";
  return "medium";
}

function moodFor(b: TutorialBeatLine): Mood {
  if (b.text.toLowerCase().includes("huge mistake")) return "tense";
  if (b.teaches.includes("Will") || b.teaches.includes("Lantern")) return "fond";
  if (b.wait === "choice") return "uncertain";
  if (b.force || b.focus === "wheel") return "ominous";
  return "playful";
}

function charactersFor(b: TutorialBeatLine): CharacterId[] {
  const chars: CharacterId[] = ["nib"];
  if (b.focus.includes("item") || b.focus === "hotbar") chars.push("sprout");
  if (b.force || b.focus === "wheel") chars.push("sprout");
  if (b.teaches.includes("Lantern")) chars.push("lantern", "mantel");
  if (b.teaches.includes("Will")) chars.push("will");
  return chars;
}

/** One storyboard panel per tutorial line (beat ID visible). */
export function beatsToPanels(lines: TutorialBeatLine[]): StoryPanel[] {
  return lines.map((b, i) => {
    const direction =
      b.direction ||
      [
        `Beat ${b.beat} · line ${b.line}`,
        b.teaches ? `Teaches: ${b.teaches}` : "",
        b.branch ? `Branch: ${b.branch}` : "",
        b.allow?.length ? `Allow: ${b.allow.join(", ")}` : "",
        b.desk_notes?.highlight ? `Highlight: ${b.desk_notes.highlight}` : "",
        b.desk_notes?.click ? `Click: ${b.desk_notes.click}` : "",
        b.wait === "continue"
          ? "Player advances with Next / click"
          : `Player action: ${b.wait}${b.focus ? ` on ${b.focus}` : ""}`,
      ]
        .filter(Boolean)
        .join("\n");
    return {
      id: uid(`tut_${b.beat}_${b.line}`),
      order: i,
      framing: b.framing ?? framingFor(b),
      artNote: [
        b.focus && `focus:${b.focus}`,
        b.wait && `wait:${b.wait}`,
        b.force && `force:${b.force}`,
        b.rig && `rig:${b.rig}`,
      ]
        .filter(Boolean)
        .join(" · "),
      artReuse: true,
      artFilename: `tutorial/${b.beat}`,
      motion: b.wait === "auto_spin" ? "auto_spin" : "",
      hold: b.hold ?? (b.wait === "continue" ? 3 : 4),
      mood: b.mood ?? moodFor(b),
      direction,
      characters: b.characters ?? charactersFor(b),
      lines: b.text.trim()
        ? [
            {
              id: uid("line"),
              speaker: "nib" as const,
              text: b.text,
              copyKey: b.key,
              kind: "dialogue" as const,
            },
          ]
        : [
            {
              id: uid("line"),
              speaker: "direction" as const,
              text: `(${b.wait || "beat"} — no spoken line)`,
              copyKey: b.key,
              kind: "direction" as const,
            },
          ],
      section: b.beat,
      comments: b.comments ?? [],
      markup: b.markup ?? {
        items: [],
        showMarkup: true,
        showResolvedPins: true,
      },
    };
  });
}

export function diffTracks(
  a: TutorialBeatLine[],
  b: TutorialBeatLine[],
): {
  onlyA: TutorialBeatLine[];
  onlyB: TutorialBeatLine[];
  shared: { key: string; a: TutorialBeatLine; b: TutorialBeatLine; textChanged: boolean; teachesChanged: boolean }[];
  teachesOnlyA: string[];
  teachesOnlyB: string[];
} {
  const mapA = new Map(a.map((l) => [l.key, l]));
  const mapB = new Map(b.map((l) => [l.key, l]));
  const onlyA = a.filter((l) => !mapB.has(l.key));
  const onlyB = b.filter((l) => !mapA.has(l.key));
  const shared = [...mapA.keys()]
    .filter((k) => mapB.has(k))
    .map((key) => {
      const left = mapA.get(key)!;
      const right = mapB.get(key)!;
      return {
        key,
        a: left,
        b: right,
        textChanged: left.text !== right.text,
        teachesChanged: left.teaches !== right.teaches,
      };
    });
  const teachA = new Set(a.map((l) => l.teaches).filter(Boolean));
  const teachB = new Set(b.map((l) => l.teaches).filter(Boolean));
  return {
    onlyA,
    onlyB,
    shared,
    teachesOnlyA: [...teachA].filter((t) => !teachB.has(t)).sort(),
    teachesOnlyB: [...teachB].filter((t) => !teachA.has(t)).sort(),
  };
}

export { TRACK_IDS };
