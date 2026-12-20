#!/usr/bin/env python3
"""Check that the devlog tool makes a full draft from the game's real notes.

Usage:
    py tools/devlog/test_make_devlog.py

Writes only to a temp folder. Prints DEVLOG_TEST_OK on success; exits 1 with one
line per problem otherwise.
"""
from __future__ import annotations

import json
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_devlog as md  # noqa: E402

problems: list[str] = []


def check(label: str, ok: bool) -> None:
    if not ok:
        problems.append(label)


def main() -> int:
    notes = md.load_notes()
    check("the game has at least one note", bool(notes))
    if not notes:
        print("FAIL the game has at least one note")
        return 1

    # --- Every real note makes a draft with every section and every change. ---
    names = set()
    for note in notes:
        text = md.build_draft(note)
        nid = note["id"]
        check(f"{nid}: has a title", text.startswith("# " + md.GAME))
        for section in md.SECTIONS:
            check(f"{nid}: has the section {section}", f"\n## {section}\n" in text)
        for line in note["lines"]:
            check(f"{nid}: lists the change {line[:30]}", f"\n- {line}\n" in text)
            check(f"{nid}: asks why for {line[:30]}", f"\n- **{line}**\n\n  Why: " in text)
        check(f"{nid}: opens in first person", "\nI changed " in text)
        check(f"{nid}: invites people to play", md.PLAY_URL in text and "Feedback" in text)
        check(f"{nid}: no feedback section without feedback", md.FEEDBACK_SECTION not in text or bool(md.feedback_list(note)))
        check(f"{nid}: no long dashes", "\u2014" not in text and "\u2013" not in text)
        name = md.draft_name(note)
        check(f"{nid}: its file name is new", name not in names)
        names.add(name)

    # --- Extras fill the blanks, from the note or from the extras file. ---
    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        notes_file = tmp_path / "whats-new.json"
        extra_file = tmp_path / "notes-extra.json"
        out_dir = tmp_path / "out"
        notes_file.write_text(json.dumps({"notes": [
            {
                "id": "2031-01-02",
                "title": "Test bowl",
                "lines": ["First change.", "Second change. With more.", "Third change."],
                "why": ["Reason one.", "", "Reason three."],
                "learned": "Learned on the note.",
                "because_of_feedback": [{"asked": "It was too hard.", "changed": "It is easier."}, "A plain entry."],
            },
            {"id": "older", "title": "", "lines": ["Only change."]},
        ]}), encoding="utf-8")
        extra_file.write_text(json.dumps({"notes": {
            "2031-01-02": {"ask": "Was it fun?", "learned": "Learned in the extras."},
            "older": {"why": {"1": "Keyed reason."}, "date": "2030-05-06"},
        }}), encoding="utf-8")
        common = ["--notes", str(notes_file), "--extra", str(extra_file), "--out", str(out_dir)]

        check("the tool runs for the newest note", md.main(common) == 0)
        newest = out_dir / "2031-01-02.md"
        check("the newest note's draft is written", newest.exists())
        text = newest.read_text(encoding="utf-8") if newest.exists() else ""
        check("a given reason is filled in", "Why: Reason one." in text and "Why: Reason three." in text)
        check("a missing reason stays a blank", f"**Second change. With more.**\n\n  Why: {md.BLANK}" in text)
        check("exactly one blank is left", md.blanks_left(text) == 1)
        check("the extras file wins over the note", "Learned in the extras." in text and "Learned on the note." not in text)
        check("the question is filled in", "Was it fun?" in text)
        check("the feedback section is there", f"## {md.FEEDBACK_SECTION}" in text)
        check("feedback entries are listed", "- You said: It was too hard. I changed: It is easier." in text and "- A plain entry." in text)
        check("the opening counts the feedback", "Two of the changes came from notes players sent me." in text)
        check("the title carries the date", "# Spinheritance: Test bowl (2 January 2031)" in text)

        # A filled-in draft is never lost by running the tool again.
        newest.write_text("my own words", encoding="utf-8")
        check("running again succeeds", md.main(common) == 0)
        check("running again keeps the designer's words", newest.read_text(encoding="utf-8") == "my own words")
        check("--force replaces it", md.main(common + ["--force"]) == 0 and newest.read_text(encoding="utf-8") == text)

        check("--all runs", md.main(common + ["--all"]) == 0)
        older = out_dir / "2030-05-06-older.md"
        check("a note without a date id is named by its date field", older.exists())
        older_text = older.read_text(encoding="utf-8") if older.exists() else ""
        check("a reason keyed by number is filled in", "Why: Keyed reason." in older_text)
        check("one change reads as one thing", "I changed one thing in Spinheritance" in older_text)
        check("an unknown id fails", md.main(common + ["nope"]) == 1)

    for p in problems:
        print("FAIL", p)
    print("DEVLOG_TEST_FAIL" if problems else "DEVLOG_TEST_OK")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
