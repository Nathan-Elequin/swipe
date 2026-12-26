---
id: REQ-20261226-tip-smoke-hygiene-ui
status: open
priority: normal
branch: cursor/tip-smoke-hygiene-ae1c
created: 2026-12-26T01:10:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Continue into a fight; also cabin trophy hall
---

# Tip-smoke hygiene — Help Close clearance + crest tip slash form

Cloud tip-smoke hygiene PR: Help/? keywords drawer keeps Spin clear of Close; trophy crest hover tip uses `N / total` (no "brought home"). Headless selftests cover the logic; local Cherry should confirm the two seats.

## What to verify

- Help/? → Keywords: Close stays in the footer; Spin (and other keyword rows) do not paint under Close.
- Trophy hall crest hover: tip reads like `10 / 33`, not "brought home".

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | open Help/? → Keywords, scroll so Spin is near the bottom | Close clear of Spin / keyword rows | 01-help-keywords-close.png |
| 02 | cabin trophy hall | hover Collector's Crest on a rank face | tip shows `N / total` slash form | 02-crest-hover-slash.png |

## Pass criteria

- Shots at 1680×1040.
- Each expect readable in the PNG.
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261226-tip-smoke-hygiene-ui/`
