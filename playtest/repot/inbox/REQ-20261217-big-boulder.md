---
id: REQ-20261217-big-boulder
status: open
priority: normal
branch: cursor/big-boulder-4cb5
base: playtest/latest
created: 2026-12-17T23:55:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress or Brand New → Ashen Crypt fight with The Boulder in hand (dev grant / pool 3)
---

# The Boulder On-Spin sky-drop

New Uncommon Pool 3 item (`big_boulder`): unclickable. On Spin (after Boomerang, before Oligarch Wealth Tax) Attacks 7 at the highest living HP enemy, then Discards. Sky-drop from board center with a large shadow first. Pixel art pending (`flags.art = false`).

## What to verify

- Hotbar: The Boulder is unclickable / greyed like Pacemaker; face shows Spin + 7; card name reads **The Boulder**.
- On Spin with living enemies: shadow blot → boulder falls onto highest-HP seat (not from the hotbar) → hub punch + shake → Attack 7 → card Discarded.
- Highest-HP can be a non-facing neighbor; ties feel random.
- Two copies: both fire; second re-picks after the first lands.
- Empty wheel / 0 living: The Boulder stays in hand.
- Killing the facing enemy that Spin: Oligarch Wealth Tax does not fire afterward.
- Icon is the wired boulder PNG (not layers.svg / "?" tile); blot-out shadow → fall streaks → rubble impact + shake; fall/impact SFX fire.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | dungeon fight | Grant The Boulder; face a low-HP enemy with a higher-HP neighbor; hover the card | Unclickable; name The Boulder; tip matches locked ability; Spin+7 glyphs | 01-hover-passive.png |
| 02 | dungeon fight | Spin so On-Spin fires with one copy | Shadow then sky-drop onto highest HP; punch/shake; Discard | 02-sky-drop-hit.png |
| 03 | dungeon fight | Two The Boulder copies; mixed HP seats | Both fire in order; second re-targets; both gone | 03-two-boulders.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-big-boulder/`
