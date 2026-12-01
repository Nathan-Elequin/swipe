# Lever unlock flow audit — 2026-12-01

**Status:** code-only audit (cloud; **not** verified in play / F5 / Godot).  
**Engine tip audited:** `playtest/latest` (branch started from remote tip after fetch).  
**Screenshot build:** `df9b8927` (Carry-3 B UI merge).  
**Scope:** READ-ONLY for game code. This file is docs-only.

**Rules kept for any follow-up implementation PRs:**

- Nathan’s newest requested design always supersedes older designs (including one-behind / shortcut unlock).
- Any input needed from Nathan goes in a clickable widget — list questions, don’t guess.
- Preserving his local edits as a separate commit before a Cherry sync is pre-approved; never stash or reset.
- Never force-push or delete branches.
- Don’t rewrite systems you only need to read.
- “Done” means the player path was run, which only Nathan or Cherry can do.

---

## Part A — Softlock root cause

### What the screenshot is (code reading)

The attached shot is **campaign / adventure combat chrome**, not the trophy hall and not `BucketReveal`:

| Visible | Implication |
|---|---|
| Dungeon brick BG + 6 empty seat `+` marks | `_empty_wheel(CHALLENGE_SEATS)` path (`main.gd` ~6007–6014, 6749) |
| Hub hero + 6 hearts, gold triangle at bottom | Wheel hub in play; not cabin ColorRect |
| Crossbow + Throwing Knife, gold star on Crossbow | Mid-run hand; cabinet-not-claimed star (`main.gd` ~31735+) |
| Log button visible | `log_btn.z_index = 8` (`main.gd` ~1813). Cabin is `z_index = 95` (`home_cabin.gd` ~279). **Cabin cannot be covering** → `home_cabin.visible == false` (almost always `hide_for_run`) |
| Feedback + “Right-click…” hint | Playtest chrome at `z_index = 120` (`main.gd` ~9610–9637); these draw above cabin even when cabin is up |
| **No Spin** | `btn_spin.visible = phase == "ready" and (not adventure or _await_first_spin) and not _hub_spin_busy` (`main.gd` ~30426). Campaign Begin is **not** a fallback: `btn_challenge_begin.visible` only when `_is_long_drop()` (`main.gd` ~30429–30430) |

Nathan calling it a “tutorial screen” matches design language for the post-lever **bucket reveal** (“same `bucket_reveal.play` as the tutorial path” in `design/visual/trophy-board/PACKAGES.md`), but the pixels are the **empty 6-seat combat wheel**, not Loot/Foes/Onward.

### Exact lever → cutscene → next surface chain

#### 1) Lever click (trophy hall)

| Step | File:line | What happens |
|---|---|---|
| Lever GUI | `scripts/cabin/trophy_board_face.gd` ~169–171, lever signals | `lever_clicked` / hover |
| Board handler | `scripts/cabin/trophy_board.gd` ~975–988 | Reads `TrophyBoardModel.lever_state`; if READY, plays pull frames, `lever_pulled.emit(face_index)` |
| Cabin connect | `scripts/home_cabin.gd` ~2793–2795, `_on_trophy_lever_pulled` ~2841–2851 | `hide_cabin_dev_strip`, `_release_cabin_tree_pause`, `await _board_sequences.portal(face_index)`, then `_maybe_run_board_complete_sequences` |
| Autoload / host | `BoardSequences` node under cabin | `scripts/cabin/board_sequences.gd`; created in `_ensure_board_sequences` ~2814–2829 |
| Tree pause | `home_cabin.gd` `_release_cabin_tree_pause` ~1687–1690 | `get_tree().paused = false` (cabin open had paused the tree in `_open_home_cabin` / `_go_home`) |

Lever gate model: `scripts/cabin/trophy_board_model.gd` `lever_state` / lights latch; READY only when 5 lights and next portal not yet opened.

#### 2) `BoardSequences.portal(face_index)` timeline

Source: `scripts/cabin/board_sequences.gd` `portal` ~58–133.

