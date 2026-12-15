# Web Playtest lag audit — 2026-12-01

**Status:** code-read only. Cloud has no Godot. Nothing here was measured or verified in play.  
**Tip audited:** `playtest/latest` @ `df9b8927`  
**Engine:** Godot 4.7.2 · GDScript · HTML5 Web Playtest (single-threaded, no threads, `gl_compatibility`)  
**Reporter:** Nathan — itch Web Playtest is very laggy when (1) an item resolves and (2) he clicks Take / “Take X” to resolve combat. Desktop felt fine after PRs #131–#134.

Reuse existing `FrameMetrics` (F8) and `CombatFxBudget`. Do **not** rewrite combat, item resolution, or the budget.

---

## 1. Exact code paths (function by function)

### A. Take arc click → damage → clear

UI entry is the cream Take arc (`scripts/ui/take_arc.gd`), wired in `main._build_move_ui` / `_sync_buttons` to `pressed → _on_done`. The old mid pill `btn_done` stays hidden while the arc is live (`main.gd` ~30462–30469).

| Step | File:line (approx) | What happens |
|------|--------------------|--------------|
| 1 | `main.gd:11564` `_on_done` | Guards phase / tutorial / pending choosers; sets `_walker_busy`; `_sync_buttons` |
| 2 | `main.gd:11598` | `_undo_stack.append(_capture_run())` — deep `duplicate(true)` of wheel, hotbar, pools, pending state (`:12342`) |
| 3 | `main.gd:11612` | `FRAME_METRICS.span_begin("take_apply")` |
| 4 | `main.gd:11627` | `await _resolve_then_continue(false)` (or skip / slay branch) |
| 5 | `main.gd:11790` `_resolve_then_continue` | If live monster: `phase = "slaying"`; **`_refresh()`**; `_bleed_begin()` |
| 6 | `main.gd:11851` `_apply_resolve_hits` | For each swing (`_hit_count`): |
| 6a | `main.gd:11844` `_announce_multi_swing` → `18202` `_announce_slice` | Monster callout slash: `ability_slash.play({…})` |
| 6b | `ability_slash.gd:251` `_drain` / `:287` `_show` / `:378` `_show_cutin` | Full-viewport dim, slash-band **shader**, Labels, portrait punch, many parallel Tweens, `create_timer` awaits, `FX_BUDGET.begin_heavy()` |
| 6c | `main.gd:11892` `_owner_attack` | `_cancel_spent_item_vfx`; optional War Cry radiate; SFX `mon.lunge` |
| 6d | `combat_stage.gd:246` `lunge` | `begin_heavy`; run-mode tween; await finish; `end_heavy` |
| 6e | `intent_plate.gd:137` `fire` | Intent badge fire tween / burst |
| 6f | `main.gd:11939+` | Apply HP/BLK; `_log`; `_play_take_overlay_for`; `_play_attack_connect` (`:12049` flash + hearts + hub `play_hero("hit")`) or blocked path (`:12060` + `combat_stage.play_block` + FxOneShot clang) |
| 7 | `main.gd:11840` `_begin_slay` → `_exit_ended` → `_play_ended_visuals` | On kill: `_flash_screen`; SFX death; **`combat_stage.take_hit(true)`** (`:206` → `_spawn_hit_fx` hit_heavy + blood_splat FxOneShot); `play_defeat_fx` (defeat_poof + soul_wisp); `wheel_view.play_slay` / `collapse_slice` |
| 8 | `main.gd:11628` | `FRAME_METRICS.span_end("take_apply")` |

Multi-hit owners (Hornet / Hydra / Mound) repeat 6a–6f per swing with a 0.04s timer between swings (`:11883`).

### B. Hotbar item use → resolve

