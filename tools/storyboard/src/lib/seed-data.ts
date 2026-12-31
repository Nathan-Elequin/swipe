import { uid } from "./ids";
import { defaultTutorialTracks } from "./tutorial";
import type {
  DialogueLine,
  Framing,
  Mood,
  CharacterId,
  Scene,
  Speaker,
  StoryboardDoc,
  StoryPanel,
} from "./types";

function line(
  speaker: Speaker,
  text: string,
  opts: Partial<DialogueLine> = {},
): DialogueLine {
  return {
    id: uid("line"),
    speaker,
    text,
    kind:
      opts.kind ??
      (speaker === "narration" || speaker === "caption"
        ? "caption"
        : speaker === "direction"
          ? "direction"
          : "dialogue"),
    ...opts,
  };
}

function panel( partial: {
  framing: Framing;
  artNote: string;
  artReuse?: boolean;
  artFilename?: string;
  motion?: string;
  hold: number;
  mood: Mood;
  direction?: string;
  characters?: CharacterId[];
  lines: DialogueLine[];
  section?: string;
}): StoryPanel {
  return {
    id: uid("panel"),
    order: 0,
    motion: partial.motion ?? "",
    direction: partial.direction ?? "",
    characters: partial.characters ?? [],
    comments: [],
    markup: { items: [], showMarkup: true, showResolvedPins: true },
    artReuse: partial.artReuse,
    artFilename: partial.artFilename,
    framing: partial.framing,
    artNote: partial.artNote,
    hold: partial.hold,
    mood: partial.mood,
    lines: partial.lines,
    section: partial.section,
  };
}

function withOrders(panels: StoryPanel[]): StoryPanel[] {
  return panels.map((p, i) => ({ ...p, order: i }));
}

function scene(s: Omit<Scene, "sceneComments" | "panels"> & { panels: StoryPanel[] }): Scene {
  return {
    ...s,
    panels: withOrders(s.panels),
    sceneComments: [],
  };
}

