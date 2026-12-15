# One file per card: what was done instead, and why (2026-12-15)

The idea was to give every card its own file, so two people editing cards never collide
in one giant file. Before moving anything I looked at where collisions actually come
from today.

## What collides today

- **Editing two different cards: no longer collides.** Since the stable save format went
  in, an edit changes only that card's lines. On 15 December the live branch was merged
  into this work twice while both sides had changed the card file (a monster's HP, an
  ability reworded, Speed Demon's rule on one side; Medallion and Bloody Gauntlets on
  the other), and the card file merged by itself both times.
- **Adding two new cards: did collide.** The card starter added every new card at the
  end of the list, so two people adding a card both changed the same last lines.

## What was done

The card starter now places a new card straight after its alphabetical neighbour by id,
in each of the three lists it writes to. Two different new cards land in different
places and merge cleanly. Tried on a copy of the data with four new cards: every file
still read correctly, each card sat after its neighbour, and no existing line was changed.

That removes the collision that was left, without moving any file.

## What the full switch would take

| What reads or writes the single card file | How many |
|---|---|
| Game scripts | 2 (and both in-game editors write it) |
| Tests | 16 |
| Tools (starter, missing-pieces table, checks, audits, the play-test bot, the playtest inbox) | 53 |
| Branches other people and agents have in flight | every one that touches a card |

Every one of those would have to change at the same moment, and every branch in flight
would hit a conflict on its next merge, because the file it edited would be gone. Four
pull requests from other agents landed on the live branch on 15 December alone. That
makes it a switch to schedule, not one to slip in beside other work.

## If you want it later

1. Pick a quiet moment: no open card work on any branch.
2. Add one reader and one writer that every script and tool goes through, still pointed
   at the single file. Land that on its own and let it settle.
3. Split the file into one file per card with a tool that can also join them back, and
   prove the join gives the same bytes.
4. Point the one reader and writer at the folder. Nothing else changes.
5. Keep the joined file for one release as a fallback, then remove it.

Steps 2 and 3 are safe at any time. Step 4 is the one that needs the quiet moment.

## Recommendation

Leave the single file as it is. Revisit only if collisions come back.
