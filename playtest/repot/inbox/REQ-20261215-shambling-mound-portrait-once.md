---
id: REQ-20261215-shambling-mound-portrait-once
status: open
priority: normal
tip_sha: 93938f38
branch: cursor/shambling-portrait-once-683d
created: 2026-12-15T17:05:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → face Shambling Mound → Done (fresh save; godot-mcp injected input only; no dev hooks)
---

# Shambling Mound portrait once per attack chain

Shambling Mound Self Deconstruct should show the slash portrait **once** when the attack sequence starts, then repeat only the attack/hit beat (lunge, hit FX, damage numbers, SFX) until it dies. Later repeats must not replay the slash cut-in. Repeat acceleration from PR #631 stays on the hit beats (1.0x → 0.5x → 0.25x → 0.125x floor). Hornet / Shark / Damsel combos are unchanged.

## What to verify

- First Self Deconstruct swing: full slash portrait + call name once.
- Swings 2+ in the same chain: no new slash portrait overlay; lunges / HP chip / Take numbers still resolve and visibly accelerate.
- Hornet Swarm ×2 (or Shark retries) still slash on every swing (control — flag is Shambling-only).
- Reduce Motion still skips motion-heavy juice without breaking the chain.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Fresh save, Middle Progress (or Brand New), face Shambling Mound with enough Block/HP to survive several swings, press Done | First swing shows slash portrait | 01-mound-first-slash.png |
| 02 | combat | Same chain, mid-burst (hit 3+) | No slash portrait covering the stage; lunge / damage / HP chip still readable | 02-mound-later-hits-no-portrait.png |
| 03 | combat | Optional short capture of the full chain (or stills at hit 1 and hit 4+) | Portrait once, then accelerating hit-only repeats until Mound dies | 03-mound-chain-capture.png |

Prefer a short godot-mcp capture for row 03 if stills cannot show the “once then repeats” timing. Fresh save only; injected input only; no `--shots` / shot harness / QA instant.

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG / capture without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261215-shambling-mound-portrait-once/`
