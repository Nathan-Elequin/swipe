---
id: REQ-20261224-hearthside-intro-dialog
status: open
priority: high
branch: cursor/hearthside-intro-dialog-9052
created: 2026-12-25T00:15:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New (first open) for intro dialogue; advance through title + Feedback beats
---

# New-Player Intro Dialog — Wide Hearthside Dialogue Banner (Option A)

Nathan's locked Visual Picker redesign. Warm dark-oak + gilt/brass frame over a wide parchment/linen dialogue strip across the lower vista; crisp portrait housing on the left with Nib facing **right** toward his text; Nunito body/buttons; Crimson Pro Bold speaker accent only. Copy, skip/advance, save flags, and cabin handoff unchanged.

## What to verify

- Brand New first open shows a **wide lower** hearthside banner (not a centered card).
- Dark-oak plate with gilt/brass rim; linen/parchment dialogue strip inside.
- Nib portrait sits in a brass-lipped well on the **left** and faces **right** toward the dialogue (never away).
- Speaker name (Nathan) reads as a Crimson Pro accent; body + Skip/Back/Next use Nunito.
- Dialogue lines match existing Spinheritance copy verbatim (no "Tier" / "Swipe" / "boss-rush").
- Title beat: living title preview sits **above** the banner with no overlap; caption readable.
- Feedback beat: gold arrow still points at Feedback; Skip / Back / Next / click-advance still work.
- Skip still ends the intro; finishing still hands off to cabin / hub as before.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | intro | Brand New first open (beat 1) | Wide lower oak+gilt banner; Nib left facing right; linen text + Next | 01-hearthside-beat1.png |
| 02 | intro | Advance to beat 2–3 | Same banner chrome; body text readable; Back visible after step 0 | 02-hearthside-mid.png |
| 03 | intro | Title beat | Preview above banner, zero overlap; caption clear; banner still lower | 03-hearthside-title.png |
| 04 | intro | Feedback beat | Gold arrow on Feedback; banner clear of FAB or raised; Skip still available | 04-hearthside-feedback.png |
| 05 | intro | Close-up of portrait well | Nib faces right toward text; brass lip readable | 05-hearthside-portrait.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each `expect` readable in the PNG without guessing.
- Nib faces the dialogue (right), not away.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-hearthside-intro-dialog/`
