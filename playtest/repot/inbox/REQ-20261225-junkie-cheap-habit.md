---
id: REQ-20261225-junkie-cheap-habit
status: open
priority: normal
branch: cursor/junkie-cheap-habit-rework-47f1
created: 2026-12-25T07:50:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → fight Junkie (Ashen Crypt / Developer tools)
---

# Junkie Cheap Habit rework — discard copy + over-10 Common lock telegraph

Nathan's locked Cheap Habit rework: Discard a Common → Gain a copy (Recycler path). Over-10 forced discard locks Commons like Curses (Junkie stamp + unplayable stripe). Art/animations untouched.

## What to verify

- Junkie inspect / callout shows Cheap Habit: "When you Discard a Common Item, Gain a copy of it. When you are forced to Discard Items, you may not choose Common Items."
- Discard a Common (Shield) while Junkie lives → copy returns to hand (Recycler-style return pulse OK).
- Common that Defeats Junkie does **not** come back.
- Hand at 11 with Junkie alive: Commons are stamped/locked (not clickable); a non-Common remains tossable.
- Silence on Junkie turns both halves off.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Face Junkie; hand has Shield + Spiked Flail | Inspect / speech shows Cheap Habit discard-copy text | 01-junkie-inspect.png |
| 02 | combat | Over-10 toss open with Junkie alive; hand has Commons + one Elite | Commons show Junkie lock telegraph (stamp/stripe); Elite is the toss pick | 02-over10-common-lock.png |

## Pass criteria

- Both shots 1680×1040 from this PR branch tip.
- Lock telegraph readable without guessing.
- RESULT.md marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261225-junkie-cheap-habit/`
