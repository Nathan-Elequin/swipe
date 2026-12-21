# Grandpa's Map of Mount Grumblegut: v4 redo (mockups only)

Nothing here is committed, pushed or wired. All images are staged composites or headless Godot renders, not real playthrough captures.

## Files

| File | What it is |
|---|---|
| `before_after_now.png` | OLD map (before PR #700, commit 52036ca5) vs CURRENT map (tip ed0f90f2), all pools open and fogged |
| `render_old_all_open.png`, `render_old_fogged.png` | Headless Godot renders of the old map, 1680x1040 |
| `render_cur_all_open.png`, `render_cur_fogged.png` | Headless Godot renders of the current map, 1680x1040 |
| `plates/plate_v4_a.png` | v4 A background plate, 1680x1040 |
| `plates/plate_v4_b.png` | v4 B background plate, 1680x1040 |
| `mock_v4_a.png` | v4 A full mock, 1680x1040, badges, stamps, walkers, trails, close button |
| `mock_v4_b.png` | v4 B full mock, 1680x1040 |
| `compare_v4.png` | OLD \| CURRENT \| v4 A \| v4 B |
| `compose_v4.py` | Compositor used for the mocks (validated against the current render) |

## Measurements

### Seal stamps, badges, walkers (on-screen px at 1680x1040)

| Element | OLD | CURRENT | v4 A | v4 B |
|---|---|---|---|---|
| Seal stamp control (the clickable wax stamp on the badge) | 56.7 | 56.2 | 68 (+21%) | 70 (+25%) |
| Wax badge sprite (with curved handwritten name) | painted on plate, about 140-150 across incl. dashed ring | 176 sprite, art about 150-158 | 212 (+20%) | 220 (+25%) |
| Walker monster sprite (64 px source) | drawn at 0.75 = 48 | drawn at 0.75 = 48 | 0.9375 = 60 (+25%) | 1.0 = 64 (+33%) |
| Boss/emblem art inside the seal stamp | scales with the 56 px stamp | same | scales with the 68 px stamp | scales with the 70 px stamp |

Finding: the seal stamps, badges and walkers are the SAME size in the old and current maps (code and renders agree). Nathan's "too small" is most likely about how they read against the emptier, plainer v3 map and the much larger v3 hands, not an actual shrink. Either way, v4 makes them clearly bigger than both.

"Bosses" could mean the small walking monsters beside the seals or the emblem inside each seal stamp. Both are enlarged: walkers by the factors above, emblems because they scale with the stamp.

### Hands: pixel scale

Mean run length of identical pixels (higher = larger flat areas / smoother shapes), plate crops:

| Plate | Left hand | Right hand | Parchment | Cabin |
|---|---|---|---|---|
| OLD | 1.93 | 2.00 | 1.07 | 1.30 |
| CURRENT v3 | 6.86 | 7.13 | 2.27 | 2.80 |
| v4 A | 1.28 | 1.33 | 1.05 | 1.68 |
| v4 B | 1.15 | 1.19 | 1.05 | 1.41 |

On the current v3 plate the hands are smooth, flat-shaded shapes with long fingers, about 3x the run length of the parchment next to them, and they read as higher resolution and "creepy". On the old plate and both v4 plates the hands are small chunky fists with the same blocky pixel texture as the parchment.

Green hand size (bounding box, px):

| Plate | Left hand w x h | Right hand w x h |
|---|---|---|
| OLD | 180 x 156 | 183 x 158 |
| CURRENT v3 | 201 x 188 | 185 x 206 (long fingers, reaches higher) |
| v4 A | 180 x 149 | 182 x 149 |
| v4 B | 180 x 161 | 181 x 162 |

v4 hands match the old hand size and sit at the bottom corners.

## What changed in v4

Both plates were generated with GenerateImage using the old plate, the current v3 plate and the old hands as references, then aligned back to the old plate's framing (feature matching) so the parchment, hands and notes sit where they did on the old map.

Kept from Nathan's earlier decisions:
- Handwritten wax-seal badges with curved biome names, including the curved ENDLESS name. Badges are placed on the seal centres from code, so seals stay centred.
- No Grandpa's dare / Today's mountain slips.
- Walker hover capsule unchanged (code feature, not affected by the plate).
- No START HERE banner or button.
- No compass. It adds little and Nathan said it made no sense on a top-to-bottom map. Easy to add back as decoration if wanted.
- Title and subtitle kept with their existing wording.

Brought back:
- Old map's hand-drawn character: fold creases, stains, torn/curled corners, faint pencil doodles and contour sketches on the parchment, the little pine-tree rows.
- Old handwritten margin notes, same wording: "here the map gets... hazy. (pieces missing)" and "X = treasure (probably). Snacks: bring them." with the red X.
- Small chunky goblin fists with blue sleeves holding the bottom corners, drawn as part of the whole image.

Not brought back:
- The old "ENDLESS - SEALED / opens when all five cabinets are full" note beside Endless. It would sit under the bigger Endless badge, and the badge now carries the curved ENDLESS name.
- Compass, START HERE, dare/daily slips.

The two options:
- **v4 A**: the old single mountain + gatehouse sketch at the top, exactly the old map's look. Seals/badges +20%, stamps +21%, walkers +25%.
- **v4 B**: the style A mountain range with gatehouse that Nathan picked earlier, plus all the old scribbles. Seals/badges +25%, stamps +25%, walkers +33%.

## Recommendation

v4 B. It keeps the style A mountain range Nathan chose, brings back the old scribbles and margin notes, has the chunky old-style hands, and makes seals and walkers the most visibly bigger. If he prefers the exact old top sketch, v4 A is the same otherwise.

## Caveats / wiring notes

- Mocks are Python composites, not Godot captures. Walker positions use the lane rest offsets; in game they patrol.
- Bigger badges and walkers need code changes: `BADGE_SIZE` 176 -> 212 or 220, stamp draw size 56 -> 68 or 70, walker `_body.scale` 0.75 -> 0.9375 or 1.0, trail stop distance scaled with the badge, walker lane offsets pushed out (x1.12 in A, x1.15 in B) so walkers don't overlap the bigger badges, glow scaled.
- The "Deepest" Endless score label is not drawn in the mocks; with a bigger Endless badge it must sit below the badge.
- The generated plates have slight resampling softness from alignment; they were not re-snapped to a hard grid because snapping blurred the handwriting. Pixel texture matches the old plate visually.
- Real confirmation needs a Godot capture through the real player path.