/** Exact copy pulled from data/player-copy.json on playtest/latest (tokens kept). */
export function buildSeedDoc(): StoryboardDoc {
  const scenes: Scene[] = [
    scene({
      id: "intro",
      title: "Opening storybook",
      group: "Arrival & Inheritance",
      status: "Existing",
      trigger: "Brand New / first cabin visit (intro_seen false)",
      sourceFiles: [
        "scripts/cabin/cutscene_player.gd",
        "scripts/home_cabin.gd",
        "data/player-copy.json",
      ],
      runtimeHint: "~30s framed + optional road frame",
      flowchart: { x: 40, y: 80 },
      edges: [
        { to: "road-frame", label: "First run → road tutorial path" },
        { to: "arrive", label: "Replay / skip road → arrive splash" },
      ],
      panels: [
        panel({
          framing: "wide",
          artNote: "Reuse intro_p1.png",
          artReuse: true,
          artFilename: "cutscenes/intro_p1.png",
          motion: "push_in",
          hold: 6,
          mood: "ominous",
          characters: ["cabin"],
          direction: "Rainy loft window above the tannery.",
          lines: [
            line("narration", "Rain worked the loft window above the tannery in {village}. A small goblin lived there alone.", {
              copyKey: "intro.p1",
            }),
          ],
        }),
        panel({
          framing: "medium",
          artNote: "Reuse intro_p2.png (rain in art)",
          artReuse: true,
          artFilename: "cutscenes/intro_p2.png",
          motion: "",
          hold: 6,
          mood: "tense",
          characters: ["nib", "sprout"],
          direction: "Knock cue; Nib at the door.",
          lines: [
            line("narration", "Then a knock cut through the wet night.", { copyKey: "intro.p2" }),
            line(
              "nib",
              "Delivery for the grandchild of {bartleby} {snatchwick}. Sign here. Or bite here. I hear you're a biter.",
              { copyKey: "intro.p2_nib" },
            ),
          ],
        }),
        panel({
          framing: "close",
          artNote: "Reuse intro_p3.png + seal loop",
          artReuse: true,
          artFilename: "cutscenes/intro_p3.png",
          motion: "nudge_up",
          hold: 7,
          mood: "warm",
          characters: ["will", "letter"],
          direction: "Will scroll with live title + signature.",
          lines: [
            line(
              "narration",
              "Your grandfather, {lucky_snatchwick}, has died inside {the_grumble}.",
              { copyKey: "intro.p3" },
            ),
            line(
              "nib",
              "He left you everything. Unfortunately, everything is still under the mountain.",
              { copyKey: "intro.p3_nib" },
            ),
          ],
        }),
        panel({
          framing: "wide",
          artNote: "Reuse intro_p4.png (skipped when road_frame owns approach)",
          artReuse: true,
          artFilename: "cutscenes/intro_p4.png",
          motion: "pan_x",
          hold: 5,
          mood: "fond",
          characters: ["nib", "sprout", "mountain"],
          direction: "Walk toward Kettle Hill cabin.",
          lines: [
            line(
              "narration",
              "Up {hill}, in {the_grumble|poss} shadow, {nib} walks you home.",
              { copyKey: "intro.p4" },
            ),
          ],
        }),
        panel({
          framing: "medium",
          artNote: "Live cabin_exterior + porch Nib (not framed plate)",
          artReuse: true,
          artFilename: "live_exterior",
          hold: 6,
          mood: "cozy",
          characters: ["nib", "sprout", "cabin"],
          direction: "Arrive at the door.",
          lines: [
            line("nib", "Here we are, {hero}. Wipe your feet. He never did.", {
              copyKey: "intro.p5_nib",
            }),
          ],
        }),
      ],
    }),

    scene({
      id: "road-frame",
      title: "Road frame (tutorial walk)",
      group: "Arrival & Inheritance",
      status: "Existing",
      trigger: "First-run intro with road_frame option; can Skip tutorial",
      sourceFiles: [
        "scripts/cabin/road_frame.gd",
        "scripts/home_cabin.gd",
        "data/player-copy.json",
      ],
      flowchart: { x: 280, y: 40 },
      edges: [
        { to: "tutorial", label: "Yes → tutorial" },
        { to: "arrive", label: "Skip → pool-1 reveal → arrive" },
      ],
      panels: [
        panel({
          framing: "wide",
          artNote: "Side-scroller road art",
          hold: 4,
          mood: "fond",
          characters: ["nib", "sprout"],
          lines: [
            line(
              "caption",
              "{nib} walks you home. The cabin's just up the path.",
              { copyKey: "road.caption.A1.1" },
            ),
          ],
        }),
        panel({
          framing: "medium",
          artNote: "Ambush beat",
          hold: 4,
          mood: "tense",
          characters: ["sprout"],
          lines: [
            line("caption", "Something moves in the brush.", {
              copyKey: "road.caption.A2.1",
            }),
            line("caption", "The path fills with teeth.", {
              copyKey: "road.caption.A2.2",
            }),
          ],
        }),
      ],
    }),

    scene({
      id: "arrive",
      title: "Arrive splash",
      group: "Arrival & Inheritance",
      status: "Existing",
      trigger: "Post-intro / post-reveal cabin porch splash",
      sourceFiles: ["scripts/cabin/cutscene_player.gd (kind=arrive)", "scripts/home_cabin.gd"],
      flowchart: { x: 520, y: 80 },
      edges: [{ to: "tutorial", label: "Road Yes → tutorial ambush" },
        { to: "keyring", label: "Skip tutorial → cabin / later keyring" }],
      panels: [
        panel({
          framing: "medium",
          artNote: "live_exterior porch",
          artReuse: true,
          artFilename: "live_exterior",
          hold: 6,
          mood: "cozy",
          characters: ["nib", "sprout", "cabin"],
          lines: [
            line("nib", "Here we are, {hero}. Wipe your feet. He never did.", {
              copyKey: "intro.p5_nib",
            }),
          ],
        }),
      ],
    }),

    scene({
      id: "tutorial",
      title: "In-game tutorial (Nib rails)",
      group: "Tutorial",
      status: "Existing",
      trigger: "Road tutorial Yes / pause Tutorial — live fight with Nib beats (not a cutscene)",
      sourceFiles: [
        "scripts/tutorial_guide.gd",
        "scripts/run_coach.gd",
        "scripts/main.gd",
        "data/player-copy.json (tutorial.line.*)",
        "data/tutorial-desk.json",
      ],
      notes:
        "Open this node for beat cards. Track switch: Current (Slice 4 guided) · Original long · Pop-in · Proposed short (draft) · Proposed short — Nib-first variant. Diff can compare Proposed short vs Current by teaches.",
      runtimeHint: "Live gameplay beats",
      flowchart: { x: 280, y: 120 },
      edges: [
        { to: "keyring", label: "After Skip/finish → cabin / keyring path" },
        { to: "biome-verdant", label: "First delve after tutorial" },
      ],
      panels: [
        panel({
          framing: "wide",
          artNote: "Tutorial board mock — open track editor for full beats",
          hold: 3,
          mood: "playful",
          characters: ["nib", "sprout"],
          direction:
            "Tap to edit tracks. Proposed short (Spin draft) + Nib-first variant are loaded; open questions are scene comments from Spin.",
          lines: [
            line("nib", "Oh no — an ambush on our path to the cabin?", {
              copyKey: "tutorial.line.B01.1",
            }),
          ],
        }),
      ],
    }),

    scene({
      id: "keyring",
      title: "Key ring",
      group: "Arrival & Inheritance",
      status: "Existing",
      trigger: "First homecoming that unlocks the cabin tour",
      sourceFiles: [
        "scripts/cabin/cutscene_player.gd (kind=keyring)",
        "data/player-copy.json",
      ],
      flowchart: { x: 760, y: 80 },
      edges: [{ to: "will-reveal", label: "Ongoing Will fills open biomes" }],
      panels: [
        panel({
          framing: "close",
          artNote: "Reuse keyring_p1.png",
          artReuse: true,
          artFilename: "cutscenes/keyring_p1.png",
          hold: 8,
          mood: "playful",
          characters: ["nib", "keys"],
          lines: [
            line("nib", "Found them! Behind the biscuits. Where else?", {
              copyKey: "keyring.1",
            }),
            line("nib", "Four keys, four doors. Let's see what he was hiding.", {
              copyKey: "keyring.2",
            }),
          ],
        }),
      ],
    }),

    scene({
      id: "will-reveal",
      title: "Grandpa's Will reveal",
      group: "Arrival & Inheritance",
      status: "Existing",
      trigger: "Will progress unlock — card flip UI",
      sourceFiles: [
        "scripts/ui/will_reveal_card.gd",
        "data/player-copy.json (will.reveal.*)",
      ],
      flowchart: { x: 1000, y: 80 },
      edges: [
        { to: "biome-verdant", label: "Enter Verdant Hollow" },
        { to: "portal-unlock", label: "Gold seal / cabinet unlocks next area" },
      ],
      panels: [
        panel({
          framing: "insert",
          artNote: "Will card chrome",
          hold: 5,
          mood: "warm",
          characters: ["will"],
          lines: [
            line("caption", "Grandpa's Will fills — new heirlooms await", {
              copyKey: "will.reveal.title",
            }),
            line("caption", "{area} is open!", { copyKey: "will.reveal.area" }),
          ],
        }),
      ],
    }),

    ...biomeScenes(),

    scene({
      id: "portal-unlock",
      title: "Legacy lever / portal unlock",
      group: "Legacy",
      status: "Legacy",
      trigger:
        "Retired ash/cinder/crystal lever cutscenes; portal sequence still plays splash + Nib lines",
      sourceFiles: [
        "scripts/cabin/board_sequences.gd",
        "scripts/cabin/gate_portal.gd",
        "data/player-copy.json (nib.portal.*)",
      ],
      notes:
        "Ashen/Cinder/Crystal lever cutscenes marked Legacy in cabin.dev codes. Live path: rumble → biome splash → map → bucket reveal.",
      flowchart: { x: 1000, y: 320 },
      edges: [
        { to: "biome-crystal", label: "Opens Crystal" },
        { to: "biome-ashen", label: "Opens Ashen" },
        { to: "biome-cinder", label: "Opens Cinder" },
        { to: "biome-shadow", label: "Opens Shadow Abyss" },
      ],
      panels: [
        panel({
          framing: "wide",
          artNote: "Portal splash plate per biome",
          hold: 5,
          mood: "tense",
          characters: ["nib", "cabin"],
          lines: [
            line("nib", "Clunk! A new dungeon is open.", { copyKey: "nib.portal.1" }),
            line("nib", "Clear {prev} and go deeper to reach {next}.", {
              copyKey: "nib.portal.2",
            }),
          ],
        }),
        panel({
          framing: "medium",
          artNote: "Hall wake after splash",
          hold: 4,
          mood: "ominous",
          characters: ["nib"],
          lines: [
            line("nib", "That rumble? Something below has taken notice.", {
              copyKey: "nib.portal.rumble_wake",
            }),
          ],
        }),
      ],
    }),

    scene({
      id: "lantern-quest-live",
      title: "Lantern quest (live one-panel)",
      group: "Lantern Quest",
      status: "Existing",
      trigger:
        "First cabin visit after gold seal opens Shadow Abyss — cutscene_player kind=lantern_quest",
      sourceFiles: [
        "scripts/cabin/cutscene_player.gd (kind=lantern_quest)",
        "scripts/home_cabin.gd (_maybe_play_tithe_ceremony)",
        "data/player-copy.json",
      ],
      notes: "Being replaced by the 9-panel storybook draft below.",
      flowchart: { x: 280, y: 520 },
      edges: [{ to: "lantern-storybook", label: "Replace with storybook handover" }],
      panels: [
        panel({
          framing: "medium",
          artNote: "Reuse lantern_quest_nib.png",
          artReuse: true,
          artFilename: "cutscenes/lantern_quest_nib.png",
          hold: 6,
          mood: "playful",
          characters: ["nib", "lantern"],
          lines: [
            line("nib", "Hey, I found something for you.", {
              copyKey: "nib.cabin.tithe.1",
            }),
          ],
        }),
      ],
    }),

    scene({
      id: "lantern-storybook",
      title: "Grandpa's Lantern (storybook handover)",
      group: "Lantern Quest",
      status: "Draft",
      trigger:
        "First cabin visit after the gold seal opens the Shadow Abyss. Replaces Nib's mantel talk.",
      sourceFiles: [
        "uploads/pitches (seed)",
        "data/player-copy.json (nib.cabin.tithe.*)",
      ],
      runtimeHint: "~48s · 9 panels · 1280×720",
      notes: 'Wording locked: "keep it lit" everywhere.',
      flowchart: { x: 520, y: 520 },
      edges: [
        { to: "biome-verdant", label: "Start Verdant Hollow with Lantern lit" },
        { to: "finale-draft", label: "Abyss clear + Verdant start + Lantern held" },
      ],
      panels: lanternStorybookPanels(),
    }),

    scene({
      id: "tithe-throw",
      title: "Tithe throw ending",
      group: "Endings",
      status: "Legacy",
      trigger: "Old Lantern true-ending path (being replaced by Finale draft)",
      sourceFiles: [
        "scripts/cabin/cutscene_player.gd (kind=tithe_throw)",
        "data/player-copy.json (nib.ending.tithe.*)",
      ],
      flowchart: { x: 760, y: 640 },
      edges: [{ to: "finale-draft", label: "Superseded by brand-new finale" }],
      panels: [
        panel({
          framing: "wide",
          artNote: "Reuse ending_p1.png abyss tint",
          artReuse: true,
          artFilename: "cutscenes/ending_p1.png",
          motion: "pan_x",
          hold: 5.5,
          mood: "ominous",
          characters: ["lantern", "abyss"],
          lines: [
            line(
              "grandpa",
              "I threw the lantern like a fetch toy into the dark.",
              { copyKey: "nib.ending.tithe.1" },
            ),
          ],
        }),
        panel({
          framing: "medium",
          artNote: "Reuse ending_p2.png abyss tint",
          artReuse: true,
          artFilename: "cutscenes/ending_p2.png",
          hold: 5.5,
          mood: "tense",
          characters: ["creature", "lantern"],
          lines: [
            line(
              "grandpa",
              "It chased the light — gleeful, like a collection plate finally coming due.",
              { copyKey: "nib.ending.tithe.2" },
            ),
          ],
        }),
        panel({
          framing: "close",
          artNote: "Reuse ending_p3.png abyss tint",
          artReuse: true,
          artFilename: "cutscenes/ending_p3.png",
          hold: 7,
          mood: "fond",
          characters: ["letter"],
          lines: [
            line(
              "grandpa",
              "All my luck and loot? That was the deal. The Abyss always wanted its light back.",
              { copyKey: "nib.ending.tithe.3" },
            ),
            line(
              "grandpa",
              "You carried it the whole way down. I am sorry. And grateful.",
              { copyKey: "nib.ending.tithe.4" },
            ),
          ],
        }),
      ],
    }),

    scene({
      id: "finale-draft",
      title: "Finale (draft — give the light back)",
      group: "Endings",
      status: "Draft",
      trigger:
        "Clear Shadow Abyss after a Verdant Hollow start while still holding the Lantern; plays on return home before victory",
      sourceFiles: ["uploads/pitches (seed)"],
      runtimeHint: "~80s · 13 panels · 3 movements",
      notes:
        "Open: central turn A/B/C; creature look; Bellyvault contents; Nib greeting; non-Lantern clear; fate of full-collection ending.",
      flowchart: { x: 1000, y: 640 },
      edges: [
        { to: "ending-collection", label: "Something is missing / full-collection path", branch: "missing" },
        { to: "victory", label: "Then victory / off-ramp", branch: "true" },
      ],
      panels: finalePanels(),
    }),

    scene({
      id: "ending-collection",
      title: "Full-collection ending (deed)",
      group: "Endings",
      status: "Existing",
      trigger: "Every shelf full / true collection ending",
      sourceFiles: [
        "scripts/cabin/cutscene_player.gd (kind=ending)",
        "data/player-copy.json",
        "data/lore.json (letters[3] last letter)",
      ],
      flowchart: { x: 1240, y: 520 },
      edges: [{ to: "victory", label: "Continue → victory" }],
      panels: [
        panel({
          framing: "wide",
          artNote: "Reuse ending_p1.png",
          artReuse: true,
          artFilename: "cutscenes/ending_p1.png",
          motion: "pan_x",
          hold: 6,
          mood: "warm",
          characters: ["cabin"],
          lines: [
            line("narration", "Every shelf full. Every curiosity home.", {
              copyKey: "ending.p1",
            }),
          ],
        }),
        panel({
          framing: "medium",
          artNote: "Reuse ending_p2.png + stamp",
          artReuse: true,
          artFilename: "cutscenes/ending_p2.png",
          hold: 6,
          mood: "playful",
          characters: ["will"],
          lines: [
            line(
              "narration",
              '"By the powers vested in me by a dead goblin and a rubber stamp..."',
              { copyKey: "ending.p2" },
            ),
          ],
        }),
        panel({
          framing: "close",
          artNote: "Reuse ending_p3.png + deed FX",
          artReuse: true,
          artFilename: "cutscenes/ending_p3.png",
          hold: 7,
          mood: "fond",
          characters: ["nib", "sprout"],
          lines: [
            line(
              "narration",
              '"...the cabin on {hill} belongs to his grandchild."',
              { copyKey: "ending.p3" },
            ),
            line(
              "narration",
              "{grandpa|poss} luck, it turns out, runs in the family.",
              { copyKey: "ending.p4" },
            ),
            line(
              "nib",
              "He'd have liked you, {hero}. He'd never have said so. He'd have put it in a footnote.",
              { copyKey: "ending.nib" },
            ),
          ],
        }),
      ],
    }),

    scene({
      id: "victory",
      title: "Victory / off-ramp",
      group: "Endings",
      status: "Existing",
      trigger: "After ending cutscene or campaign clear",
      sourceFiles: [
        "scripts/playtest_victory.gd",
        "scripts/campaign_shell.gd",
      ],
      flowchart: { x: 1480, y: 640 },
      edges: [],
      panels: [
        panel({
          framing: "medium",
          artNote: "Victory / feedback UI — not a story plate",
          hold: 3,
          mood: "cozy",
          characters: [],
          lines: [
            line("direction", "Victory screen → optional playtest off-ramp rating."),
          ],
        }),
      ],
    }),

    scene({
      id: "gazette-letters",
      title: "Workbench Gazette / Bartleby letters",
      group: "Cabin/Gazette",
      status: "Existing",
      trigger: "Workshop Gazette issues; letters from data/lore.json",
      sourceFiles: [
        "scripts/ui/gazette_card.gd",
        "data/lore.json (letters)",
        "data/player-copy.json (gazette.*)",
      ],
      flowchart: { x: 40, y: 320 },
      edges: [],
      panels: [
        panel({
          framing: "insert",
          artNote: "Gazette masthead chrome",
          hold: 4,
          mood: "cozy",
          characters: ["letter"],
          section: "Gazette",
          lines: [
            line("caption", "The Workbench Gazette", { copyKey: "gazette.masthead" }),
            line("caption", "A letter from Bartleby", {
              copyKey: "gazette.bartleby.title",
            }),
          ],
        }),
        panel({
          framing: "insert",
          artNote: "Letter 1",
          hold: 8,
          mood: "fond",
          characters: ["letter"],
          section: "Letters",
          lines: [
            line(
              "grandpa",
              "Dear {hero},\nI am told you have teeth now. Excellent. Use them on vegetables first, then on anyone who calls me a fraud.",
            ),
          ],
        }),
        panel({
          framing: "insert",
          artNote: "Last letter (cabinet full)",
          hold: 10,
          mood: "fond",
          characters: ["letter"],
          section: "Letters",
          lines: [
            line(
              "grandpa",
              "Dear {hero},\nIf you are reading this, {nib} has opened the last letter, which means the cabinet is full, which means you have done what I never managed: you went into that mountain and came home with everything.\nThe cabin is yours. So is the luck. Mind the left-hand drawer.\nAll my love, and most of my footnotes,\n{bartleby} {snatchwick}, Esq.",
            ),
          ],
        }),
        panel({
          framing: "insert",
          artNote: "Drawer note after ending",
          hold: 8,
          mood: "warm",
          characters: ["letter"],
          section: "Drawer",
          lines: [
            line(
              "grandpa",
              "Dear {hero},\nSo the latch let you in. It is my Patent No. 7, the Rightful Heir Latch, and it opens for my heir and nobody else.",
            ),
          ],
        }),
      ],
    }),
  ];

  return {
    version: 1,
    updatedAt: new Date().toISOString(),
    scenes,
    tutorial: defaultTutorialTracks(),
  };
}

