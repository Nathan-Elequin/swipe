---
id: REQ-20261224-wave2-priority2-assets
status: open
priority: high
branch: art/wave2-priority2-assets
created: 2026-12-24T09:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Continue / Middle Progress → cabin main, then Rest Area after a clear
---

# Wave 2 Priority 2 art wiring

94 Priority 2 PNGs wired: Nib bust portrait, Sprout side idle/run, rock wear deltas, lantern quest splash, Grandpa's Lantern set, flare gun, Melodeon dials, trophy rarity placards, rest portal fills/signs.

## What to verify

- Tutorial / dialogue Nib bust is square and not squished.
- Wipe-your-feet arrive splash uses side-profile Sprout idle facing Nib.
- Biome splash Sprout animates side idle.
- Rest Area mini tracker + portal run-in use side-profile run.
- Rocking chair wearables track new ROCK_WEAR_DELTA.
- First cabin visit after Abyss unlock shows `lantern_quest_nib` splash then mantel talk.
- Mantel + Rest Area lantern post flicker (~320 ms); no new-item star on the post.
- Flare Gun uses `flare_gun.png` (not ball and chain).
- Melodeon: 3 left dials, painted title, no duplicate TitlePlate text.
- Trophy rarity signs: commons / uncommons / rares plates (no word "Tier").
- Rest portal fill matches next biome; mounted `rest_portal_sign_*` above gate; no gold arch lights.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | tutorial talk | start Brand New, reach first Nib line | square unsquished Nib bust | 01-nib-bust.png |
| 02 | cabin exterior | arrive / wipe feet splash | side-profile Sprout idle facing Nib | 02-arrive-side.png |
| 03 | cabin main | rock in chair with a wearable | gear tracks rock frames | 03-rock-wear.png |
| 04 | cabin main | lantern ceremony pending | lantern_quest_nib plate then mantel | 04-lantern-quest.png |
| 05 | rest area | portal awake to Crystal | crystal fill + rest_portal_sign_crystal | 05-portal-sign.png |
| 06 | rest area | lantern owned | post between portal and Sprout, swinging | 06-lantern-post.png |
| 07 | melodeon | open radio | 3 dials left, painted title, no duplicate label | 07-melodeon.png |
| 08 | trophy | open rank1/2/3 boards | commons/uncommons/rares placards | 08-trophy-placards.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable without guessing.
- RESULT.md marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261224-wave2-priority2-assets/`