| Beat | Lines | Awaits / signals | Notes |
|---|---|---|---|
| Guard `_busy` | 59–61 | early `return` (leaves prior busy if re-entered badly) | |
| `_hide_dev_and_tutorial_chrome` | 68, 647–667 | hides overlay / `tut` / stale bucket reveal | |
| `CampaignShell.open_portal` | 78–79 | **save commit first** | stamps `map_pieces` / endless |
| `_write` | 79 | disk write via cabin/`_campaign` shell | |
| board refresh | 80–81 | | |
| SFX `board.lever_clunk` + wait 0.45s | 82–83 | `_wait` timer ignore_pause ~756–764 | |
| `_play_rumble` | 84, 213–244 | shake / dust / `nib_gasp` | |
| `_fade(0.3, true)` | 85 | BoardFadeWipe | |
| Splash art + Nib | 96–102 | `_play_splash` → `BiomeSplash.play_in` / `wait_dismissed` / `play_out` | per-biome `portal_<slug>.png` |
| `_land_hall_after_splash` | 104, 320–348 | fade out, cabin visible, pan hall, clear wipes | Nathan lock: hall not dungeon/title |
| Wake Nib | 106–109 | `_nib` → `cabin_dialog.say` + `await dialog.finished` ~556–578 | |
| Fade + map | 110–116 | `_present_map({reveal, read_only:true})` | |
| Map dismiss | 440–507 | **`closed` OR `peek_closed`** | soft-lock fix comment at 463–496 |
| Fade + bucket reveal | 118–125 | `_play_bucket_reveal` | skipped for endless |
| Fade out + `_restore_hall_control` | 126–127, 670–686 | | |
| Optional handoff to `shortcut` | 128–132 | if face already 100% complete | |
| `_finish_portal` | 133 / 689–693 | `_busy=false`, `portal_finished` | **no listeners** elsewhere in repo |

#### 3) What should be on screen after a healthy portal

Trophy hall, lever SPENT, next biome **Known** on the map (`biome_unlocked` / `map_pieces`), **not** startable yet (`can_start` still needs `shortcuts` — Package D).

#### 4) Why input/progress can be dead on the screenshot surface

Ranked causes (code evidence only; **not play-verified**):

##### Rank 1 — Most likely for *this screenshot*: stuck campaign delve setup (`phase == "draft"`, no Spin)

**What Nathan would see if right:** Dungeon BG, empty 6-seat wheel, 1–N items in the hotbar, Feedback/Log, **no Spin**, no Begin, no Onward, no Nib continue. Clicks on items may still hover; nothing advances the mill.

**Evidence:**

1. Screenshot matches `_empty_wheel(CHALLENGE_SEATS)` + adventure hand, cabin hidden (`hide_for_run` in `_begin_campaign_delve` ~4062 / `_adventure_continue` path).
2. Spin is intentionally hidden unless `phase == "ready"` and (`not adventure` or `_await_first_spin`) (`main.gd` ~30426). Comment at ~3047: later Spins auto-fire; first Spin is the only hub button.
3. Campaign does **not** show the Begin pill (`main.gd` ~30429–30430 only `_is_long_drop()`).
4. Setup sequence:
   - `_begin_campaign_delve` / `_adventure_continue` set `phase = "draft"`, `draft_action = "busy"` (~4090–4091, ~4913–4914).
   - `_run_challenge_setup` (~6399–6420) seats monsters then grants starters, then sets `draft_action = "challenge_begin"`.
   - Early exit if `_mill_seq` changes mid-await (~6405–6406 inside setup; also inside `_challenge_seat_dungeon` ~6761–6762): **returns while still `busy`**, never arms Spin.
5. Seating can leave **all seats empty** if `_campaign_take_queued()` and `_challenge_take_monster()` both return `""` (~6763–6767 `break`).
6. `_challenge_begin_play` (~6909–6932) only arms `phase = "ready"` / `_await_first_spin = true` **after** `await _maybe_leech_takeovers()`. Call sites often **do not await** `_challenge_begin_play()` (~4109–4110, ~4940–4941).
7. Build `df9b8927` is Carry-3 B UI: between-dungeon continue keeps a short hand (here Crossbow + Throwing Knife) then re-arms the next floor — same empty-wheel chrome if arm fails.