function biomeScenes(): Scene[] {
  const biomes: Array<{
    id: string;
    title: string;
    x: number;
    y: number;
    p1: string;
    p2: string;
    next?: string;
    edgeLabel?: string;
  }> = [
    {
      id: "biome-verdant",
      title: "Biome splash — Verdant Hollow",
      x: 40,
      y: 200,
      p1: "Verdant Hollow. Everything down here is wet, kid.",
      p2: "Mind the moss. It's slicker than it looks.",
      next: "biome-crystal",
      edgeLabel: "Clear / Will seal → Crystal",
    },
    {
      id: "biome-crystal",
      title: "Biome splash — Crystal Cavern",
      x: 280,
      y: 200,
      p1: "Crystal Cavern. Cold enough to see your breath.",
      p2: "Don't lick the walls. I mean it.",
      next: "biome-ashen",
      edgeLabel: "→ Ashen Crypt",
    },
    {
      id: "biome-ashen",
      title: "Biome splash — Ashen Crypt",
      x: 520,
      y: 200,
      p1: "Ashen Crypt. Dry, dusty, and VERY quiet.",
      p2: "Breathe through your nose. The ash tastes awful.",
      next: "biome-cinder",
      edgeLabel: "→ Cinder Forge",
    },
    {
      id: "biome-cinder",
      title: "Biome splash — Cinder Forge",
      x: 760,
      y: 200,
      p1: "Cinder Forge. Roll up your sleeves, it's HOT.",
      p2: "Sparks on the floor. Watch your toes.",
      next: "biome-shadow",
      edgeLabel: "→ Shadow Abyss",
    },
    {
      id: "biome-shadow",
      title: "Biome splash — Shadow Abyss",
      x: 1000,
      y: 200,
      p1: "Shadow Abyss. The lantern only lights a few steps.",
      p2: "One hand on the wall. Slow and steady.",
      next: "finale-draft",
      edgeLabel: "Lantern path → Finale",
    },
  ];

  const slug: Record<string, string> = {
    "biome-verdant": "verdant_hollow",
    "biome-crystal": "crystal_cavern",
    "biome-ashen": "ashen_crypt",
    "biome-cinder": "cinder_forge",
    "biome-shadow": "shadow_abyss",
  };

  return biomes.map((b) =>
    scene({
      id: b.id,
      title: b.title,
      group: "Biome Journey",
      status: "Existing",
      trigger: `Enter ${b.title.replace("Biome splash — ", "")} (first visit multi-page; return ~3s)`,
      sourceFiles: [
        "scripts/ui/biome_splash.gd",
        `data/player-copy.json (splash.biome.${slug[b.id]}.*)`,
      ],
      flowchart: { x: b.x, y: b.y },
      edges: b.next
        ? [
            {
              to: b.next,
              label: b.edgeLabel ?? "next",
              branch: b.id === "biome-shadow" ? "true" : "default",
            },
          ]
        : [],
      panels: [
        panel({
          framing: "wide",
          artNote: `Biome vista + Sprout vs silhouette monsters`,
          hold: 5,
          mood: b.id === "biome-shadow" ? "ominous" : "neutral",
          characters: ["sprout"],
          lines: [
            line("nib", b.p1, {
              copyKey: `splash.biome.${slug[b.id]}.p1`,
            }),
          ],
        }),
        panel({
          framing: "wide",
          artNote: "Same splash, page 2",
          hold: 4,
          mood: "neutral",
          characters: ["sprout"],
          lines: [
            line("nib", b.p2, {
              copyKey: `splash.biome.${slug[b.id]}.p2`,
            }),
          ],
        }),
      ],
    }),
  );
}

