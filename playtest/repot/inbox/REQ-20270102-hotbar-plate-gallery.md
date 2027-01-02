---
id: REQ-20270102-hotbar-plate-gallery
status: open
priority: low
branch: cursor/hotbar-plate-gallery-ebd8
created: 2027-01-02T18:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: not in-game — open design/visual/hotbar-plates-2027-01-02/index.html (or browse the PNGs). Audit-only gallery; no gameplay change.
---

# Hotbar plate gallery (audit)

Cloud agent captured every catalog item's real fight hotbar slot (glyph picture row) as PNGs for Nathan to review how plates represent effects. No gameplay or hotbar code changes.

## What to verify

- Open `design/visual/hotbar-plates-2027-01-02/index.html` (grouped by effect, then tier).
- Spot-check that default plates show real icons + live numbers (not blank/clipped).
- Note any plate whose glyphs feel ambiguous vs the Ability tip text (`hover_tip` in index.json).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | n/a | open index.html | gallery loads; effect groups visible | skip-local-html |
| 02 | n/a | open shield.png / throwing_knife.png / poison_flask.png | real hotbar slots with glyphs+numbers | skip-local-png |

## Pass criteria

- Local Cursor confirms gallery files are present on the PR branch and readable.
- No F5 / godot-mcp required unless Nathan wants a live fight cross-check.

## Outbox path

`playtest/repot/outbox/REQ-20270102-hotbar-plate-gallery/`