**How it ties to the lever sequence:** Lever portal itself does not call `_hide_cabin_for_run`. After Crystal unlock, `biome_unlocked` opens **Push** (`CampaignShell.can_push` / `push_needs_nib`). The next automatic “cutscene” players hit is often `_present_campaign_splash` on Push (`_adventure_continue` ~4908) or a map launch. Nathan’s “cutscene → frozen tutorial-looking screen” fits **splash → empty armed wheel** better than hall chrome. The trophy lever ceremony can also leave him one click from that path (map start / push).

**Smallest safe fix (proposed; not applied in this PR):**

1. After `_challenge_seat_dungeon`, if `_monsters_left() == 0` (or all seats `kind == empty`), **refill from `compose` / abort to cabin with a Nib line** — never leave draft/busy with an empty wheel.
2. In `_challenge_begin_play`, set `phase = "ready"` and `_await_first_spin = true` **before** any `await` (or show a campaign Begin fallback when `draft_action == "challenge_begin"`).
3. If `_run_challenge_setup` bails on `_mill_seq` mismatch, explicitly restore a safe surface (cabin or armed ready), don’t strand `draft_action == "busy"`.

##### Rank 2 — Portal map dismiss hang (historical Ashen soft-lock class)

**What Nathan would see:** Held map / fog-clear ceremony stuck; Space/X may not continue.

**Evidence:** `board_sequences.gd` ~463–496 comments name the root cause: read_only Space emits `peek_closed`, not `closed`. Fixed in commit `2210e1bb` (“fix Ashen soft-lock”). Still fragile if a dismiss path emits **neither** signal and `visible` stays true (loop at ~504–507).

**Does not match this screenshot** (no map parchment).

##### Rank 3 — Bucket reveal Onward / Nib modal deadlock

**What Nathan would see:** Dark Loot/Foes plate, or black wipe, Onward unclickable if Nib shade is wrong z-order; or hang in `while not _go` (`bucket_reveal.gd` ~301–302).

**Evidence:** Portal calls the same `bucket_reveal.play` as tutorial (`board_sequences.gd` ~510–538). Concurrent `_nib_after_reveal_start` (~551–553) talks under/near a `MOUSE_FILTER_STOP` dialog shade (`cabin_dialog.gd`). After play, board_sequences clears `_unlock_screen` but **does not restore `_ui_root` / `dungeon_bg`** (asymmetry vs `_tutorial_play_unlock` ~33221–33224 and `_reveal_new_buckets` ~5766–5769).

**Does not match this screenshot** (hotbar/wheel visible; no Onward).

##### Rank 4 — Adventure ready + 0 monsters + `_await_first_spin == false`

**What Nathan would see:** Empty wheel, items, no Spin; clear never entered.

**Evidence:** Auto-spin returns early when `_monsters_left() <= 0` (`main.gd` ~12246–12247). Spin button already hidden after first spin in adventure (~30426). Clear entry points exist (~12193–12204, `_enter_dungeon_clear` ~3360+) but can be deferred/blocked by `_item_resolve_depth`, bag, `_clear_resolving`.

##### Rank 5 — Cabin invisible leak with stale combat underlay

**What Nathan would see:** Dungeon under a missing cabin.

**Evidence:** Cabin is opaque `ColorRect` z=95; only `visible = false` (e.g. `hide_for_run` ~1030–1034) reveals main. Normal `_go_home` callers `_reset_run()` which **clears hotbar** (~3198) — so a pure leak after home would show **empty** hand, not Crossbow/Knife. Favors Rank 1 (active delve) over Rank 5.

### Part A verdict

**Most likely:** Rank 1 — stranded campaign/adventure **draft/busy** (or unarmed ready) after the unlock-adjacent splash/delve arm, empty 6-seat wheel, Carry-3-sized hand, no Spin/Begin.  
**Portal-internal map/reveal hangs remain real** but do not match these pixels.  
**Not play-verified.**

---

## Part B — Flow map for the new design

### New design (supersedes older)

