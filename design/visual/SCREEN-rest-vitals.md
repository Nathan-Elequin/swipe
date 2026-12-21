# SCREEN rest-vitals: rest room "Comes down with you" board restyle

Look only. Same title text, same numbers, same mechanics, same top-up timing, same VITALS rect Rect2(392, 192, 300, 132). Picked mock: **A** (shallow soup bowls).

## What changes
| Part | Before (tip 6263b0fc) | After |
|---|---|---|
| Board | flat dark Panel, StyleBoxFlat #1f1a16, 3 px #6a5f52 border | hanging sign: assets/ui/rope/rope_sign_9.png NinePatch, margins 24/24/24/28 (same as the room's signs), drawn 20 px left, 16 px top, 20 px right, 24 px bottom outside VITALS (sign spans 372,176 to 712,348). Panel itself is StyleBoxEmpty |
| Title | cream #fff3d6, 6 px black outline | same text soup.vitals, dark ink #3a2414, no outline, same size and place |
| Soup half marker | lime rounded StyleBoxFlat boxes | soup_pool.png 46x20 shallow soup bowl, Nearest, 3x under the 3 hearts, 2x under the 2 boots, sitting under the icons |
| Boots | 24x24 token drawn at 40 px (1.67x) | drawn at 48 px (2x), same 2 px screen pixel as the hearts; centred on the old slot |
| Empty boots | boot tinted near-black | token_move_empty.png 24x24 outline-style empty boot (falls back to the old tint if missing) |
| Moves count (more than 6) | cream with outline | ink, no outline |
| Soup drop | 8x8 plus-shaped blob | soup_drop.png 8x8 droplet, same name so the top-up drops and pot splashes pick it up |

## Assets (target paths)
- assets/dungeon/home/soup/soup_pool.png (46x20, new)
- assets/dungeon/home/soup/token_move_empty.png (24x24, new)
- assets/dungeon/home/soup/soup_drop.png (8x8, replaces)
All Nearest, binary alpha, #100e0c outline. Made with built-in GenerateImage using live refs (token_move, heart_empty, pot soup) then tools/art/crypt_classic.py snap. Godot writes the .import files on next import.

## Files
- scripts/cabin/soup_pot.gd (see rest-vitals.patch)

## Check
- scripts/dev/soup_pot_selftest.gd with --soupshots (staged headless render, not a real playthrough) passed SOUP_POT_OK with the patch.
- Real confirmation still needs a real playthrough from a fresh save into the first rest room.