| Step | File:line (approx) | What happens |
|------|--------------------|--------------|
| 1 | `main.gd:9258+` hotbar click → `12771` `_use_item` | Legality / chooser / petrify gates; SFX select; `_undo_begin` |
| 2 | `main.gd:12977` | `_bleed_begin`; `_lock_item_fx`; `_arm_item_hold`; `FRAME_METRICS.span_begin("use_item_resolve")`; `_item_resolve_depth++` |
| 3 | `main.gd:13108` `_apply_ops` | Always `await _announce_item_use` first (`:18242`) |
| 3a | `_announce_item_use` | Hotbar bounce; `_sfx_item_use`; `_play_item_utility_fx`; **`ability_slash.play` item gutter** (no await on slash — release_early); `await _play_item_projectile_fx` |
| 3b | Attack kinds (`:13327`) | `await _play_item_strike_fx` (`:23775` — FxOneShot strike frames over portrait; sledgehammer also `take_hit`); then `await _deal_atk` |
| 3c | `_deal_atk_at` (`:22312`) | Hub `play_hero("swipe")`; damage; SFX hit/hurt; `wheel_view.hit_feedback`; **`_flash_hit_portrait` → `combat_stage.take_hit`** (`:23719`) |
| 4 | `main.gd:12986` `_end_item_resolve` | Depth / dungeon-clear handoff |
| 5 | `main.gd:20959` `_after_item_resolved` | Martyr / commit / remember; **Harpy** may `await _owner_attack` again (`:21010`) — same lunge + slash path as Take |
| 6 | `main.gd:13014` | `call_deferred("_refresh")` — full UI sync after unlock |

Chooser items (Knife modes, Magnet, mark targets) return early after pending UI; they still `_refresh` / deferred refresh when the chooser opens.

### Shared FX / UI helpers on both paths

- **CombatFxBudget** (`scripts/combat_fx_budget.gd`): `begin_heavy` during slash drain + stage lunge; decorative FPS → 4 while heavy, else 12 (web + desktop fight-idle).
- **FxOneShot** (`scripts/fx_oneshot.gd:7`): every burst builds a new `SpriteFrames`, `AnimatedSprite2D`, `add_child`, then `queue_free` on finish.
- **DungeonArt FX cache** (`dungeon_art.gd:458` `warm_fx_cache`): warmed at `main._ready` (`:1067`) for hit/defeat/block/take common stems — **not** per-item `ITEM_STRIKE` / projectile / utility stems (`:85–120`).
- **Mega Combat VFX kit:** no separate GPUParticles package under that name. Hit / defeat / block / take frame strips live under `assets/dungeon/vfx/{hit,defeat,block,take}` and item anims under `assets/dungeon/anim/items` / `assets/dungeon/fx/items/*`, played through FxOneShot + `_burst`/`_splatter` draw lists on `combat_stage`.

---

## 2–3. Suspects (web-costly), likelihood, smallest safe fix

Likelihood is from code structure only (not measured).

### Ranked list