1. Lever unlock makes that biome **immediately startable** (remove shortcut / one-behind).
2. Cutscene ends on the **unlock/reveal screen** for the new biome’s monsters/items, plus reminder: need **5 uniques from the NEW cabinet** to unlock the **next** biome.
3. Tease: only way to **enter the Abyss** is starting from Verdant Hollow; true endgame is one run clearing all 5.
4. Every biome needs its own lever cutscene + dialogue (Nathan believes only Crystal exists today — see inventory below).
5. Audit sequencing conflicts; favor the new design.

### (a) Current flow map (file:line)

#### Biome unlock state

| Concept | Meaning today | Where |
|---|---|---|
| Cabinet quota | default 5 | `CampaignShell.quota_of` `campaign_shell.gd` ~143–144; `data/campaign.json` `cabinet_quota` |
| Cabinet count | banked uniques per pool | `cabinet_count` ~159–180 |
| Lights / lever READY | 5 distinct claimed on face (or latched if portal open) | `trophy_board_model.gd` lights/lever helpers; PACKAGES.md §D |
| Portal open | `state.map_pieces` has next biome id | `portal_opened` ~188–196; `open_portal` ~541–549 |
| `biome_unlocked(i)` | i==0 or portal opened for that biome | ~199–206 |
| Push deeper | next biome unlocked | `can_push` ~267–275; `push_needs_nib` ~280–285 |
| Start floor | i==0 or id in `state.shortcuts` | `can_start` ~252–264; `shortcut_open` alias ~246–247 |
| Grant start floor | 100% board → `grant_shortcut` | `grant_shortcut` ~552–565; `BoardSequences.shortcut` ~136–207 |

#### Lever + cutscene

| Piece | Location |
|---|---|
| Lever art / pull frames | `assets/ui/trophy_board/lever_*.png`; face wiring `trophy_board_face.gd` |
| Sequence director | `BoardSequences.portal` `board_sequences.gd` ~58–133 |
| Splash UI | `scripts/ui/biome_splash.gd` |
| Splash art | `assets/ui/trophy_board/splash/portal_{crystal,ashen,cinder,shadow,endless}.png` |
| SFX | `board.lever_clunk`, `board.rumble`, `sting.portal_open` via `cabin_kit` / sfx-map |
| Dialogue keys | `nib.portal.<slug>.{1,2,rumble_wake,map,reveal.1,reveal.2}` + generics in `data/player-copy.json` |

#### Unlock / reveal screen (monsters + items)

| Piece | Location |
|---|---|
| Entries | `main.gd` `bucket_reveal_for` / `_bucket_entries` ~5777–5825 |
| UI | `scripts/bucket_reveal.gd` (`bucket.title/sub/loot/foes/onward`) |
| Portal call | `board_sequences.gd` `_play_bucket_reveal` ~510–538 |
| Tutorial twin | `_tutorial_play_unlock` ~33212–33224 (restores `_ui_root`) |

#### Cabinet 5-unique counting

| Piece | Location |
|---|---|
| Bank on return | `CampaignShell.bank` ~520–537; `main.gd` `_campaign_bank_from_hand` ~4298+ |
| Homecoming / lights | `scripts/cabin/homecoming.gd`; trophy board claim |
| Progress UI | `home_cabin.gd` `cabinet_progress` ~748+ |

#### Picker / starting biome

| Piece | Location |
|---|---|
| Held map states unknown / known / startable | `held_map.gd` `_rebuild` ~245–298; launch hits only if `can_start` and not `read_only` ~447–460 |
| Campaign map host | `campaign_map.gd` z=140; `show_map` / `peek_closed` |
| Launch gate | `main.gd` `_campaign_launch_allowed` ~3901–3914; `_on_campaign_start` ~3917–3945 |
| One-behind comment still in code | `main.gd` ~3898; probes `main_launch_gate_probe.gd` ~276+ |

#### Shortcut / startD2 / one-behind

| Piece | Location |
|---|---|
| Latched shortcuts array | `state.shortcuts`, `shortcut_fresh`, `shortcut_badge_seen` |
| Grant on 100% | `BoardSequences.shortcut` ~196–197 + splash `shortcut_*.png` |
| Migration grandfather | `_migrate_board_v1` `campaign_shell.gd` ~1060–1099 (R4 one-behind → shortcuts) |
| Selftests asserting old split | `board_gates_selftest.gd` (pull opens portal but `still_no_start.b2`); `banking_contract_selftest.gd` (“start stays D1”) |

