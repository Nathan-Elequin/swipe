import type {
  CombatMock,
  PanelComment,
  TutorialBeatLine,
  TutorialTrackMeta,
} from "./types";

const WHEEL = ["Wizard", "Dragon", "Goblin", "Harpy A", "Harpy B"];
const HAND = ["Sai", "The Boot", "Breastplate", "Spiked Flail", "Arrow Head"];

function combat(partial: Partial<CombatMock> & Pick<CombatMock, "nibPresent">): CombatMock {
  return {
    wheel: WHEEL,
    hand: HAND,
    spinVisible: false,
    moveArrows: false,
    boss: false,
    ...partial,
  };
}

function beat(
  partial: Partial<TutorialBeatLine> &
    Pick<TutorialBeatLine, "key" | "beat" | "line" | "text" | "teaches">,
): TutorialBeatLine {
  return {
    hint: "",
    go: "Next",
    force: "",
    then_focus: "",
    trigger: "",
    tiny: false,
    allow: [],
    desk_notes: {},
    branch: "",
    rig: "",
    focus: "",
    wait: "continue",
    ...partial,
    teaches: partial.teaches || "Story / continue",
  };
}

function dir(parts: {
  state: string;
  action: string;
  teaches?: string;
  branch?: string;
  rig?: string;
  extra?: string;
}): string {
  return [
    parts.state,
    `Player action: ${parts.action}`,
    parts.teaches ? `Teaches: ${parts.teaches}` : "",
    parts.branch ? `Branch: ${parts.branch}` : "",
    parts.rig ? `RIG change needed: ${parts.rig}` : "",
    parts.extra ?? "",
  ]
    .filter(Boolean)
    .join("\n");
}