function lanternStorybookPanels(): StoryPanel[] {
  return [
    panel({
      framing: "medium",
      artNote: "Reuse lantern_quest_nib.png",
      artReuse: true,
      artFilename: "cutscenes/lantern_quest_nib.png",
      hold: 4.5,
      mood: "playful",
      characters: ["nib", "lantern", "fire"],
      direction: "Nib by the fire, Lantern behind his back.",
      lines: [line("nib", "Hey, I found something for you.", { copyKey: "nib.cabin.tithe.1" })],
    }),
    panel({
      framing: "close",
      artNote: "New art; flame loop",
      artReuse: false,
      artFilename: "(new) lantern_mantel_set.png",
      hold: 5.5,
      mood: "warm",
      characters: ["nib", "sprout", "lantern", "mantel"],
      direction: "Nib sets down the lit Lantern; Sprout looks up.",
      lines: [
        line("nib", "Your grandpa said this lantern was the source of his luck.", {
          copyKey: "nib.cabin.tithe.2",
        }),
      ],
    }),
    panel({
      framing: "close",
      artNote: "Tighter push-in on Nib + flame",
      artReuse: false,
      hold: 4.5,
      mood: "uncertain",
      motion: "push_in",
      characters: ["nib", "lantern"],
      direction: "Nib looks worried at the flame.",
      lines: [
        line("nib", "Now I think it was a curse.", { copyKey: "nib.cabin.tithe.2b" }),
      ],
    }),
    panel({
      framing: "wide",
      artNote: "Based on cabin_exterior.png under Mount Grumblegut",
      artReuse: true,
      artFilename: "cabin_exterior.png (nudge-up)",
      motion: "nudge_up",
      hold: 5.5,
      mood: "ominous",
      characters: ["cabin", "mountain"],
      direction: "Cabin exterior at night under the mountain.",
      lines: [
        line(
          "nib",
          "Something at the bottom of Mount Grumblegut wants it back.",
          { copyKey: "nib.cabin.tithe.2c" },
        ),
      ],
    }),
    panel({
      framing: "overhead",
      artNote: "Held-map art, lit trail Verdant → Abyss",
      artReuse: true,
      artFilename: "held-map art",
      motion: "pan",
      hold: 6,
      mood: "determined",
      characters: ["map", "lantern"],
      direction: "Overhead Grandpa's map with lit trail.",
      lines: [
        line(
          "nib",
          "Start in Verdant Hollow, and keep it lit ALL the way down.",
          { copyKey: "nib.cabin.tithe.2d" },
        ),
      ],
    }),
    panel({
      framing: "close",
      artNote: "New — Sprout cups Lantern; flame loop",
      artReuse: false,
      motion: "push_in",
      hold: 5.5,
      mood: "wonder",
      characters: ["sprout", "lantern"],
      direction: "Sprout cups both hands around the Lantern.",
      lines: [
        line("nib", "The Shadow Abyss opens for it. So does his Bellyvault.", {
          isNew: true,
        }),
      ],
    }),
    panel({
      framing: "medium",
      artNote: "Lantern flares white-gold",
      artReuse: false,
      hold: 6,
      mood: "tense",
      characters: ["lantern"],
      direction: "The Lantern flares; glints.",
      lines: [
        line(
          "nib",
          "You can use it to save your skin. Then it is gone for this trip.",
          { copyKey: "nib.cabin.tithe.2e" },
        ),
      ],
    }),
    panel({
      framing: "wide",
      artNote: "Front room under Grandpa's portrait",
      artReuse: false,
      motion: "pan",
      hold: 5,
      mood: "fond",
      characters: ["nib", "sprout", "mantel"],
      direction: "Nib and Sprout at the mantel.",
      lines: [
        line("nib", "May the luck of Bartleby go with you.", {
          copyKey: "nib.cabin.tithe.2f",
        }),
      ],
    }),
    panel({
      framing: "medium",
      artNote: "Mantel alone, Lantern waiting, flame loop",
      artReuse: false,
      hold: 5,
      mood: "cozy",
      characters: ["lantern", "mantel", "fire"],
      direction: "Empty room; Lantern waits.",
      lines: [
        line(
          "nib",
          "It waits on the mantel. Start from Verdant Hollow — keep it lit the whole way down.",
          { copyKey: "nib.cabin.tithe.4" },
        ),
      ],
    }),
  ];
}