| Rank | Likelihood | Suspect | File:line | Per event | Why it hurts on web | Smallest safe fix |
|------|------------|---------|-----------|-----------|---------------------|-------------------|
| 1 | **High** | Full-screen ability slash cutin on every Take swing (and many item/monster procs) | `ability_slash.gd:251–508` (`_drain` / `_show_cutin`); entered from `main.gd:18202` | Dim ColorRect + slash_lines shader band + Labels + portrait + ~12 parallel Tweens + timer awaits; `begin_heavy` for whole drain | WebGL first-use **shader compile hitch**; many Control draws; long main-thread await chain on a single-threaded export; overlaps stage/intent/hero work | Keep API. On web (or first boot): warm `_band_mat` / force one offscreen `_show_cutin` during title; optionally shorten only web decorative hold — **do not** rewrite announce rules |
| 2 | **High** | Stacked FxOneShot allocs on resolve (hit + blood; item strike; block clang; defeat poof/wisp) | `fx_oneshot.gd:19–43`; `combat_stage.gd:217–243`, `:340–412`; `main.gd:23775`, `:23753` | New `SpriteFrames` + node + textures parented to current_scene each burst | JS heap churn + texture upload + draw-list spikes on single thread; multi-hit Take multiplies it | Pool SpriteFrames by stem id; reuse one AnimatedSprite2D; extend `warm_fx_cache` to all `ITEM_STRIKE` / projectile / utility stems + play once hidden at boot |
| 3 | **High** | Full `_refresh()` mid-Take and after item | `main.gd:11815`, `:30089`, `:13014` | Wheel `set_slices`, `_sync_hotbar` paint-all, Take arc `_draw`, intent sync, face plate, tray, buttons, log panel | Layout + `_draw` storm on the same frames as slash/lunge | Coalesce: skip or defer non-essential refresh while `phase == "slaying"` / `_item_resolve_depth > 0`; one `_refresh` at path end (preserve button lock via `_sync_buttons` only) |
| 4 | **Med–High** | `Texture2D.get_image()` for opaque crop / portrait prep | `combat_stage.gd:585` `_opaque_rect`; `dungeon_art.gd:757` `monster_portrait_frames`; `boss_wheel.gd:2315` `_tex_used` | CPU decode of GPU/compressed tex; cached after first key | Classic WebGL hitch the **first** time a monster’s strip is fitted; can re-run if stage size / strip identity changes | Precompute used-rects offline or store sidecar; on web skip get_image and use full frame rect; ensure portrait cache warms when dungeon seats are known |
| 5 | **Med** | Deep `_capture_run()` on every Take | `main.gd:11598`, `:12342` | `duplicate(true)` of wheel + hotbar + item/monster pools + many dicts | GC pause on WASM before any FX starts | Shallow / copy-on-write undo snapshot for fight-local fields; or defer snapshot until after first frame of resolve (feel-safe only if Undo still correct) |
| 6 | **Med** | Concurrent Tweens while heavy (slash out + lunge + intent + screen flash + Take arc) | `ability_slash.gd:430–508`; `combat_stage.gd:211–257`; `intent_plate.gd:223+`; `main.gd:29501` `_flash_screen` | Many property tweens + process_frame waits | Single-threaded tween stepping competes with draws | Prefer fewer parallel properties on web; rely on existing `release_early` more aggressively for Take (already partly on) without changing damage timing |
| 7 | **Med** | Combat log RichTextLabel row build during resolve | `main.gd:26577` `_log` → `combat_log.gd:113` `push_line` / `:338` | New RTL + BBCode parse per line; keyword wire | Relayout cost during the hitch window | Batch log lines until slash/`take_apply` span ends; or plain Label for on_resolve spam |
| 8 | **Med** | First-use item strike / projectile ResourceLoader probes | `dungeon_art.gd:465–488`, `ITEM_STRIKE` `:85` | Path exists/load until miss; cached after | First Boot/Sledge/Knife on itch can hitch even after common FX warm | Add those stems to `FX_WARM_STEMS` / warm at title after catalog known |
| 9 | **Low–Med** | Hub Sprout `play_hero` wait on connect / swipe | `main.gd:12049`, `:22315`; `boss_wheel.gd:502` | Frame waits for hit/swipe anim | Extra awaits on critical path; usually lighter than slash | Keep feel; ensure anim frames preloaded (already via art); avoid double `_player_play` restart (code already guards) |
| 10 | **Low** | Biome ambient `CPUParticles2D` | `scripts/fx/biome_ambient.gd` | Background emitters | Should already back off under `CombatFxBudget.hold_low_priority_idles` | Confirm web path calls budget; no combat rewrite |
| 11 | **Low** | MCPGameBridge autoload | `addons/godot_mcp/game_bridge/mcp_game_bridge.gd:34` | `_ready` returns if no `EngineDebugger`; `_process` still runs but mesh sniff gated | Unlikely to explain combat hitch | Leave alone unless profiler shows otherwise |
| 12 | **Low** | Editor-only `print("[resolve]")` | `main.gd:11515`; `combat_stage.gd:247`; `ability_slash.gd:288` | Gated with `OS.has_feature("editor")` | Not on itch release export | None |

**Harpy note:** after a counted item use, `_after_item_resolved` can immediately run `_harpy_poke` → `_announce_slice` + `_owner_attack` (`main.gd:20999–21041`). That makes “item resolve” feel like **two** full Take-class spikes on web. Likelihood **high** for Harpy fights specifically; medium as a general item explanation.