/** Spin draft v1 — main path T01–T13 (+ branch cards). */
export function buildProposedShortBeats(): TutorialBeatLine[] {
  return [
    beat({
      key: "tutorial.line.T01.1",
      beat: "T01",
      line: 1,
      text: "",
      wait: "item:sai",
      focus: "hotbar",
      isNew: false,
      teaches: "Click an item to use it",
      combat: combat({
        nibPresent: false,
        focusedMonster: "Wizard",
        monsterLabel: "Wizard · 2 HP · 5 ATK",
        playerHp: 6,
        highlightedItem: "Sai",
        spinVisible: false,
      }),
      framing: "wide",
      mood: "tense",
      characters: ["sprout"],
      direction: dir({
        state:
          "Cold open — mid-fight vs Wizard (2 HP, 5 Attack). Player 6 HP, full hand. No Nib. Spin hidden.",
        action: "Use an item (Sai beats him). Non-lethal leaves Wizard up; Take 5 → 1 HP; quiet nudge on Sai after ~6s.",
        teaches: "Click an item to use it",
        rig: "Start mid-Wizard fight (NEW RIG).",
      }),
      rig: "start_mid_wizard",
    }),
    beat({
      key: "tutorial.line.T02.1",
      beat: "T02",
      line: 1,
      text: "Well! You started without me. I'm Nib. Mind if I tag along?",
      wait: "continue",
      isNew: true,
      teaches: "Story / continue",
      combat: combat({
        nibPresent: true,
        focusedMonster: "Wizard",
        monsterLabel: "Wizard beaten",
        playerHp: 6,
      }),
      framing: "medium",
      mood: "playful",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "Wizard beaten. Nib arrives on screen.",
        action: "Next/Space. Then Golem (7 HP, 3 Attack) enters Wizard's seat and loot opens.",
      }),
    }),
    beat({
      key: "tutorial.line.T03.1",
      beat: "T03",
      line: 1,
      text: "Loot! Pick whichever you like.",
      wait: "choice",
      focus: "loot",
      isNew: true,
      teaches: "Loot is a pick between two",
      allow: ["shield", "throwing_knife"],
      combat: combat({
        nibPresent: true,
        focusedMonster: "Golem",
        monsterLabel: "Golem · 7 HP · 3 ATK (incoming)",
        playerHp: 6,
        lootOptions: ["Shield (Gain 4 Block)", "Throwing Knife (Attack 3 / 1+Keep)"],
      }),
      framing: "medium",
      mood: "uncertain",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "First loot — Shield or Throwing Knife. Wheel will auto-Spin onto the Golem after pick.",
        action: "Pick either loot card.",
        teaches: "Loot is a pick between two",
        rig: "Accept either loot (today Shield only).",
        branch: "Knife path gets a Shield at the Harpy if missing.",
      }),
      rig: "accept_either_first_loot",
      branch: "shield|knife",
    }),
    beat({
      key: "tutorial.line.T03.knife",
      beat: "T03",
      line: 2,
      text: "",
      wait: "choice",
      branch: "knife",
      isNew: false,
      teaches: "Loot is a pick between two",
      combat: combat({
        nibPresent: true,
        lootOptions: ["Throwing Knife"],
        highlightedItem: "Throwing Knife",
        playerHp: 6,
      }),
      framing: "insert",
      mood: "uncertain",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "Branch — Knife taken at first loot.",
        action: "Continue; later Harpy loot may grant a Shield if still missing.",
        branch: "knife",
      }),
    }),
    beat({
      key: "tutorial.line.T04.1",
      beat: "T04",
      line: 1,
      text: "Too tough to finish. Block what you can, then Take the hit.",
      wait: "item:breastplate",
      focus: "hotbar",
      isNew: true,
      teaches: "Block; take a small hit on purpose",
      combat: combat({
        nibPresent: true,
        focusedMonster: "Golem",
        monsterLabel: "Golem · 7 HP · 3 ATK",
        playerHp: 6,
        highlightedItem: "Breastplate",
      }),
      framing: "close",
      mood: "tense",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "On the Golem after loot. Too tough to finish this turn.",
        action: "Breastplate (Gain 2 Block) then Take 1 → 5 HP.",
        teaches: "Block; take a small hit on purpose",
      }),
    }),
    beat({
      key: "tutorial.line.T05.1",
      beat: "T05",
      line: 1,
      text: "You lost 1 HP, so the Breastplate stayed. That's Keep. And your Spiked Flail grew.",
      wait: "continue",
      isNew: true,
      teaches: "Losing HP can pay off (Keep; Flail grows)",
      combat: combat({
        nibPresent: true,
        focusedMonster: "Golem",
        monsterLabel: "After Take — player 5 HP",
        playerHp: 5,
        highlightedItem: "Spiked Flail",
        hand: ["Sai", "The Boot", "Breastplate", "Spiked Flail (ATK 2)", "Arrow Head"],
      }),
      framing: "medium",
      mood: "playful",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "Breastplate still in hand; Spiked Flail shows Attack 2.",
        action: "Next. Then Shark from the deck; Fangs loot opens.",
        teaches: "Losing HP can pay off (Keep; Flail grows)",
      }),
    }),
    beat({
      key: "tutorial.line.T06.1",
      beat: "T06",
      line: 1,
      text: "",
      wait: "choice",
      focus: "loot",
      isNew: false,
      teaches: "Story / continue",
      combat: combat({
        nibPresent: true,
        focusedMonster: "Shark",
        monsterLabel: "Shark incoming",
        playerHp: 5,
        lootOptions: ["Fangs", "Crossbow"],
        highlightedItem: "Fangs",
      }),
      framing: "medium",
      mood: "determined",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "Fangs/Crossbow loot. Pick highlighted Fangs (keep forced — Shark step needs them). No Nib line.",
        action: "Take the Fangs.",
      }),
    }),
    beat({
      key: "tutorial.line.T07.1",
      beat: "T07",
      line: 1,
      text: "Your turn. Spin and see who's next.",
      wait: "spin",
      focus: "spin",
      isNew: true,
      teaches: "Spin",
      combat: combat({
        nibPresent: true,
        focusedMonster: "Goblin",
        monsterLabel: "Spin → Goblin · 1 HP · 3 ATK",
        playerHp: 5,
        spinVisible: true,
      }),
      framing: "wide",
      mood: "playful",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "First player Spin. Spin control visible.",
        action: "Click Spin → lands on the Goblin (1 HP, 3 Attack).",
        teaches: "Spin",
        rig: "Player-clicked Spin onto Goblin (today this Spin is automatic).",
      }),
      rig: "player_spin_goblin",
    }),
    beat({
      key: "tutorial.line.T08.1",
      beat: "T08",
      line: 1,
      text: "This Goblin can't be Attacked. Stomp him with The Boot, Block, or Take the hit. Your call.",
      wait: "choice",
      focus: "hotbar",
      isNew: true,
      teaches: "First real combat choice; some Monsters ignore Attacks",
      allow: ["boot", "breastplate", "take"],
      combat: combat({
        nibPresent: true,
        focusedMonster: "Goblin",
        monsterLabel: "Goblin · 1 HP · 3 ATK · can't be Attacked",
        playerHp: 5,
        highlightedItem: "The Boot",
        hand: ["Sai", "The Boot", "Breastplate", "Spiked Flail", "Arrow Head", "Fangs"],
      }),
      framing: "medium",
      mood: "uncertain",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "Goblin choice — Boot, Breastplate, or Take 3 available.",
        action: "Pick Boot, Breastplate, or Take.",
        teaches: "First real combat choice; some Monsters ignore Attacks",
        branch: "Boot / Breastplate / Take — see branch cards.",
      }),
      branch: "boot|breastplate|take",
    }),
    beat({
      key: "tutorial.line.T08.boot",
      beat: "T08",
      line: 2,
      text: "Stomped! He never saw it coming.",
      wait: "item:boot",
      branch: "boot",
      isNew: true,
      teaches: "First real combat choice; some Monsters ignore Attacks",
      combat: combat({
        nibPresent: true,
        focusedMonster: "Goblin",
        monsterLabel: "Goblin stomped",
        playerHp: 5,
        highlightedItem: "The Boot",
      }),
      framing: "close",
      mood: "playful",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "Branch — Boot. Player stays at 5 HP.",
        action: "Use The Boot.",
        branch: "boot → 5 HP",
      }),
    }),
    beat({
      key: "tutorial.line.T08.breastplate",
      beat: "T08",
      line: 3,
      text: "Blocked most of it and Kept the Breastplate. Nicely thrifty.",
      wait: "item:breastplate",
      branch: "breastplate",
      isNew: true,
      teaches: "First real combat choice; some Monsters ignore Attacks",
      combat: combat({
        nibPresent: true,
        focusedMonster: "Goblin",
        monsterLabel: "Goblin — Block path",
        playerHp: 4,
        highlightedItem: "Breastplate",
      }),
      framing: "close",
      mood: "playful",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "Branch — Breastplate then take remaining. Player at 4 HP.",
        action: "Breastplate, then resolve hit.",
        branch: "breastplate → 4 HP",
      }),
    }),
    beat({
      key: "tutorial.line.T08.take",
      beat: "T08",
      line: 4,
      text: "Ouch. Still, the Boot's saved and the Flail got meaner.",
      wait: "take",
      branch: "take",
      isNew: true,
      teaches: "First real combat choice; some Monsters ignore Attacks",
      combat: combat({
        nibPresent: true,
        focusedMonster: "Goblin",
        monsterLabel: "Goblin — Take 3",
        playerHp: 2,
        highlightedItem: "Spiked Flail",
      }),
      framing: "close",
      mood: "tense",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "Branch — Take the hit for 3. Player at 2 HP. Boot saved; Flail grows.",
        action: "Take.",
        branch: "take → 2 HP",
      }),
    }),
    beat({
      key: "tutorial.line.T09.1",
      beat: "T09",
      line: 1,
      text: "Fangs let him bite first, then finish him and Heal his HP. Try it.",
      wait: "item:fangs",
      focus: "hotbar",
      isNew: true,
      teaches: "Items combo with a Monster's Attack",
      combat: combat({
        nibPresent: true,
        focusedMonster: "Shark",
        monsterLabel: "Shark · 6 HP · 3 ATK",
        playerHp: 5,
        highlightedItem: "Fangs",
      }),
      framing: "medium",
      mood: "determined",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "Auto-Spin onto Shark. Shark's own trick left to hover.",
        action: "Use the Fangs (Breastplate first optional).",
        teaches: "Items combo with a Monster's Attack",
      }),
    }),
    beat({
      key: "tutorial.line.T10.1",
      beat: "T10",
      line: 1,
      text: "Harpies bite the moment you Spin onto them. Ouch.",
      wait: "auto_spin",
      focus: "wheel",
      isNew: true,
      teaches: "On-Spin strikes; beating a Monster Spins the wheel",
      combat: combat({
        nibPresent: true,
        focusedMonster: "Harpy A",
        monsterLabel: "Harpy A · 5 HP · 2 ATK · strikes on landing",
        playerHp: 5,
        highlightedItem: "Arrow Head",
        wheel: ["Dragon", "Goblin", "Harpy A", "Harpy B"],
      }),
      framing: "wide",
      mood: "tense",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "Seats close up; auto-Spin onto Harpy A who strikes on landing.",
        action: "Beat her (Arrow Head, 6 Attack + Lose 2 HP, does it in one).",
        teaches: "On-Spin strikes; beating a Monster Spins the wheel",
        branch: "If she survives, she hits after each item (hover explains).",
      }),
    }),
    beat({
      key: "tutorial.line.T10.survive",
      beat: "T10",
      line: 2,
      text: "",
      wait: "item",
      branch: "harpy_survives",
      isNew: false,
      teaches: "On-Spin strikes; beating a Monster Spins the wheel",
      combat: combat({
        nibPresent: true,
        focusedMonster: "Harpy A",
        monsterLabel: "Harpy A still up — hits after each item",
        playerHp: 4,
      }),
      framing: "medium",
      mood: "tense",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "Branch — Harpy A survives first hit.",
        action: "Finish her; expect a hit after each item (hover).",
        branch: "harpy_survives",
      }),
    }),
    beat({
      key: "tutorial.line.T11.1",
      beat: "T11",
      line: 1,
      text: "Careful, beating her Spins the wheel again. Use a Move to step onto the other Harpy.",
      wait: "move",
      focus: "move",
      isNew: true,
      teaches: "Defeat Spins the wheel; Move avoids a Spin",
      combat: combat({
        nibPresent: true,
        focusedMonster: "Harpy B",
        monsterLabel: "Harpy B still on wheel · 4 Moves",
        playerHp: 4,
        moveArrows: true,
        wheel: ["Dragon", "Harpy B"],
      }),
      framing: "wide",
      mood: "uncertain",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "Harpy B remains. Move arrows shown (4 Moves).",
        action: "Move onto Harpy B, then beat her (Shield + Take).",
        teaches: "Defeat Spins the wheel; Move avoids a Spin",
        branch: "No Move → scripted Spin lands on Dragon safely.",
      }),
      branch: "move|no_move",
    }),
    beat({
      key: "tutorial.line.T11.nomove",
      beat: "T11",
      line: 2,
      text: "Lucky. Next time, Move.",
      wait: "auto_spin",
      branch: "no_move",
      isNew: true,
      teaches: "Defeat Spins the wheel; Move avoids a Spin",
      combat: combat({
        nibPresent: true,
        focusedMonster: "Dragon",
        monsterLabel: "Lucky Spin → Dragon",
        playerHp: 4,
        boss: true,
      }),
      framing: "wide",
      mood: "playful",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "Branch — no Move; existing scripted Spin lands on Dragon safely.",
        action: "Continue into Dragon beat.",
        branch: "no_move",
      }),
    }),
    beat({
      key: "tutorial.line.T12.1",
      beat: "T12",
      line: 1,
      text: "A Boss, and he ignores Block. Good thing we fed the Spiked Flail.",
      wait: "item:spiked_flail",
      focus: "hotbar",
      isNew: true,
      teaches: "Bosses break rules; HP losses paid off",
      combat: combat({
        nibPresent: true,
        focusedMonster: "Dragon",
        monsterLabel: "Dragon · Boss · 6 HP · 6 ATK · ignores Block",
        playerHp: 4,
        highlightedItem: "Spiked Flail",
        boss: true,
      }),
      framing: "wide",
      mood: "ominous",
      characters: ["nib", "sprout"],
      direction: dir({
        state: "Auto-Spin onto Dragon (red Boss frame). Ignores Block.",
        action: "Spiked Flail.",
        teaches: "Bosses break rules; HP losses paid off",
        extra:
          "RISK: Flail is 2 Attack per HP loss — Boot path may only reach 4–6 (see open Q3). RIG change needed: possibly a minimum Spiked Flail Attack for tutorial.",
        rig: "Possibly minimum Spiked Flail Attack on Boot path.",
      }),
      rig: "maybe_flail_minimum_6",
    }),
    beat({
      key: "tutorial.line.T13.1",
      beat: "T13",
      line: 1,
      text: "Every choice down here matters. Now home, to Grandpa's Will and Grandpa's Lantern on the mantel.",
      wait: "continue",
      isNew: true,
      teaches: "Goal: home to Grandpa's Will and Grandpa's Lantern",
      combat: combat({
        nibPresent: true,
        focusedMonster: "",
        monsterLabel: "Fight clear",
        playerHp: 4,
        wheel: [],
        hand: HAND,
      }),
      framing: "medium",
      mood: "fond",
      characters: ["nib", "sprout", "will", "lantern", "mantel"],
      direction: dir({
        state: "Close. Usual reveal and cabin arrival next.",
        action: "Next → reveal / cabin arrival.",
        teaches: "Goal: home to Grandpa's Will and Grandpa's Lantern",
      }),
    }),
  ];
}

