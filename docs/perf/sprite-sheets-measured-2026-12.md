# Sprite sheets: measured, not built (2026-12-15)

The idea was to pack the game's animation frames, which are one small picture each, into a
handful of sheets, to help weaker laptops. Before building it I measured the three things
sheets could improve. None of them is where the cost is.

## What was measured

Desktop, windowed, 1680 x 1040, a save part-way through the campaign.

| Question | Answer |
|---|---|
| How many pictures are animation frames? | 2,825 of the 3,924 pictures in the game |
| How long does one frame take to load, cold? | 0.55 ms (74 frames for six monsters in 41 ms) |
| Draw calls on the map | 224 |
| Draw calls in the cabin | 198 |
| Draw calls in a six-monster fight | 595, for 5,497 things drawn |
| Picture memory right after starting | 324 MB by the renderer's own count |

## What that says

- **Loading.** Half a millisecond a frame is far below a visible hitch. A whole wheel of
  monsters loads in under three frames of game time. Sheets would not be noticed.
- **Draw calls.** A fight already draws about nine things per call, so the engine is
  batching well. The animated things on screen are six monsters, the hero and a few
  effects: a few dozen pictures. Sheets could merge perhaps 20 to 40 calls out of 595.
- **Memory.** A sheet holds the same pixels as the frames it replaces, so it saves none.

So sheets were not built. They would also have been a risky change: several effects
(the rank outline, the rank shimmer and petrify) read a picture edge to edge, and a frame cut from a sheet
has neighbours at its edges.

## Where the memory actually is

Almost all of the 324 MB is full-screen plates that are loaded when the game starts and
held from then on, whether or not that screen is ever opened. Each one is 6.7 MB in
memory, however small its file is. What can be reached from the screen right after
starting on a fresh save (208 MB; the rest is held in caches):

| Where | In memory |
|---|---|
| Rope room and journal overlays | 51.5 MB |
| Trophy hall: bench, shadows and light pools (five full-screen plates) | 33.3 MB |
| Story pictures (a fresh save plays the opening) | 21.6 MB |
| Area splash backgrounds | 16.0 MB |
| Cabin rooms | 13.0 MB |
| Trophy boards | 7.9 MB |
| Title, pause, map and backpack plates | about 30 MB |

Two changes would cut this, and neither was made here because each needs a look at every
screen it touches:

1. Load a screen's plates the first time it opens instead of at the start. This trades
   memory for a short pause on first open, which is why the December 1 lag work loaded
   things early.
2. Store the soft ones (the vignette, drop shadows and light pools) at a quarter of the
   size and stretch them. They are smooth gradients, so they would look the same, and
   five of them alone are 33 MB.

## Measuring again

`tools/bench/draw_calls.gd` and `tools/bench/picture_memory.gd` print these numbers. Both
need a real window and the save pointed at a temporary folder; the top of each file has
the command.