#### Abyss gating + victory / drawer

| Piece | Location |
|---|---|
| b5 lever → endless | `open_portal` endless branch ~544–548 |
| 100% Abyss | `shortcut` face≥4 path ~165–181; `complete_abyss_board` ~613–623 |
| Drawer UI | `campaign_map.show_drawer` ~167+; copy `endless.complete.*` |
| Playtest victory / offramp | `playtest_victory.gd`, `playtest_offramp.gd` (Crystal copy still named in offramp ~350) |

#### Tutorial / first-return / postrun

| Piece | Location |
|---|---|
| Tutorial rails | `tutorial_guide.gd`; `main.gd` `_start_tutorial` ~33265+ |
| First return / first light | `home_cabin.gd` flags `first_return_homecoming_done`, `first_light_seen`; `homecoming.gd` |
| Postrun cabin | `_go_home` / `_go_home_loss`; rope exit rest `phase = "rest"` ~3483 |
| Carry-3 between floors | `carry_limit.gd`, `carry3_ui_rules.gd`, `cabin/carry3_ui.gd`, rope_exit portal gate ~866–879 |

#### Dialogue / copy keys (portal family)

Per-biome portal keys exist for **crystal, ashen, cinder, shadow, endless** (plus generics `nib.portal.1/2/rumble_wake/map/reveal.*`). Shortcut keys for crystal/ashen/cinder/shadow. Lever ready: `nib.board.lever_ready.1/2`. Push block: `nib.push_block.lever`. Bucket: `bucket.*`.

### Biomes with lever cutscene / dialogue today

| Biome (slug / id) | Portal splash PNG | Per-biome Nib keys | Shortcut splash | Same `BoardSequences.portal` path? |
|---|---|---|---|---|
| Verdant Hollow (`b1`) | N/A (starts unlocked; lever opens **Crystal**) | opens `crystal` keys | — | face 0 |
| Crystal Cavern (`b2`) | `portal_crystal.png` | yes (`nib.portal.crystal.*`) | `shortcut_crystal.png` | yes |
| Ashen Crypt (`b3`) | `portal_ashen.png` | yes | `shortcut_ashen.png` | yes |
| Cinder Forge (`b4`) | `portal_cinder.png` | yes | `shortcut_cinder.png` | yes |
| Shadow Abyss (`b5`) | `portal_shadow.png` | yes | `shortcut_shadow.png` | yes |
| Endless | `portal_endless.png` | yes (no bucket reveal) | — | face 4 |

**Nathan’s belief vs code:** Crystal is the **original authored** voice (`biome_unlock_all_selftest.gd` locks `nib.portal.crystal.1 == "So THAT's what it does!"`). Other biomes already have splash art + draft Nib lines wired by `2210e1bb` (“Wire every biome portal unlock like Crystal Cavern”). There is **no separate Timeline/AnimationPlayer cutscene scene per biome** — reusable template is `BoardSequences.portal` + `BiomeSplash` + keyed copy + `portal_<slug>.png`.

**Reusable template:** `portal(face)` structure (clunk → rumble → splash → hall → wake → map → reveal → hall).  
**Per additional biome still needed for Nathan’s richer cutscenes:** unique art beats (beyond one splash still), unique dialogue (beyond draft lines), music/SFX hooks (biome bed already via `_start_splash_music`), per-biome cabinet unlock screen copy (today shared `bucket.*` + `nib.portal.<slug>.reveal.*`).

### (b) Conflicts with the new design (by system)

#### CampaignShell / save model

- `can_start` requires `shortcuts`, not `map_pieces` — **conflicts with “lever immediately startable”**.
- `grant_shortcut` + `BoardSequences.shortcut` entire ceremony — **remove / replace**.
- `_migrate_board_v1` R4 grandfathers one-behind into shortcuts — **migration story must change**.
- Selftests assert “after open_portal, start stays D1” — **will fail under new design**.

#### Map / picker

