---
id: REQ-20261207-beartrap-undo-freeze
status: open
priority: high
branch: cursor/beartrap-undo-freeze-769b
created: 2026-12-07T18:20:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New (fresh save) → reach a fight that includes Kobold Trapper (Bear Trap on deck) via normal play. Input only via godot-mcp injected events — never OS-level control, no dev hooks or jump-to-screen.
---

# Bear Trap snap + Undo no longer freezes

Cloud soft-lock fuzz (seed 1) froze when Undo was pressed during a Bear Trap snap and Blood Chalice was spammed. Headless fix: Undo cancels the in-flight snap (serial check after each await), and killed combat/item tweens no longer hang forever on `await finished`.

## What to verify

- In a real fight with Kobold Trapper, let a Spin land on Bear Trap so the trap announces.
- Press Undo while the trap announces / lunges.
- Spam Blood Chalice after Undo.
- Expect: no hang; the trap either resolves cleanly or is cleanly cancelled by Undo; board and HP stay consistent.
- No OS-level mouse/keyboard; inject clicks through godot-mcp only. Fresh save; no jump-to-screen or staging hooks.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Facing Bear Trap mid-snap announce (before Undo) | Trap callout / portrait visible; HP and hotbar readable | 01-before-undo.png |
| 02 | fight | Immediately after Undo during the snap | No freeze; board restored or snap cancelled; HP consistent | 02-after-undo.png |
| 03 | fight | After spamming Blood Chalice | Still responsive; no hang; HP/board consistent | 03-after-chalice-spam.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- Game stays responsive through Undo + Chalice spam (no multi-minute freeze / RAM blow-up).
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261207-beartrap-undo-freeze/`
