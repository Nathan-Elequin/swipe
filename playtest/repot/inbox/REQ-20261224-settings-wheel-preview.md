---
id: REQ-20261224-settings-wheel-preview
status: open
priority: high
branch: cursor/settings-wheel-preview-34a0
created: 2026-12-25T00:10:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → title or Esc pause → Settings → Key Bindings
---

# Settings & Wheel Key Bindings — Option C Compact Drawer + Live Wheel Preview

Nathan's locked Visual Picker redesign. Compact parchment/tabletop drawer of rebinds on one side; live interactive dungeon-wheel preview on the other. A/D (or current left/right binds) sit ON the real upward curved arrows. Nunito for controls; Crimson Pro Bold only for the Key Bindings header. Existing audio / video / rebind / persistence unchanged. Combat wheel size, seat, and 1.56s cubic spin feel untouched.

## What to verify

- Key Bindings opens a compact parchment drawer (left) beside a live wheel preview (right) at 1680×1040.
- Left/right keycaps sit on the upward curved arrows (not flat generic arrows / off-wheel pills only).
- Hovering or rebinding a row demos the preview wheel with real-time animation (move nudge / spin).
- Rebinding still works (click row or cap → press key → label updates; Reset to Defaults; Esc cancels listen).
- Sound / Video pages and all prior toggles/sliders still work; player-facing copy unchanged.
- No player-facing "Tier". Combat fight wheel unchanged.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | settings keys | Esc → Settings → Key Bindings (defaults) | Compact drawer + live wheel; curved arrows with Left/Right (or ◄/►) caps on them; Crimson header | 01-keys-defaults.png |
| 02 | settings keys | Rebind move left to A, move right to D | A and D pills sit on the curved arrows; drawer rows show A / D | 02-keys-ad.png |
| 03 | settings keys | Hover Move left / click Spin cap | Preview wheel animates (move nudge or spin); not a static diagram | 03-keys-live-demo.png |
| 04 | settings main | Back to Settings main, open Sound | Sliders + Mute still work; no Key Bindings chrome leak | 04-sound-intact.png |

## Pass criteria

- All rows shot at 1680×1040.
- Drawer + preview readable as Option C (not the old single stacked wheel-with-side-rows layout).
- Keycaps clearly on the curved arrows.
- No "Tier" in any shot.

## Outbox path

`playtest/repot/outbox/REQ-20261224-settings-wheel-preview/`
