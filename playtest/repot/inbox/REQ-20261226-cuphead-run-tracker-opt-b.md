---
id: REQ-20261226-cuphead-run-tracker-opt-b
status: open
priority: high
branch: cursor/cuphead-run-tracker-opt-b-29c8
tip_sha: 5d813c62e
pr: 989
created: 2026-12-26T02:45:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → clear a delve into the Rest Area (campaign biomes) → die in a later biome for Defeat
---

# Cuphead Run Tracker — Option B Dark-Oak & Brass Compass Rail + WoL Sprout-hop

Nathan's approved Cuphead Option B tracker (Dark-Oak & Brass Compass Rail) with Wizard-of-Legend Sprout-hop between biomes and slumped Sprout on Defeat. Cloud agent cannot F5 — local Cursor shoots these on this PR branch with godot-mcp.

## What to verify

- Rest Area top-left shows a compact carved dark-oak plaque with thin antiqued-brass rim + corner rivets holding a horizontal brass rail of the 5 biome icons (`assets/ui/title/progress/biome_*_{gray,entered,cleared}.png`), Nearest / crisp 2×.
- Cleared = gold-framed `cleared` icon + lit brass segment; active = `entered` with warm gold/cream ring; unreached = cool `gray` + muted rail. Never the word "Tier".
- Tracker sits clear of the Playtest Goal ring (top-left), Option A Portal Sign + chains, Grandpa's Will strip (top-right), and Rest interactive props.
- Returning to Rest after clearing a biome plays a snappy Sprout hop arc along the rail (side-profile run frames); node behind flips to cleared as he leaves; landing node pulses active. Reduce-motion snaps with final states.
- Defeat screen shows the same Option B rail with slumped Sprout (`sprout_defeat_f3`) on the failed biome node, clear of scorecard / stamp / buttons.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | rest | Mid-run Rest after clearing Verdant (standing in Crystal) | Option B oak+brass rail top-left; Verdant cleared + lit segment; Crystal entered + active ring; Sprout on Crystal; clear of Goal ring / Portal Sign / Will | 01-rest-mid-run-rail.png |
| 02 | rest | Same Rest right after the biome advance return | Hop (or just-landed) readable; prior node cleared; active pulse on new biome | 02-rest-sprout-hop.png |
| 03 | defeat | Die in Ashen Crypt (biome index 2) | Same Option B rail; cleared Verdant+Crystal; slumped Sprout on Ashen; no overlap with scorecard/stamp/buttons | 03-defeat-slumped-rail.png |
| 04 | rest | Early run Rest on Verdant only | Gray unreached icons muted; Sprout on Verdant entered; no Tier copy anywhere near the plaque | 04-rest-early-run.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Boss wheel position/size unchanged during Rest / Defeat (HARD LOCK).

## Outbox path

`playtest/repot/outbox/REQ-20261226-cuphead-run-tracker-opt-b/`