function finalePanels(): StoryPanel[] {
  return [
    panel({
      section: "Descent",
      framing: "wide",
      artNote: "Placeholder portal_shadow.png",
      artReuse: true,
      artFilename: "portal_shadow.png",
      hold: 6,
      mood: "ominous",
      characters: ["sprout", "lantern", "abyss"],
      direction: "Sprout on dark stairs, Lantern deep gold.",
      lines: [
        line("caption", "Five bellies down, Grandpa's Lantern was still lit.", {
          isNew: true,
        }),
      ],
    }),
    panel({
      section: "Descent",
      framing: "medium",
      artNote: "Great round door opens to Lantern",
      hold: 6,
      mood: "wonder",
      characters: ["sprout", "lantern"],
      direction: "Sprout raises the Lantern; door opens.",
      lines: [
        line("caption", "At the bottom, the Bellyvault knew the light.", {
          isNew: true,
        }),
      ],
    }),
    panel({
      section: "Descent",
      framing: "wide",
      artNote: "Creature fully shown, empty chest hollow, full color",
      hold: 7,
      mood: "tense",
      characters: ["creature", "sprout", "lantern"],
      direction: "Very wide: the creature stands to receive it.",
      lines: [
        line("caption", "Something enormous stood up to receive it.", {
          isNew: true,
        }),
      ],
    }),
    panel({
      section: "Descent",
      framing: "close",
      artNote: "Creature face + extended hand",
      motion: "push_in",
      hold: 6,
      mood: "uncertain",
      characters: ["creature", "sprout"],
      direction: "Creature lowers its face; holds out a hand.",
      lines: [
        line(
          "caption",
          "It did not roar. It held out a hand, as if it had waited a very long time.",
          { isNew: true },
        ),
      ],
    }),
    panel({
      section: "Grandpa's letter",
      framing: "close",
      artNote: "Letter tied under Lantern handle",
      hold: 6,
      mood: "warm",
      characters: ["sprout", "letter", "lantern"],
      direction: "Sprout unfolds the letter.",
      lines: [
        line(
          "grandpa",
          "Dear Sprout, if you have brought this light all the way down, you are braver than I was, and only slightly luckier.",
          { isNew: true },
        ),
      ],
    }),
    panel({
      section: "Grandpa's letter",
      framing: "medium",
      artNote: "Sprout reads; creature waits behind",
      hold: 7,
      mood: "fond",
      characters: ["sprout", "letter", "creature"],
      lines: [
        line(
          "grandpa",
          "I borrowed this light from the keeper of the Bellyvault. It gave me luck and loot, and the Abyss always wanted its light back.",
          { isNew: true },
        ),
      ],
    }),
    panel({
      section: "Grandpa's letter",
      framing: "close",
      artNote: "Lantern set into hollow; glints",
      hold: 6.5,
      mood: "tense",
      characters: ["sprout", "lantern", "creature"],
      direction: "Sprout sets the lit Lantern into the hollow.",
      lines: [
        line(
          "grandpa",
          "I am sorry. I should never have left my debt to you. Here is the last of my fine print: you owe nothing.",
          { isNew: true },
        ),
      ],
    }),
    panel({
      section: "Grandpa's letter",
      framing: "wide",
      artNote: "Gold light spreads through creature and walls",
      motion: "pan",
      hold: 6.5,
      mood: "wonder",
      characters: ["creature", "lantern"],
      lines: [
        line(
          "grandpa",
          "I could not find the bottom on purpose. You did. Keep the cabin, and whatever you like from down here.",
          { isNew: true },
        ),
      ],
    }),
    panel({
      section: "Grandpa's letter",
      framing: "medium",
      artNote: "Creature bows; lit rope ladder",
      hold: 6,
      mood: "fond",
      characters: ["creature", "sprout"],
      direction: "Creature points to Grandpa's rope ladder, lit upward.",
      lines: [
        line("grandpa", "Go home. I always meant to. All my love, Bartleby", {
          isNew: true,
        }),
      ],
    }),
    panel({
      section: "Nib at the cabin",
      framing: "wide",
      artNote: "Based on intro_p4.png — dawn Kettle Hill",
      artReuse: true,
      artFilename: "cutscenes/intro_p4.png",
      motion: "pan",
      hold: 5.5,
      mood: "dawn",
      characters: ["sprout", "mountain"],
      lines: [
        line("caption", "Sprout came home with the morning.", { isNew: true }),
      ],
    }),
    panel({
      section: "Nib at the cabin",
      framing: "medium",
      artNote: "Nib by mantel looks at empty hands",
      hold: 5.5,
      mood: "fond",
      characters: ["nib", "sprout", "mantel"],
      lines: [
        line(
          "nib",
          "He'd have liked you, Sprout. He'd never have said so. He'd have put it in a footnote.",
          { copyKey: "ending.nib" },
        ),
      ],
    }),
    panel({
      section: "Nib at the cabin",
      framing: "wide",
      artNote: "Window — mountain glows gold",
      hold: 5.5,
      mood: "wonder",
      characters: ["nib", "mountain"],
      lines: [
        line(
          "nib",
          "Look at that. The whole mountain is lit. Rather overdoes a night-light.",
          { isNew: true },
        ),
      ],
    }),
    panel({
      section: "Nib at the cabin",
      framing: "two-shot",
      artNote: "By the fire; Nib makes room",
      motion: "push_in",
      hold: 6,
      mood: "cozy",
      characters: ["nib", "sprout", "fire"],
      lines: [
        line(
          "nib",
          "Wipe your feet, Sprout. You're home. This time it's official.",
          { isNew: true },
        ),
      ],
    }),
  ];
}
