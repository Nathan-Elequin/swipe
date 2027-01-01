# Spinheritance

Read `AGENTS.md` first. It is the single start-here page for this repo: what is true
today, the words to use, which branch is live, where things live, and how to check a
change without touching the real save.

## Newest design wins (Nathan, 2027-01-01)

- Nathan's newest saved design for any card, item, monster, animation, or screen supersedes every older version: older card text, older catalog fields (`flow` / `defined` / `explainer` / `reminder` / `log_hint`), older content-board text, older local files, and older tests.
- Tests follow the newest design, never the reverse. Never change game data or behaviour to make a stale test pass; update the test.
- When merging or preserving local edits, check you are not re-introducing an older version of something changed more recently (the Dec 29 preserve commit and the #1094 tip-smoke fix rolled back Fairweather, Powder Keg, Sprout's run-home, and more). Compare against git history; keep the newest intentional edit.
- Where catalog and content-board disagree, the side Nathan edited most recently wins, card by card; make all fields and runtime match it.
- Only ask Nathan (as a clickable question) when two edits are equally new and genuinely conflict.
- Never force-push, reset, stash, or touch `data/editor-pending.json`.

Full copy: `AGENTS.md` and `.cursor/rules/newest-design-wins.mdc`.
