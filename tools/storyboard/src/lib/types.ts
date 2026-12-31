export type SceneStatus = "Existing" | "Draft" | "Planned" | "Legacy";
export type SceneGroup =
  | "Arrival & Inheritance"
  | "Tutorial"
  | "Biome Journey"
  | "Lantern Quest"
  | "Endings"
  | "Cabin/Gazette"
  | "Legacy";

export type TutorialTrackId =
  | "shortened_guided"
  | "original_long"
  | "popin"
  | "proposed_short";

export interface TutorialBeatLine {
  key: string;
  beat: string;
  line: number;
  text: string;
  wait: string;
  focus: string;
  hint: string;
  go: string;
  branch: string;
  force: string;
  then_focus: string;
  rig: string;
  allow: string[];
  trigger: string;
  tiny: boolean;
  desk_notes: Record<string, string>;
  teaches: string;
  /** Editor-only: mock-frame markup + comments survive track reorder/export. */
  markup?: PanelMarkup;
  comments?: PanelComment[];
  hold?: number;
  framing?: Framing;
  mood?: Mood;
  direction?: string;
  characters?: CharacterId[];
}

export interface TutorialTrackMeta {
  id: TutorialTrackId;
  title: string;
  status: SceneStatus;
  source: string;
  lineCount: number;
  beatCount: number;
  spokenCount: number;
  autoSpinCount: number;
}

export interface TutorialTracksDoc {
  activeTrack: TutorialTrackId;
  meta: Record<TutorialTrackId, TutorialTrackMeta>;
  versions: Record<TutorialTrackId, TutorialBeatLine[]>;
  visuals: Record<string, string>;
  cutKeysLongToShort: string[];
  note?: string;
}

export type Speaker =
  | "nib"
  | "grandpa"
  | "narration"
  | "caption"
  | "direction"
  | "sprout"
  | "other";

export type Framing = "wide" | "medium" | "close" | "overhead" | "two-shot" | "insert";
export type Mood =
  | "warm"
  | "ominous"
  | "cozy"
  | "playful"
  | "uncertain"
  | "determined"
  | "wonder"
  | "tense"
  | "fond"
  | "dawn"
  | "neutral";

export type CharacterId =
  | "nib"
  | "sprout"
  | "lantern"
  | "mantel"
  | "map"
  | "mountain"
  | "abyss"
  | "creature"
  | "letter"
  | "cabin"
  | "will"
  | "keys"
  | "fire";

export interface DialogueLine {
  id: string;
  speaker: Speaker;
  text: string;
  copyKey?: string;
  isNew?: boolean;
  kind?: "dialogue" | "caption" | "direction";
}

export interface PanelComment {
  id: string;
  author: "Nathan" | "Annie";
  body: string;
  createdAt: string;
  resolved?: boolean;
  replies?: PanelComment[];
  /** When set, this comment is anchored to a pin on the mock frame (0–1 coords). */
  pinId?: string;
}

export type MarkupTool = "pen" | "arrow" | "rect" | "ellipse" | "eraser" | "select" | "pin" | "label";

export interface MarkupPoint {
  x: number;
  y: number;
}

export interface MarkupStroke {
  id: string;
  type: "stroke";
  color: string;
  width: number;
  points: MarkupPoint[];
}

export interface MarkupShape {
  id: string;
  type: "arrow" | "rect" | "ellipse";
  color: string;
  width: number;
  x1: number;
  y1: number;
  x2: number;
  y2: number;
}

export interface MarkupLabel {
  id: string;
  type: "label";
  text: string;
  color: string;
  x: number;
  y: number;
  fontSize: number;
}

export interface MarkupPin {
  id: string;
  type: "pin";
  x: number;
  y: number;
  number: number;
  commentId: string;
}

export type MarkupItem = MarkupStroke | MarkupShape | MarkupLabel | MarkupPin;

export interface PanelMarkup {
  items: MarkupItem[];
  showMarkup: boolean;
  showResolvedPins: boolean;
}

export interface StoryPanel {
  id: string;
  order: number;
  framing: Framing;
  artNote: string;
  artReuse?: boolean;
  artFilename?: string;
  motion: string;
  hold: number;
  mood: Mood;
  direction: string;
  characters: CharacterId[];
  lines: DialogueLine[];
  section?: string;
  comments: PanelComment[];
  markup: PanelMarkup;
}

export interface SceneEdge {
  to: string;
  label: string;
  branch?: "true" | "missing" | "default";
}

export interface Scene {
  id: string;
  title: string;
  group: SceneGroup;
  status: SceneStatus;
  trigger: string;
  sourceFiles: string[];
  notes?: string;
  runtimeHint?: string;
  panels: StoryPanel[];
  sceneComments: PanelComment[];
  edges: SceneEdge[];
  flowchart: { x: number; y: number };
}

export interface StoryboardDoc {
  version: number;
  updatedAt: string;
  scenes: Scene[];
  tutorial?: TutorialTracksDoc;
}
