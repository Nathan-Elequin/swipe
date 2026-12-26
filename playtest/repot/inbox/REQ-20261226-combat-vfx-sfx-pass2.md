---
id: REQ-20261226-combat-vfx-sfx-pass2
status: open
priority: high
tip_sha: 4ed134eb3
branch: cursor/combat-vfx-sfx-pass2-eacf
created: 2026-12-26T03:55:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Quiet Bell / Nebula, Needleback, Wraith or Kiss of Death, Infinite (Ouroboros Band), Chaos/Swap, Zombie Decay, Marble, Dragon Pierce
---

# Combat VFX + SFX Pass 2

Silence / Thorns / Lifelink seat badges + burst/drain VFX, plus dedicated SFX for Infinite, Ouroboros Band, Transform, Decay, Marble, and Pierce. Wheel spin timing and size must stay unchanged (1.56s cubic in-out). Nope temporary badge must still look the same.

## What to verify

- Quiet Bell / Nebula Silence: dark-violet seal/ripple on the target seat; permanent `silence_badge.png` stays on Silenced seats; `status.silence` plays (not only cloth/pluck). Wand of Nope temporary badge unchanged when Nope'd (not permanently Silenced).
- Needleback Thorns: when Thorns pokes the player, `thorns_burst.png` expands with a recoil flash and `status.thorns` plays.
- Kiss of Death / Wraith Lifelink: `lifelink_badge.png` visible on Kissed / Lifelink seats; Lifelink trigger shows a crimson drain pulse along the tether and plays `status.lifelink`.
- Infinite copy (#993 Keep-Used + mint-unused): after Use, the Used original stays Kept and an unused copy is minted; mint plays `status.infinite` (not only `hand.gain`) plus a subtle shimmer/flash on the new card. Ouroboros Band Spin uses its own cue (`item.spin.ouroboros_band`), not Hex.
- Chaos / Swap transform plays `chaos.transform` with a real `.ogg` (not silent).
- Zombie Decay plays dedicated `status.decay` (not Poison reuse).
- Marble On Spin squash plays `item.spin.marble`.
- Dragon Pierce that bypasses Block plays `player.pierce_zero`.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Quiet Bell on a living ability monster | violet seal/ripple; silence badge on seat; Nope art not used | 01-silence-seal-badge.png |
| 02 | fight | Needleback takes Attack damage vs player | thorns burst at hub + recoil flash | 02-thorns-burst-hub.png |
| 03 | fight | Kiss of Death mark on a Neighbor | lifelink badge on seat; poison drip still readable | 03-lifelink-badge-kiss.png |
| 04 | fight | Wraith Lifelink triggers (heal or bleed) | crimson tether drain pulse seat→hub | 04-lifelink-drain-pulse.png |
| 05 | fight | Infinite card used under Ouroboros Band | shimmer flash on minted copy | 05-infinite-copy-shimmer.png |
| 06 | fight | Marble in hand, Spin | marble squash + growth feel; no wheel timing change | 06-marble-grow-spin.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Wheel size and 1.56s cubic in-out spin unchanged.
- Nope temporary badge still uses `nope_badge_f*.png` when Nope'd.
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261226-combat-vfx-sfx-pass2/`
