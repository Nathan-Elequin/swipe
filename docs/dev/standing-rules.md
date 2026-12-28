# Standing rules for Spinheritance development

Approved by Nathan on **2026-12-28** for the whole Dec 28 improvement plan.
These apply to every future change. They do not replace `AGENTS.md`; they sit next to it.

Engine: Godot **4.7.2**, GDScript. Live branch: `playtest/latest`.

---

## 1. One Story for Progression

Every cabin, map, Rest Area, and reveal screen must reflect **Grandpa's Will** + **Grandpa's Lantern** as the single active progression arc (`scripts/will_rules.gd`, `will.on` in `data/campaign.json`).

Never reintroduce conflicting cabinet-lever copy. Legacy cabinet/lever paths stay for old saves and cheats only (`docs/dev/cheat-codes.md`); new player-facing text and UI must not teach that story.

## 2. Flawless Card Text Consistency

Every new or edited item/monster must pass the Card Text Style Linter before merge:

```bash
python3 tools/qa/check_card_text_style.py
```

Guide: `design/card-text-style.md`. Locked verbs and nouns:

| Phrase | Meaning |
|---|---|
| **Attack X** | Blockable hit |
| **Lose X HP** | Unblockable |
| **Defeat** | Instant removal (or the Defeat check on Cheese) |
| **Monster** | Only player-facing noun for wheel creatures |
| **Neighbor** / **Neighbors** | Capitalized wheel seats beside you |

Zero **tier** in player-facing text (also enforced by `tools/qa/check_banned_words.py`).

## 3. First-Time Clear, Repeat-Fast

Any new combat animation, slash portrait, or On-Spin chain must register with the per-dungeon familiarity tracker in `scripts/combat_pace.gd`.

- First sight in a dungeon: readable timing.
- Later repeats in that dungeon: snappy path.
- Always respect Animation Speed (`scripts/game_speed.gd` / Settings) and **Reduce Motion**.

Self-checks: `scripts/dev/combat_pace_selftest.gd`, `scripts/dev/combat_pace_chain_timing_selftest.gd`.

## 4. Honest Wheel, Hidden Guardrails Only When Approved

Never silently alter wheel spin odds (`scripts/boss_wheel.gd` and related deal/spin paths).

Any future bad-luck protection requires:

1. Nathan's explicit approval in that chat, and
2. a **10,000-trial** simulation beforehand,

and stays hidden from the player if approved.

## 5. Warn Visually, Never Nag with Modals

Show danger passively on the wheel and on lethal actions (for example Next Spin marks via `scripts/next_spin.gd`). Rely on Undo for mistakes. Never add blocking confirmation popups for combat actions.

## 6. Silent Nudge Before Words

Any new mechanic or screen must teach through layout, contrast, and hover first.

Fallback help starts as a silent visual pulse, then may offer a factual, opt-in hint only if the player stays stuck. Respect **Help Level** (Settings → Video → Preferences: Full / Minimal / Off; Auto = Full in the tutorial, Minimal after until the player chooses). Existing one-time Nib lessons stay in `scripts/run_coach.gd`; any two-stage stuck helper must follow this same Full / Minimal / Off gate.

## 7. Zero-Bloat Audio Variety

Every new repeated combat or UI cue in `data/sfx-map.json` must include pitch (and volume where used) variance via the cue's `pitch` range and related fields, played through `scripts/audio_fx.gd`. Multi-file cues must use anti-repeat picking (`_pick_stream`) so the same file does not fire twice in a row when alternatives exist.

Do not bloat the web export: reuse existing assets when possible; keep one-shots short; follow `design/audio/AUDIO-SPEC.md`.

## 8. Guided Space-to-Step F5 Verification

Every player-facing PR ships with a Space-to-step review sequence so Nathan/Annie can verify changes back-to-back without recreating states by hand.

- Runtime (editor only, never web): `scripts/dev/review_reel.gd` (F9 / Ctrl+F9).
- Stops and bottom-bar look-at notes live in playlist scripts such as `scripts/dev/review_reel_playlist.gd`, `scripts/dev/review_reel_will_unlock_playlist.gd`, and slice-specific playlists.
- **Space** / Right advances; the caption bar says what to look at.

`scripts/dev/*` stays export-excluded (`export_presets.cfg`) and must not be preloaded from shipped runtime code (load by path only when not a web build, as `main.gd` does for the review reel).

## 9. Web Export & Live Data Hygiene

- Never `preload("res://scripts/dev/…")` from runtime game code. Dev helpers load by path, editor-only, or stay under the export exclude filter.
- Before announcing a live itch.io playtest build, verify it past the Godot loading bar on https://nathan-elequin.itch.io/spinheritance-playtest (do not publish unless Nathan asks).
- Live feedback and stats dashboards (`tools/playtest-inbox/`, `playtest/telemetry.html`, `playtest/tier-lists.html`, related boards) show only real data by default. Any simulated, sample, fixture, or `is_test` data must be unmistakably labeled (for example the telemetry "Show sample data (not real)" control).
