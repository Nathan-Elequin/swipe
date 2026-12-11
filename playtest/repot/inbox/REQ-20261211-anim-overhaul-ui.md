---
id: REQ-20261211-anim-overhaul-ui
status: open
priority: normal
branch: cursor/anim-overhaul-ui-1005
created: 2026-12-11T09:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Continue into cabin / a delve; Esc settings; tutorial if available
---

# PR-B Anim Overhaul UI (#02–#13, #43–#50)

Cloud ship of Art Director Animation Overhaul PR-B: scenes, tutorial, menus & modals. Shared helpers in `scripts/fx/juice_ui.gd`. Does **not** touch `main.gd` / `boss_wheel.gd` / `dungeon_art.gd`. Menus use `TWEEN_PAUSE_PROCESS`. Looping/shake honor reduce-motion.

## What to verify

- Defeat spotlight: death hold → desaturate/vignette → title stamp overshoot → staggered buttons (no wheel move).
- Clear parade: aura peak freeze + overlay camera punch + gold flash + hero pop (embers keep falling).
- Biome splash: letterbox bars in/out + title pop / lift-fade out.
- Held map: launchable glow breath; focus squash-stamp + ink ring; fog reveal outward + stamp thunk.
- Gate portal hot: spiral ×3 ramp + core swallow bloom on launch hover/click.
- Tutorial: open/close bubble juice; spotlight grow+pulse; glove bob follows Shift (delta clock); Next breath; Nib squash on beat; dim tween + lift plates.
- Draft gate slam squash/shake; pass anticipate then cubic slide.
- Playtest hub open stagger / close fade; continue/new_game confirm pulse.
- Settings close slides board up while paused; button hover/press juice on pause + title dress buttons.
- Keyword tip scale-open + sine teach halo; volume slider grab/tick/sheen; victory card drop + shimmer + gravity sparks; mode overlay exit + row stagger.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | defeat | Die in a delve (or debug defeat surface) | Quote stamps oversized then settles; buttons rise one after another | 01-defeat-stamp.png |
| 02 | clear | Clear a dungeon | Gold flash + hero pop at clear peak; no wheel camera shove | 02-clear-burst.png |
| 03 | splash | Enter a biome (Continue → start delve) | Letterbox bars in; biome title pops then settles | 03-biome-letterbox.png |
| 04 | map | Cabin map with a launchable + fogged node | Glow breathing; focus stamp squash; fog parts outward on reveal | 04-map-fog-glow.png |
| 05 | tutorial | Fresh / tutorial beat with spotlight + glove | Ring pulses; glove bobs with Shift held | 05-tutorial-glove.png |
| 06 | menus | Esc pause; volume drag; title hub open | Board close slides up; slider handle pops; hub options stagger | 06-menus-pause-hub.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Reduce-motion ON: no looping breath / shake / punch (spot-check Esc → Video).
- Tree paused (Esc open): hover/press button scale still animates (`TWEEN_PAUSE_PROCESS`).
- No regressions that move the fight wheel for defeat/clear juice.

## Outbox path

`playtest/repot/outbox/REQ-20261211-anim-overhaul-ui/`
