---
id: REQ-20261225-dec24-visual-audit-batch4
status: needs_fix
priority: high
branch: cursor/dec24-visual-audit-batch4-9fa1
created: 2026-12-25T06:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → cabin Will / Trophy Wall / Rest Area / biome enter / homecoming postcard / defeat
---

# Dec 24 Visual Audit — Batch 4 (Will Ledger, Net Placeholder & Final Polish)

Cloud fix for Cherry F5 screens 06, 10, 20-Net, 23, 24, 27, 28: Grandpa's Will Lawyer's Ledger folio, Net draft Ability (no formula stub), Trophy Wall skull mounts + Will HUD tuck, Rest Area storybook portal rim + carved boss mounts, Biome Enter opaque plaques, Victory Postcard no empty yellow tiles, Defeat Scorecard fight-log + last-hit stamp, oak/brass corner buttons. Nunito body / Crimson Pro titles only. No "Tier". Does not touch Unlock Boards, Opening Cutscene, Co-Designer Room, or Journal.

## What to verify

- Will Ledger (screen 06): no `"0% · n"` stub; Unlock / How it works each appear once; clean "Monsters beaten: +N" (not `(1): 1`); opaque parchment cream + dark-oak/brass folio (not raw white).
- Net draft (screen 20): Ability prose only — zero `"(-1) or (-2)"` / `"(-1) or (-2) or (-3)"` placeholder syntax on the relic slab.
- Trophy Wall (screen 10): boss defeat skull mounts visible under the crest; Grandpa's Will HUD tucked away while in the hall.
- Rest Area (screen 23): biome-tinted storybook rim on the stone portal arch; carved wooden-shield boss wall mounts visible on the stone wall.
- Biome Enter Splash (screen 24): top-left plaques fully opaque with high-contrast biome name.
- Victory Postcard (screen 27): under Items home, only real item tiles — no solid yellow empty mounts.
- Defeat Scorecard (screen 28): top-left Fight log button + top-right last-hit stamp; neither overlaps the red wax seal; all inside 1680×1040.
- Corner utility buttons (Copy my hand / Feedback / Postcard / What's new / Will Close+Ledger): carved dark-oak & brass, not legacy cream.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | cabin Will | Middle Progress → open Grandpa's Will → Ledger | Opaque oak+brass folio; one Unlock line; no `0% · n`; clean beaten line | 01-will-ledger.png |
| 02 | combat draft | Pick-2 / draft offer including Net | Net slab shows Ability prose; no `(-1) or (-2)` stub | 02-net-draft.png |
| 03 | trophy hall | Walk to Trophy Wall with at least one boss met | Skull mounts under crest; Will HUD absent top-right | 03-trophy-wall.png |
| 04 | rest area | Clear into Rest with portal awake + a defeated boss | Storybook rim on arch; carved shield mounts on wall | 04-rest-portal-mounts.png |
| 05 | biome splash | Enter Verdant (or Crystal) from map / portal | Opaque high-contrast top-left biome plaque | 05-biome-splash-plaque.png |
| 06 | postcard | Homecoming with items (include a Shield) | Items home: real icons only; no empty yellow tile | 06-victory-postcard.png |
| 07 | defeat | Die in a fight | Fight log top-left + last-hit stamp top-right; clear of wax seal | 07-defeat-scorecard.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-dec24-visual-audit-batch4/`

## Re-shoot notes (Dec 25 review)

Re-shoot (godot-mcp, real player path):

- `07` — defeat screen Fight log: verify `"Fight log"` is completely clear of the top-left Playtest Goal ring after the layout fix (prior crop read `"ht log"`).
- `01` — Will Ledger (study locked / not opened).
- `02` — Net draft (Pick-2 never offered Net).
- `03` — Trophy Wall boss skull mounts (prior shot showed Commons page, not boss mounts).
- `04` — Rest Area portal rim + carved boss mounts.
- `06` — victory postcard (Items home tiles).
