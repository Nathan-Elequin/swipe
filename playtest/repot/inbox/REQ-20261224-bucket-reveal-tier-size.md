---
id: REQ-20261224-bucket-reveal-tier-size
status: open
priority: high
branch: cursor/bucket-reveal-tier-size-e4b2
tip_sha: bc3fa003f890afc69fcc935767850a42af61be80
created: 2026-12-24T19:10:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New (or skip tutorial path) → finish tutorial → post-tutorial unlock screen (bucket_reveal)
---

# Bucket reveal — monsters sized by tier

Monster plaques on the right half of the post-tutorial unlock screen now scale by tier: Tier 1 compact (row of 6), Tier 2 larger (~1.18×), Tier 3 bosses largest (~1.38×). Item cards on the left stay the same.

## What to verify

- Headline still reads **The dungeon grows more dangerous.**
- Right half: Tier 1 minions are the smallest plaques; Tier 2 elites are clearly bigger; Vampire / Slime Boss / Dragon (Tier 3) are the largest and most imposing.
- Rows stay centered; no plaque overlap; bosses clear of the **Onward** button at 1680×1040 (spot-check 1280×720 if easy).
- HP heart + Attack badges, tier/crimson frames, idle motion, and hover callouts still work.
- Left half item cards look unchanged.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | unlock | after tutorial, pool 1 reveal fully popped | T1 < T2 < T3 monster plaque sizes visible; bosses dominate bottom row; Onward clear | 01-tier-sizes.png |
| 02 | unlock | hover Dragon (or Vampire) | large boss plaque highlighted; HP+ATK visible; callout clean | 02-boss-hover.png |
| 03 | unlock | 1280×720 if available | same progressive sizing, no overlap/clip | 03-720p-layout.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-bucket-reveal-tier-size/`