/** Same as proposed short with T00 (B01.1) and T02 swapped to Nib-first line. */
export function buildProposedShortNibFirstBeats(): TutorialBeatLine[] {
  const base = buildProposedShortBeats();
  const t00 = beat({
    key: "tutorial.line.B01.1",
    beat: "T00",
    line: 1,
    text: "Oh no — an ambush on our path to the cabin? Looks like the only way through is to face these monsters head-on.",
    wait: "continue",
    isNew: false,
    teaches: "Story / continue",
    combat: combat({
      nibPresent: true,
      focusedMonster: "Wizard",
      monsterLabel: "Ambush — about to fight",
      playerHp: 6,
      spinVisible: true,
    }),
    framing: "wide",
    mood: "ominous",
    characters: ["nib", "sprout"],
    direction: dir({
      state: "Nib-first variant — Nib on screen before the fight. Reuses B01.1.",
      action: "Next/Space → cold open mid-Wizard with Nib watching.",
    }),
  });
  const withT00 = [t00, ...base.map((b) => ({ ...b }))];
  return withT00.map((b) => {
    if (b.beat === "T01") {
      return {
        ...b,
        direction: dir({
          state:
            "Cold open — mid-fight vs Wizard. Nib is already watching (Nib-first variant).",
          action: "Use an item (Sai beats him).",
          teaches: "Click an item to use it",
          rig: "Start mid-Wizard fight (NEW RIG).",
        }),
        combat: combat({
          nibPresent: true,
          focusedMonster: "Wizard",
          monsterLabel: "Wizard · 2 HP · 5 ATK",
          playerHp: 6,
          highlightedItem: "Sai",
          spinVisible: false,
        }),
        characters: ["nib", "sprout"],
      };
    }
    if (b.key === "tutorial.line.T02.1") {
      return {
        ...b,
        text: "Told you I'd tag along.",
        isNew: true,
        direction: dir({
          state: "Wizard beaten. Arrival line swapped for Nib-first variant.",
          action: "Next/Space. Then Golem + loot.",
        }),
      };
    }
    return b;
  });
}