- Known-but-not-launchable stamps (`held_map.gd` ~449–460, 295–297) — **conflicts**.
- Shortcut glow / badge / path draw — **conflicts**.
- Copy that says “Every trip still starts in Verdant Hollow” (`nib.portal.crystal.map`) — **partially aligns with Abyss tease, conflicts with immediate Crystal start**.

#### Portal / BoardSequences

- Ends in hall after reveal; new design wants **end on unlock screen + next-cabinet reminder** — reorder/end beat change.
- Optional auto-`shortcut` handoff after portal (~128–132) — **conflicts**.
- Reveal copy talks “from now on in every dungeon”, not “5 from the NEW cabinet to unlock the NEXT” — **copy conflict**.

#### Push / rope / Carry-3

- Push unlocks when portal opened (already lever-gated) — mostly OK.
- Dead portal when next shut — OK with 5-unique-next rule if lever still required.
- Carry-3 between floors unrelated but shares “portal” language in rope_exit — don’t confuse with trophy lever.

#### Abyss / endgame

- Endless opens from b5 lever / board complete — new design wants Abyss enter only from Verdant full-run — **major conflict** with current endless unlock + drawer.
- Victory/offramp still Crystal-centric in places.

#### Tutorial / first-return

- Bucket reveal shared with tutorial — OK if copy/order change carefully.
- First-light teaches “5 things → lever wakes” (`nib.board.first_light.*`) — still true; must add “lever = you may start there” and drop shortcut teaching.

### (c) Save / migration + tests

#### Saves

Existing `user://campaign_save.json` may contain:

- `map_pieces` without matching `shortcuts` (current Known-only biomes).
- `shortcuts` / `shortcut_fresh` / `shortcut_badge_seen` from 100% boards or R4 migration.
- `migrated_board_v1: true` already applied.

**Proposed migration direction (needs Nathan confirmation — see questions):** treat `map_pieces` as startable (union into start set), stop writing new shortcut grants, optionally clear `shortcut_fresh` badges, keep `board_complete_seen` for gild/Abyss ceremony decisions until redesigned.

#### Tests / harness asserting old behaviour

| Asset | Old assertion |
|---|---|
| `scripts/dev/board_gates_selftest.gd` | portal open ≠ can_start; shortcut grants start |
| `scripts/dev/banking_contract_selftest.gd` | “destination opens only after open_portal; start stays D1” |
| `scripts/dev/biome_unlock_all_selftest.gd` | portal path + peek_closed regression; Crystal line lock |
| `scripts/dev/main_launch_gate_probe.gd` | one-behind / shortcut eligibility language |
| `scripts/dev/held_map_launch_selftest.gd` | read_only vs launch |
| `scripts/dev/portal_fade_selftest.gd` | hall landing / fade |
| `tools/qa/run_board_gates.sh`, `run_biome_unlock_all.sh` | wrappers |

### (d) One-feature-one-PR slices (smallest first)

1. **Safety softlock guard (no design change)** — empty-wheel draft/busy escape + arm Spin before awaits; restore `_ui_root` after portal bucket reveal. Files: `main.gd`, `board_sequences.gd`, small selftest. Verify: force empty queue in harness; portal reveal leaves hall controllable.
2. **Start eligibility = portal open** — `can_start` uses `biome_unlocked` / `map_pieces`; stop requiring `shortcuts` for launch. Update map stamps. Files: `campaign_shell.gd`, `held_map.gd`, gate selftests. Verify: pull Verdant lever → Crystal stamp launches.
3. **Stop granting shortcuts** — no-op or delete `grant_shortcut` call from `BoardSequences.shortcut`; keep 100% gild/chime without start floor. Files: `board_sequences.gd`, shell, tests. Verify: 100% board no longer changes start set.
4. **Migration** — union `map_pieces` into startable; document shortcut field retirement. Files: `campaign_shell.gd` migrate; tests with fixture saves.
5. **Portal end beat = reveal + next-cabinet reminder** — reorder to end on bucket reveal; add reminder keys (Jam/Nathan copy). Files: `board_sequences.gd`, `player-copy.json`, maybe `bucket_reveal.gd`. Verify: after lever, Onward returns to hall; copy mentions 5 from new cabinet.
6. **Abyss / Verdant full-run tease + gate** — copy first; then gate Endless/Abyss enter. Files: copy, `campaign_shell.gd`, map/drawer, victory. Verify: cannot Endless-start without agreed rule.
7. **Per-biome cutscene slice: Crystal polish** — unique timeline/art pass using current template. Verify: Crystal lever only.
8. **Per-biome cutscene: Ashen** — art + final copy + music hooks. Verify: Ashen lever only.
9. **Per-biome cutscene: Cinder** — same.
10. **Per-biome cutscene: Shadow / Endless** — same; Abyss lore beat.
11. **Remove dead shortcut UI/copy** — badges, path ink, `nib.shortcut.*` retirement once unused.
12. **Tutorial / first-light copy pass** — teach new lever meaning; drop shortcut lesson.