---

## 4. One-feature-one-PR sequence

Each PR should keep CombatFxBudget / F8 hooks and avoid rewriting resolve rules.

| PR | Feature | Nathan feel check (seconds) | F8 read before → after (expected) |
|----|---------|-----------------------------|-----------------------------------|
| **0 — Measure (docs/tooling only if needed)** | Confirm F8 on itch Web Playtest (`PlaytestFlag.on()` already true for `custom_features=playtest`). Capture scenarios: arm overlay, press scenario key for `attack_x5`, then Take 5× and Boot/Sledge 5×. Download JSON/CSV. | Open fight → F8 → Take once → note spike tags | Before: `take_apply` / `use_item_resolve` spans with spike_markers on `slash` / `stage` / feel names. After: same instrumentation, numbers for PR1+ |
| **1 — Warm FX + slash shader** | Extend `warm_fx_cache` to all `ITEM_STRIKE` / `ITEM_PROJECTILE` / `ITEM_UTILITY_FX` stems; one hidden slash cutin + outline shader touch during title/hub boot | First Boot of a fresh browser tab, then first Take on a new monster | First-event `spike_50` / p95 drop; later events unchanged |
| **2 — FxOneShot pool** | Reuse SpriteFrames by stem; optional recycled sprite node | Spam Take on multi-hit Hornet; spam Sledge | Fewer spikes mid-burst; `OBJECT_NODE_COUNT` flatter in capture |
| **3 — Coalesce `_refresh` during resolve** | One refresh at end of Take / item path; keep `_sync_buttons` for locks | Take and item use: UI still correct after, no mid-hitch layout pop | `take_apply` / `use_item_resolve` wall shorter; fewer `place_fight_art` / wheel redraw notes inside span |
| **4 — Web-safe opaque rects** | No `get_image()` on web; precomputed or full-frame | First face of each new monster after Spin | First-face spike gone; art framing acceptable |
| **5 — Undo snapshot cost** (only if F8 still shows pre-FX spike) | Cheaper `_capture_run` for fight | Click Take: lag before slash starts | Spike moves later or shrinks before `slash` tag |

### Smallest measurement step on the live itch build

1. On https://nathan-elequin.itch.io/spinheritance-playtest (Web Playtest), enter a fight.  
2. Press **F8** (overlay is playtest-gated; already in this export).  
3. Capture **`attack_x5`** (scorecard key) or manually: 5× Take, 5× Boot/Sledge.  
4. Stop capture → browser download of `user://perf/last_capture.*` JSON/CSV.  
5. Read `feel_spans.take_apply` / `use_item_resolve` and `spike_markers` tags (`slash`, `stage`, `place_fight_art`, span names).  
6. Optional follow-up PR: one-time warm-up during title that pre-instances hit/blood/strike SpriteFrames and draws slash_lines once offscreen — then repeat step 3–5 and compare first vs second event.

---

## 5. Web export preset settings

From `export_presets.cfg` **preset.1 “Web Playtest”** and `project.godot`:

| Setting | Value |
|---------|--------|
| Platform | Web |
| `custom_features` | `playtest` (enables F8 / playtest hub) |
| `variant/thread_support` | **false** (single-threaded) |
| `variant/extensions_support` | false |
| `vram_texture_compression/for_desktop` | true |
| `vram_texture_compression/for_mobile` | **false** |
| Renderer (`project.godot`) | **`gl_compatibility`** (also mobile) |
| Texture filter default | Nearest (`textures/canvas_textures/default_texture_filter=0`) |
| Export path | `build/web-playtest/index.html` |
| `exclude_filter` | Includes `docs/*` (this report is not in the itch build) |
| Audio driver | **Not overridden** in export preset (engine web default) |
| Threads | Disabled at export; matches Nathan’s “no threads” report |

Preset **0 “Web”** (public) is the same thread/compression pattern but **without** `playtest` feature (no F8).

---

## Open questions for Nathan

(Decisions that would change the next PR — answer in a clickable widget when ready; do not guess.)

