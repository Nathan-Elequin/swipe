# Spinheritance — Playtest Wave Log

## Wave 1 + Wave 1.5 (Dec 23, 2026 — Overnight Ship)

- **Source triage:** `/workspace/wave1/triage.md` (Nathan's Dec 22–23 ~2 hr fresh-save F5 playtest)
- **Target branch:** `playtest/latest` (synced on Cherry F5 checkout `C:\Users\Natha\Documents\boss-rush`; **not** pushed to live itch.io)
- **Verification:** `PARSE_GATE_OK 277` (0 errors), Godot 4.7.2 asset import complete, `wave1_b5a_selftest`, `flow_overhaul_selftest`, `monster_promote_selftest`, `cause9_text_legibility_selftest`, and `rest_room_signs_selftest` all passed on tip.
- **Inbox cleanup:** Removed 244 stale pre-Wave-1 `REQ-*.md` files from `playtest/repot/inbox/`; kept the 8 Wave 1 / Wave 1.5 `REQ-20261223-*.md` requests.

### Merged PRs (11 total)

#### Wave 1 — Gameplay, UI, Tutorial, Cabin & Settings
- **#876** (`3fb8f7c8`) — **Batch 1:** Combat screen, callouts, loot pick, combat log chronology, and telegraphs
- **#877** (`1baf9a05`) — **Batch 2:** Tutorial layout, highlights, pointers, copy, and sound (B1-22 to B1-33)
- **#870** (`1a2a81a2`) — **Batch 3:** Global UI chrome (fonts, top-left Goal badge, Nib dialog, keywords)
- **#871** (`c0f079ab`) — **Batch 4:** Intro polish, title biome strip, settings sound, goal picker
- **#878** (`fc9692b0`) — **Batch 5a:** Cabin front room, Grandpa's Will unlock screen & checkpoint track, Rest Area step-by-step first visit & 5-area path, trophy shelf flight fix, and settings pages
- **#868** (`d9166ff1`) — **Batch 5b:** 4-page playtest survey wizard + Melodeon polish
- **#869** (`c35f0ed6`) — **Batch 6:** Hotbar text, Help/Keywords, New tip, icon fixes

#### Wave 1.5 — Art & Wiring
- **#872** (`9546bf09`) — Title screen: Kettle Hill backdrop + wheel logo
- **#873** (`502ae416`) — Opening Cutscene overhaul plates (Nearest + verified)
- **#874** (`29da25e0`) — Sprout Overhaul — wired + verified
- **#875** (`158feba4`) — Rest Area trophy mounts + rectangular portal fill

### Watch-outs / Spot-check notes for next F5 playtest
- **Rest Area floor overflow (>5 items):** With more than 5 items on the Rest Area floor, items wrap into two rows and the top row overlaps the foot of the portal.
- **Nib in Rest Area:** Nib now stands in the Rest Area at 2x scale in addition to speaking at top-left.
- **Settings copy/reset:** "Item sparkles" is now "Shine on cards"; Video "Reset to Defaults" leaves Fullscreen unchanged.
- **Local edits preserved:** `data/editor-pending.json` was left untouched on Cherry.