Each slice: one PR, player path verified on Cherry/F5 by Nathan.

### (e) Design questions for Nathan (≥25) — recommended defaults

Present these as clickable cards. Defaults are recommendations only.

1. **After lever, is Crystal immediately a fresh-start stamp?** — Default: **Yes** (new design §1).
2. **Does Verdant remain always startable?** — Default: **Yes**.
3. **Is 100% board still a ceremony (gild/chime) with no start reward?** — Default: **Yes, ceremony only**.
4. **Delete `state.shortcuts` after migration, or keep unused?** — Default: **Keep unused until a cleanup PR; stop reading it for can_start**.
5. **Migration: every `map_pieces` id becomes startable?** — Default: **Yes**.
6. **Migration: existing shortcut-only ids without map piece?** — Default: **Keep startable (never revoke)**.
7. **Portal end screen: bucket reveal before returning to hall?** — Default: **Yes; Onward → hall**.
8. **Must the player dismiss reveal before map fog beat, or cut map beat?** — Default: **Keep short map beat, then reveal, end on reveal** (or ask if map beat drops).
9. **Exact reminder line for “5 from NEW cabinet → next biome”?** — Default: wait for Nathan/Jam words; don’t invent.
10. **Does the reminder show on every lever, including Abyss→Endless?** — Default: **No Endless reminder; special Abyss copy**.
11. **Abyss enter: only from Verdant full-clear run?** — Default: **Yes** (new design §3).
12. **What is “enter the Abyss” mechanically — b5 biome start, Endless, or a sixth gate?** — Default: **Starting a run from Verdant with Abyss as the fifth floor in one Push chain** (clarify).
13. **Is Endless retired, renamed, or kept as post-Abyss surplus?** — Default: **Keep Endless after true Abyss clear; rename later**.
14. **Can you Push into a portal-opened biome without it being a “start”?** — Default: **Yes, Push unchanged once unlocked**.
15. **Can you fresh-start mid-chain biomes and still Push to Abyss in one run?** — Default: **Fresh-start mid-biome allowed; “true ending” only if the run began at Verdant** (needs flag).
16. **Track `run.started_from_verdant` for ending eligibility?** — Default: **Yes**.
17. **Lever still required after 5 lights, or auto-open?** — Default: **Keep lever pull** (player verb).
18. **Are current ashen/cinder/shadow Nib drafts final enough to ship?** — Default: **Ship as draft until Nathan Saves finals in Script desk**.
19. **Does each biome need a multi-panel cutscene beyond one splash?** — Default: **Phase 1 keep one splash; Phase 2 richer cutscenes per biome PR**.
20. **Unique music sting per lever?** — Default: **Keep `sting.portal_open` + biome bed; unique stings later**.
21. **Reveal screen lists only that biome’s new mill cards?** — Default: **Yes (already bucket_n for next biome)**.
22. **Should reveal include monsters and items both?** — Default: **Yes (current bucket reveal)**.
23. **After reveal, auto-open map with new stamp selected?** — Default: **No; hall idle, player opens map**.
24. **Shortcut splash art — delete or repurpose?** — Default: **Stop playing; keep files until art cleanup**.
25. **First-light tutorial text update now or with copy PR?** — Default: **With copy PR after eligibility change**.
26. **Playtest offramp “Crystal Cavern” wording when later biomes unlock?** — Default: **Generalize to “new biome” when that PR ships**.
27. **If softlock Rank 1 fix ships first, OK without design change?** — Default: **Yes — safety first**.
28. **Should known-but-locked stamps remain for not-yet-levered biomes?** — Default: **Fog until lever; after lever, startable (no known-only state)**.
29. **Does collecting 5 in Crystal unlock Ashen lever only, or also auto-start rights?** — Default: **Lever grants start; 5 only lights the lever**.
30. **Abyss tease tone: spooky hint vs explicit instruction?** — Default: **Vague hint** (new design §3).
31. **One-run clear reward: drawer, ending cutscene, or Endless only?** — Default: **Keep drawer once; wire to Verdant-origin clear**.
32. **Carry-3 interaction with new unlock screen?** — Default: **None; unlock is cabin-side only**.

