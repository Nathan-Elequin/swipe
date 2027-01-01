---
id: REQ-20260101-soup-monster-cards
status: open
priority: high
branch: cursor/soup-monster-card-match-c9c1
tip_sha: c25b87a7f0672d0e79dee1a4ec80028b91ac768e
created: 2027-01-01T18:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: rest room soup pot → monster change picker (downgrade trees)
---

# Soup picker uses real monster cards

Soup downgrade tiles now reuse HoverPanel RestMount (same path as rest Boss hover): art, Minion/Elite/Boss rank, heart + attack icons (formula "?"), and catalog Ability with keyword colouring — not reminder / plain "Attack N HP N" text.

## What to verify

- Fairweather tile Ability matches inspect / wheel hover Ability (not the Shift reminder line).
- Skeleton tile shows formula HP as "?" on the heart icon, and Ability "I copy the HP…".
- Elite option tiles are the same RestMount card chrome.
- Picker question fully readable above the trees (not under Ogre/Dire Wolf).
- Tile frames hug their RestMount cards (no tall empty lower half).
- Clear of Dungeon Delve Score, soup pot, and the "You're holding" tray.
- Item soup picks still use ItemCard (unchanged).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | rest soup | open downgrade picker with Fairweather + Skeleton currents | RestMount tiles; Ability text; heart/attack icons; holding tray clear | 01-soup-picker-fairweather-skeleton.png |
| 02 | rest soup | same + RestMount fly tip for Fairweather | soup tile Ability matches fly tip Ability | 02-fairweather-soup-vs-restmount.png |
| 03 | rest soup | Fairweather wheel-style hover plate | Ability sentence matches soup tile | 03-fairweather-wheel-hover-ability.png |

## Pass criteria

- All rows 1680×1040.
- No reminder-only line on Fairweather/Skeleton soup tiles.
- Heart + attack icons visible (not plain "Attack 3 HP 1").

## Outbox path

`playtest/repot/outbox/REQ-20260101-soup-monster-cards/`

Cloud already dropped xvfb proof shots under that outbox when the verify script ran; local Cursor should confirm on Cherry F5 and mark done.