1. **First-hit vs every-hit:** Is the itch lag worst on the *first* Take/item in a browser session, or every time equally?  
2. **Harpy / multi-hit:** Does it feel worse against Harpy or Hornet (stacked announce + attack) than against a single-swing Goblin?  
3. **Accept web-shorter slash hold?** Keep the same announce rules but shorten only decorative hold/out timing on `OS.has_feature("web")`?  
4. **Measurement PR first?** Ship PR0 (feel + F8 numbers on itch) before any warm/pool/refresh change?  
5. **Undo cost:** If Take hitch starts *before* the slash banner, OK to chase cheaper `_capture_run` next?

---

## What this audit intentionally did not do

- No game-code changes.  
- No rewrite of combat, item resolution, or CombatFxBudget.  
- No claim of FPS numbers, F8 captures, or itch verification from this cloud run.

---

## Post-fix status

| PR | Status | Notes |
|----|--------|-------|
| **1 — Warm FX + slash shader** | Merged (#568) | Title/web warm of resolve stems + slash shader; cloud did not measure itch. |
| **2 — FxOneShot pool** | Merged (#583) | `scripts/fx_oneshot.gd` recycles non-looping sprites (cap 24) and caches `SpriteFrames` by texture key; empty pool allocates (old path). Looping plays still allocate. `web_resolve_fx_warm.gd` returns warm sprites via `release`. Headless `fx_oneshot_pool_selftest.gd` asserts same instance after release and no host children after a burst. **No web/itch FPS measurement from cloud.** |
| **3 — Coalesce `_refresh`** | This change (SPI-4 reaction lag) | Full `_refresh` held while `phase == slaying` / `_item_resolve_depth > 0` / `ability_slash.is_draining()`; light hearts+BLK+buttons only; flush after Take / item unlock. Targets Spiky→Empath→Vampire combo HUD storms under portrait slashes. |
| **4 — Web-safe opaque rects** | This change | `combat_stage` / `boss_wheel` / `player_stage` skip `Texture2D.get_image()` on web (full-frame rect). Desktop crop unchanged. Slash snap overlay routes through FxOneShot pool. Selftest `web_slash_reaction_budget_selftest.gd` → `WEB_SLASH_REACTION_BUDGET_OK`. **No browser/itch FPS from cloud.** |
| **5 — Cheaper `_capture_run`** | Closed 2026-12-15, measured, no rewrite needed | See "Undo snapshot, measured" below |
| **Map open (P0)** | This change | Cabin **Grandpa's Map** web tab crash: living Deadlies rebuilt every open with uncapped overflow lanes, new `SpriteFrames` + sync `load` per walker, infinite patrol tweens + `_process` bob while the plate was hidden, and `MapStatBadge.get_image()` on tag build. Fix in `held_map.gd`: lane-cap spawn, facing-frame cache, pause walkers when not visible, skip unused hover tags / no `get_image`. Selftest `held_map_web_budget_selftest.gd` → `HELD_MAP_WEB_BUDGET_OK` in tip smoke. **No browser/Godot run from cloud.** |

## Undo snapshot, measured (2026-12-15)

Suspect 5 guessed that the Undo snapshot caused a pause before the slash. Measured on the
desktop engine, in a staged fight with six monsters and a full hand of ten:

| Part | Time per snapshot |
|---|---|
| Whole snapshot | 0.08 ms |
| The wheel (6 monsters) | 0.03 ms |
| The hand (10 items) | 0.04 ms |
| Both card pools, the deck, the outing record | under 0.005 ms together |

The pools are short lists of card names, not card data, so copying them is nearly free.
A dungeon deck of thirty monsters would add about 0.15 ms by the same rate. Even at ten
times slower in a browser, a snapshot is well under one frame. It is also no longer taken
on Take, as the table above says; it is taken once per item use and after each Spin.

Outcome: not a cause of lag. No rewrite. The one real loose end was that the Undo history
had no ceiling within a fight; it now keeps the last 64 steps.

How to re-measure: run `tools/bench/undo_cost.gd` with the save redirected. It boots the game,
stages that fight and times 200 snapshots.