export const PROPOSED_SHORT_TRACK_NOTES = `MUST TEACH
• Click an item to use it (nothing happens otherwise)
• The turn: Spin, use items, Take the hit
• Some Monsters can't be hurt by Attacks (the Goblin — makes The Boot a real choice)
• Losing HP can pay off (Breastplate Keep; Spiked Flail grows; Dragon finish depends on it)
• Loot is a pick between two (first real choice)
• Beating a Monster Spins the wheel right away (otherwise the Harpy trap feels unfair)
• Move shifts to a neighboring Monster without Spinning (the way out)
• Red background = Boss, and every Boss breaks a rule (the Dragon ignores Block)
• The goal: home to Grandpa's Will and Grandpa's Lantern on the mantel

LEARN BY PLAYING / first-time tips
• What the wheel is and that it's random
• HP/Attack numbers (printed on cards)
• Dungeon Deck refill and peek
• Hovering to read (tip exists)
• Block clears on the next Spin
• Using several items before Take
• Shark and Harpy tricks (hover)
• Rest room / soup / climb home or go deeper (Nib explains at first rest)
• Undo and 10-item hand limit (tips exist)

CUT (left to play or tips)
B02, B03 wheel/Dungeon explainers · B06a–B10.1 Wizard stat readout · B11, B11a deck/peek · B16.2 multi-item · B17.1 save the Shield · B17.4, B23 hover lessons · post-fight recaps B20, B27a.2, B27b.2, B27c.2, B32.1 · Harpy suspense B34.1, B38.3–B38aaa · closing advice B50.1, B50.2

RIG CHANGES NEEDED (none made yet)
Start mid-Wizard fight · accept either first loot · player-clicked Spin onto the Goblin · possibly a minimum Spiked Flail Attack. No new cards needed.

Grounding (playtest/latest): wheel = Wizard, Dragon, Goblin, Harpy A, Harpy B; Dungeon Deck = Golem then Shark. Hand = Sai, The Boot, Breastplate, Spiked Flail, Arrow Head; player starts at 6 HP. Loot = Shield/Throwing Knife, then Fangs/Crossbow.`;

