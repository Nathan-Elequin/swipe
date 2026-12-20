---
id: REQ-20261220-intro-art-A
status: open
priority: high
branch: playtest/latest
created: 2026-12-20T21:50:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: Brand New → intro panels → road approach/ambush/choice; post-tutorial arrive; playtest welcome title beats
---

# Direction A intro art + arrive + welcome title preview

Nathan-approved Direction A stills for intro panel 1/2, road approach, road ambush/choice; live cabin-exterior arrive splash; half-size nearest title preview in playtest welcome.

## What to verify

- Intro p1/p2 and road approach/ambush show Direction A art inside the existing frame; no doubled Sprout/Nib/monster overlays.
- Panel 3 (will) unchanged.
- Road tutorial choice keeps Yes/Skip buttons and uses ambush art underneath.
- Arrive splash is full-screen `cabin_exterior` (1680×1040) with closed door + glows, Sprout and Nib at the door, Nib arrive caption band; door not clickable.
- Welcome title-preview beats show the title at 0.5×, nearest-neighbor, centered in the gold frame.
- Journal memory thumbs for p1/p2 show the new stills without sprite overlays.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | intro | Brand New → panel 1 loft, caption on | Direction A loft; Sprout+candle baked in; frame/caption/Autoplay unchanged; no doubled Sprout | 01-intro-p1.png |
| 02 | intro | Same run → panel 2 knock | Direction A knock; Sprout+Nib baked in; Nib bust on his line; no doubled cast | 02-intro-p2.png |
| 03 | road | Approach (A1) caption | Direction A road approach; framed; no sprite overlay | 03-road-approach.png |
| 04 | road | Ambush (A2) settle caption | Direction A ambush; Sprout+monsters baked in; no overlay | 04-road-ambush.png |
| 05 | road | Tutorial Yes/Skip overlay | Same ambush art under Yes/Skip; buttons unchanged | 05-road-choice.png |
| 06 | arrive | After pool-1 reveal / Skip or Yes finish | Full-screen cabin exterior; Sprout+Nib at closed door; intro.p5_nib caption; door not clickable | 06-arrive.png |
| 07 | welcome | Playtest intro title focus beat | Title preview 0.5× nearest, centered in frame; caption "Your progress, right on the title screen." | 07-welcome-title.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each `expect` readable in the PNG without guessing.
- Compare against the approved framed mockups (`fixed_p1_framed`, `fixed_p2_framed`, `fixed_p4_framed`, `fixed_ambush_framed`, `fixed_choice_framed`, `fixed_arrive`, `welcome_title_half_crisp`).
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261220-intro-art-A/`
