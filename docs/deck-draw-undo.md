# How to undo the dungeon-deck draw FX

This is the approved mid-dungeon deck-draw animation: the top card lifts, flips, and flies the pick-two items into the draft panel. The monster hangs overhead above the empty seat (1.5× seated size, ~45px up, soft hole shadow) until you click one item. The click starts the fall immediately (overlaps the item fly-to-hand). It lands with squash / dust / ring / hub punch, then on-enter abilities (Phantom, Oligarch, Basilisk, …) run. It replaces the old `play_draw` slide and the incoming monster's `ability_slash` portrait callout on that path only. Tokens with no loot still drop during the beat.

## Option A — flip the master switch (keeps the code)

1. Open `scripts/fx/deck_draw_fx.gd`.
2. Set `const DECK_DRAW_FX_ENABLED := false`.
3. Or set Project Setting `deck_draw_fx/enabled` to `false` (overrides the const when present).

With the switch off, `_delve_refill_or_collapse` uses today's path: `dungeon_deck_ui.play_draw()`, then the hole-to-top rotate, then `ability_slash.play`, then `_seat_opener`. Opening deal and the tutorial replace path are unchanged either way.

## Option B — revert the merge commit (whole feature)

1. Find the merge commit that landed this PR on `playtest/latest`.
2. `git revert -m 1 <merge_sha>` (or reset if the branch has not been shared further).
3. Push.

That removes every file this PR added and restores every touched file.

## Files added

- `scripts/fx/deck_draw_fx.gd` — master switch + FX layer (DrawnCard, flyers, burst, dust, ring, reduce-motion path). Concurrent steps use `_spawn_tween()` so they do not kill each other; only `halt()` kills the list. Tweens use `set_ignore_time_scale(true)`. The full beat advances with `_await_beat_ms` / `_cue_at_ms` from lift (`Time.get_ticks_msec`), so low dungeon FPS cannot pile sequential tween-await frames onto the timeline. `ANIM_TIME_SCALE` is unchanged.
- `scripts/dev/deck_draw_fx_selftest.gd` — headless selftest (timings at time_scale 0.675 + concurrent-tween regression)
- `scripts/dev/deck_draw_fx_frames.gd` — captures SPEC timestamps + contact sheet under `design/audit-shots/deck-draw-fx/`
- `assets/ui/deck/fx/rank_burst_{copper,silver,gold}_f0..6.png` (+ `.import`) — Flow-derived rank burst, native 40×40
- `assets/ui/deck/fx/land_dust_f0..4.png` (+ `.import`) — Flow-derived land dust, native 56×20
- `docs/deck-draw-undo.md` — this file
- `playtest/repot/inbox/REQ-20261216-deck-draw.md` — local real-player screenshot / capture request

## Existing files touched

- `scripts/main.gd` — attach FX on SlashLayer; FX refill path; seat commit without awaiting enter-gains; panel fade; undo halt
- `scripts/dungeon_deck.gd` — `fx_begin_draw` / `fx_flip_next` / `fx_abort` helpers (old `play_draw` unchanged)
- `scripts/delve_draft.gd` — `present_for_fx` / `fx_plant_backs` / `fx_fade_in_panel` / `fx_reveal_card` (face open from edge-on after FX flyer finishes the sack-back half) / `fx_ready_input` / `card_global_centers`
- `scripts/fx/juice_ui.gd` — optional `ignore_time_scale` on `process_tween`

## Hard rules this work must not break

- Wheel position and size are unchanged during the beat.
- Wheel spin timing and `ANIM_TIME_SCALE` (0.675) are untouched.
- No `Engine.time_scale =` writes (FX ignores the scale for its own tweens only).
- No new or changed on-screen words. No "Tier" / Weak / Tough / Deadly in player-facing text.
- Hidden Phantom tops stay face-down until the reveal/split moment.
- Dungeon stays visible under the pick-two panel.
- Pause-safe tweens (`TWEEN_PAUSE_PROCESS`).
- No click-to-skip.
- Opening deal left alone (different path: shuffle + starter seats).