export const SPIN_OPEN_QUESTIONS: PanelComment[] = [
  {
    id: "spin-q1-loot-choice",
    author: "Spin",
    body: "1) First loot a real choice? A Shield or Knife ★ / B forced Shield. ★ Spin recommends A.",
    createdAt: "2026-12-31T00:00:00.000Z",
    resolved: false,
    replies: [],
  },
  {
    id: "spin-q2-goblin-options",
    author: "Spin",
    body: "2) Goblin keeps all three options? A Boot/Breastplate/Take ★ / B Boot or Take. ★ Spin recommends A.",
    createdAt: "2026-12-31T00:00:00.000Z",
    resolved: false,
    replies: [],
  },
  {
    id: "spin-q3-dragon-flail",
    author: "Spin",
    body: "3) Guarantee the Dragon finish on the Boot path? A tutorial-only Flail minimum of 6 Attack ★ / B accept a second hit / C cut the Dragon and end after the Goblin. ★ Spin recommends A.",
    createdAt: "2026-12-31T00:00:00.000Z",
    resolved: false,
    replies: [],
  },
  {
    id: "spin-q4-harpy-move",
    author: "Spin",
    body: "4) Keep Harpy + Move? A yes, two lines ★ / B cut it, leave it to the defeat-Spin tip. ★ Spin recommends A.",
    createdAt: "2026-12-31T00:00:00.000Z",
    resolved: false,
    replies: [],
  },
  {
    id: "spin-q5-cold-open",
    author: "Spin",
    body: "5) Cold open already mid-Wizard fight? A yes ★ / B start on the wheel and let the player Spin first. ★ Spin recommends A.",
    createdAt: "2026-12-31T00:00:00.000Z",
    resolved: false,
    replies: [],
  },
];

export function proposedShortMeta(
  id: "proposed_short" | "proposed_short_nib_first",
  lines: TutorialBeatLine[],
): TutorialTrackMeta {
  const spoken = lines.filter((l) => l.text.trim()).length;
  return {
    id,
    title:
      id === "proposed_short"
        ? "Proposed short (draft)"
        : "Proposed short — Nib-first variant",
    status: "Draft",
    source:
      id === "proposed_short"
        ? "Spin draft v1 2026-12-30 — cold open mid-Wizard; 13 spoken main-path lines + branches"
        : "Spin draft v1 Nib-first — T00 reuses B01.1; T02 → \"Told you I'd tag along.\"",
    lineCount: lines.length,
    beatCount: new Set(lines.map((l) => l.beat)).size,
    spokenCount: spoken,
    autoSpinCount: lines.filter((l) => l.wait === "auto_spin").length,
    notes: PROPOSED_SHORT_TRACK_NOTES,
  };
}
