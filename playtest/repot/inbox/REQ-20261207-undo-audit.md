---
id: REQ-20261207-undo-audit
status: open
branch: playtest/latest
created: 2026-12-07
entry: cabin main / fireplace → start a fight (Challenge or Adventure)
---

# Undo mid-animation audit (real play)

Cloud cannot F5. Please verify on Cherry with **godot-mcp injected input only** (never OS-level control, no dev hooks, no jump-to-screen). Fresh save, real player path.

## Why

PR undo-class audit: Undo during in-flight snaps / lunges / banners / item resolves used to leave busy locks on or hang on killed tweens. Seed 9 Tesla spam also RAM-bombed. Need a human path check.

## Screenshots required

Save under `playtest/repot/outbox/REQ-20261207-undo-audit/shots/`.

1. **before-undo-beartrap.png** — Fight with Kobold Trapper / Bear Trap face (or Spin lands on Bear Trap); trap announce / snap started; **before** Undo.
2. **after-undo-beartrap.png** — Immediately after Undo mid-announce; board consistent, no hang.
3. **before-undo-lunge-or-banner.png** — Mid Take lunge **or** mid item banner (Shield / Chalice).
4. **after-undo-lunge-or-banner.png** — After Undo; HP / hotbar / seats consistent; input works.
5. **tesla-or-chalice-spam-after.png** — After Undo (or after a Take), spam Blood Chalice or Tesla Coil clicks; no hang; board still sane.

## Pass criteria

- No freeze / soft-lock; Take / items / Spin usable after Undo.
- Trap either resolves cleanly or is cleanly cancelled; no stuck `_walker_busy` / dead hotbar.
- Board and HP look consistent with Undo (restored) or with cancel-only empty-stack Undo (board as-is, busy cleared).

## Notes for shooter

Prefer 3–4 of the riskiest paths from the PR body (Bear Trap snap, Take lunge, item banner, chooser/mark if easy). One spam case is enough for Tesla/Chalice.