---

## Appendix — Key line index (quick)

```
home_cabin.gd:2793-2851   lever → portal
board_sequences.gd:58-133 portal timeline
board_sequences.gd:136-207 shortcut timeline
board_sequences.gd:440-507 map present + dismiss (peek_closed fix)
board_sequences.gd:510-538 bucket reveal from portal
campaign_shell.gd:199-264 biome_unlocked / can_start
campaign_shell.gd:541-565 open_portal / grant_shortcut
campaign_shell.gd:1060-1099 migrated_board_v1 one-behind grandfather
main.gd:30426-30430       Spin / Begin visibility
main.gd:3901-4110         launch gate + begin delve
main.gd:4883-4945         adventure continue + splash + Carry-3 + setup
main.gd:6399-6420         challenge setup / early mill_seq return
main.gd:6746-6767         seat dungeon / empty break
main.gd:6909-6932         challenge_begin_play arms Spin after await
bucket_reveal.gd:228-309  play / Onward wait
```

---

## Post-implementation status (Slice 11 — 2026-12-01)

Slices 1–10 shipped the lever → immediate startable model, shortcut retirement + save migration, portal end-on-map → reveal → house picker, escalating Abyss teases, Abyss via Cinder 5 (no lever), Tithe ceremony, and Verdant-origin throw ending.

### What Slice 11 changed
- Rewrote live `nib.portal.shadow.reveal.cabinet` so it says Abyss may be begun once Cinder’s five are home, and only teases the Verdant-origin true ending (no “only the long road” door-lock reading). Twin line in `docs/copy/lever-biome-cutscenes-2026-12-01.md`.
- Dropped unused `_shortcut_keys()` helper from `board_sequences.gd` (nothing called it; `BoardSequences.shortcut()` remains the board-complete gild ceremony under a historical name).
- Added headless `scripts/dev/lever_flow_chain_selftest.gd` (full chain + legacy `shortcuts[]` migration + copy/source locks) and wired it into `tools/qa/run_tip_smoke.sh`.
- Tightened `portal_cutscene_copy_selftest.gd` Abyss reminder asserts (`you may begin`, true-end tease, forbid `only the long road`).

### Intentionally left alone
- Orphan `nib.shortcut.*` and `map.route.shortcut*` player-copy keys (unused by live sequences; Jam may retire later).
- `grant_shortcut` / `note_shortcut_launched` no-ops (still called by migration/retired selftests).
- Historical design docs (`design/visual/trophy-board/*`, old Package D repot inbox) that still describe the retired shortcut splash.
- Parameter/signal names still called `shortcut` meaning mid-chain start (`held_map.start_asked`), not the retired system.
- Audit Q11 default (“Abyss enter only from Verdant”) is **superseded**: Abyss is startable from Cinder 5; Verdant-origin + lantern is the **true ending**, not the only Abyss entry.

### Still unverified in play
- Full F5 walk of lever cutscenes → reveal plate → house picker highlight on Cherry.
- Tithe letter + throw ending feel with real art / timing.
- Existing Cherry saves with leftover shortcut chrome (migration is headless-covered; visual chrome is Slice 3).
- Itch / Slice 12 upload (out of scope here).

---

## Not verified in play

Cloud has no Godot. No claim that Rank 1 reproduces on Cherry. Local Cursor / Nathan F5 must confirm before any fix is “done.”
