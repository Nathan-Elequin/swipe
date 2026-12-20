#!/usr/bin/env python3
"""Turn a "What's new" note into an itch.io devlog draft, ready to fill in and paste.

The game's notes live in data/whats-new.json. This reads one note and writes a
Markdown draft under playtest/itch/devlog/. It never posts anything anywhere.

Usage:
    py tools/devlog/make_devlog.py              draft for the newest note
    py tools/devlog/make_devlog.py 2026-12-16   draft for that note id
    py tools/devlog/make_devlog.py --all        a draft for every note
    py tools/devlog/make_devlog.py --list       show the note ids
    py tools/devlog/make_devlog.py --stdout     print the draft, write nothing
    py tools/devlog/make_devlog.py --force      replace a draft that already exists

A draft that already exists is left alone unless --force is given, so words the
designer has typed into it are not lost.

Optional extra fields. The game ignores them, so they may sit on the note itself
in data/whats-new.json, or in playtest/itch/devlog/notes-extra.json as
{"notes": {"<note id>": {...}}}. The extras file wins when both have a field.

    why                  one reason per change. Either a list in the same order as
                         "lines" (use "" to leave one blank), or {"2": "reason"}
                         keyed by the change's number, counting from 1.
    learned              what the designer learned (a string, or a list of strings).
    ask                  the one question for readers.
    because_of_feedback  a list. Each entry is a sentence, or
                         {"asked": "what a player said", "changed": "what I did"}.
    date                 YYYY-MM-DD, when the note's id is not itself a date.

Prints DEVLOG_OK on success; exits 1 with one line per problem otherwise.
"""
from __future__ import annotations

import argparse
import datetime as _dt
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
NOTES = ROOT / "data" / "whats-new.json"
OUT_DIR = ROOT / "playtest" / "itch" / "devlog"
EXTRA = OUT_DIR / "notes-extra.json"

GAME = "Spinheritance"
PLAY_URL = "https://nathan-elequin.itch.io/spinheritance-playtest"

# Every gap left for the designer carries this mark, so it is easy to search for.
BLANK = "____"
DRAFT_BANNER = (
    "> DRAFT. Nothing has been posted. Fill in every " + BLANK + " (or delete a change you have nothing "
    "to say about), read it once out loud, then delete this line and paste the rest into a new "
    "itch.io devlog post."
)
SECTIONS = [
    "What changed",
    "Why",
    "What I learned",
    "What I want to know from you",
]
FEEDBACK_SECTION = "You asked, I changed"
EXTRA_FIELDS = ("why", "learned", "ask", "because_of_feedback", "date")

_MONTHS = [
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December",
]
_NUMBER_WORDS = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]


class DevlogError(Exception):
    pass


def _clean(value) -> str:
    return str(value).strip() if value is not None else ""


def load_notes(path: Path = NOTES) -> list[dict]:
    """Every usable note, newest first, read the same way the game reads them."""
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        raise DevlogError(f"cannot find {path}")
    except json.JSONDecodeError as e:
        raise DevlogError(f"{path} is not valid JSON: {e}")
    raw = data.get("notes", []) if isinstance(data, dict) else []
    out: list[dict] = []
    for n in raw if isinstance(raw, list) else []:
        if not isinstance(n, dict):
            continue
        nid = _clean(n.get("id"))
        lines = [_clean(l) for l in n.get("lines", []) if _clean(l)] if isinstance(n.get("lines"), list) else []
        if not nid or not lines:
            continue
        note = dict(n)
        note["id"] = nid
        note["title"] = _clean(n.get("title"))
        note["lines"] = lines
        out.append(note)
    return out


def load_extra(path: Path = EXTRA) -> dict:
    """The optional extras file: {note id: {field: value}}. Missing file means none."""
    if not path.exists():
        return {}
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as e:
        raise DevlogError(f"{path} is not valid JSON: {e}")
    notes = data.get("notes", {}) if isinstance(data, dict) else {}
    return {str(k): v for k, v in notes.items() if isinstance(v, dict)} if isinstance(notes, dict) else {}


def with_extra(note: dict, extra: dict) -> dict:
    merged = dict(note)
    for field in EXTRA_FIELDS:
        value = extra.get(note["id"], {}).get(field)
        if value not in (None, "", [], {}):
            merged[field] = value
    return merged


def note_date(note: dict) -> _dt.date | None:
    for candidate in (_clean(note.get("date")), note["id"]):
        m = re.match(r"^(\d{4})-(\d{2})-(\d{2})", candidate)
        if m:
            try:
                return _dt.date(int(m.group(1)), int(m.group(2)), int(m.group(3)))
            except ValueError:
                continue
    return None


def long_date(d: _dt.date) -> str:
    return f"{d.day} {_MONTHS[d.month - 1]} {d.year}"


def draft_name(note: dict, today: _dt.date | None = None) -> str:
    """<date>-<id>.md. When the id already starts with its date, the id alone."""
    nid = re.sub(r"[^A-Za-z0-9._-]+", "-", note["id"]).strip("-") or "note"
    d = note_date(note)
    if d is not None and nid.startswith(d.isoformat()):
        return f"{nid}.md"
    return f"{(d or today or _dt.date.today()).isoformat()}-{nid}.md"


def first_sentence(line: str) -> str:
    m = re.match(r"^(.+?[.!?])(\s|$)", line)
    return m.group(1) if m else line


def count_things(n: int) -> str:
    word = _NUMBER_WORDS[n] if 0 <= n < len(_NUMBER_WORDS) else str(n)
    return f"{word} thing" if n == 1 else f"{word} things"


def why_list(note: dict) -> list[str]:
    """One reason per change, "" where the designer still has to write it."""
    lines = note["lines"]
    raw = note.get("why")
    out = [""] * len(lines)
    if isinstance(raw, list):
        for i, value in enumerate(raw[: len(lines)]):
            out[i] = _clean(value)
    elif isinstance(raw, dict):
        for key, value in raw.items():
            try:
                i = int(key) - 1
            except (TypeError, ValueError):
                continue
            if 0 <= i < len(lines):
                out[i] = _clean(value)
    elif isinstance(raw, str) and raw.strip() and len(lines) == 1:
        out[0] = raw.strip()
    return out


def feedback_list(note: dict) -> list[str]:
    raw = note.get("because_of_feedback")
    if isinstance(raw, (str, dict)):
        raw = [raw]
    out: list[str] = []
    for entry in raw if isinstance(raw, list) else []:
        if isinstance(entry, dict):
            asked = _clean(entry.get("asked"))
            changed = _clean(entry.get("changed"))
            if asked and changed:
                out.append(f"You said: {asked} I changed: {changed}")
            elif asked or changed:
                out.append(asked or changed)
        elif _clean(entry):
            out.append(_clean(entry))
    return out


def opening(note: dict) -> str:
    lines = note["lines"]
    d = note_date(note)
    first = f"I changed {count_things(len(lines))} in {GAME}"
    if d is not None:
        first += f" in the update of {long_date(d)}"
    if note["title"]:
        first += f", which I named \"{note['title']}\""
    first += "."
    out = [first, f"The one I would try first: {first_sentence(lines[0])}"]
    asked = len(feedback_list(note))
    if asked:
        out.append(
            "One of the changes came from a note a player sent me."
            if asked == 1
            else f"{_NUMBER_WORDS[asked].capitalize() if asked < len(_NUMBER_WORDS) else asked} of the changes came from notes players sent me."
        )
    out.append("The full list is below, and under it I say why I made each change.")
    return " ".join(out)


def title_line(note: dict) -> str:
    d = note_date(note)
    name = note["title"] or "What's new"
    return f"{GAME}: {name}" + (f" ({long_date(d)})" if d is not None else "")


def build_draft(note: dict) -> str:
    """The whole Markdown draft for one note."""
    lines = note["lines"]
    out: list[str] = [f"# {title_line(note)}", "", DRAFT_BANNER, "", opening(note), ""]

    out += ["## What changed", ""]
    out += [f"- {l}" for l in lines]
    out.append("")

    asked = feedback_list(note)
    if asked:
        out += [f"## {FEEDBACK_SECTION}", ""]
        out += [f"- {a}" for a in asked]
        out.append("")

    out += ["## Why", ""]
    for line, why in zip(lines, why_list(note)):
        out += [f"- **{line}**", "", f"  Why: {why or BLANK}", ""]

    out += ["## What I learned", ""]
    learned = note.get("learned")
    if isinstance(learned, list):
        learned = "\n\n".join(_clean(x) for x in learned if _clean(x))
    out += [_clean(learned) or BLANK, ""]

    out += ["## What I want to know from you", "", _clean(note.get("ask")) or BLANK, ""]

    out += [
        "---",
        "",
        f"You can play {GAME} in your browser here: {PLAY_URL}",
        "To send me a note from inside the game, click Feedback or press F2 and type.",
        "",
    ]
    return "\n".join(out)


def blanks_left(text: str) -> int:
    # The banner names the mark once; that one is not a gap.
    return text.count(BLANK) - DRAFT_BANNER.count(BLANK) * text.count(DRAFT_BANNER)


def write_draft(note: dict, out_dir: Path = OUT_DIR, force: bool = False) -> tuple[Path, bool]:
    """Writes the draft. Returns (path, written); written is False when it was kept."""
    path = out_dir / draft_name(note)
    if path.exists() and not force:
        return path, False
    out_dir.mkdir(parents=True, exist_ok=True)
    path.write_text(build_draft(note), encoding="utf-8", newline="\n")
    return path, True


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Make an itch.io devlog draft from a What's new note. Posts nothing.")
    ap.add_argument("note_id", nargs="?", help="the note's id (default: the newest note)")
    ap.add_argument("--all", action="store_true", help="a draft for every note")
    ap.add_argument("--list", action="store_true", help="show the note ids and stop")
    ap.add_argument("--stdout", action="store_true", help="print the draft instead of writing a file")
    ap.add_argument("--force", action="store_true", help="replace a draft that already exists")
    ap.add_argument("--notes", type=Path, default=NOTES, help=argparse.SUPPRESS)
    ap.add_argument("--extra", type=Path, default=EXTRA, help=argparse.SUPPRESS)
    ap.add_argument("--out", type=Path, default=OUT_DIR, help=argparse.SUPPRESS)
    args = ap.parse_args(argv)

    try:
        notes = load_notes(args.notes)
        extra = load_extra(args.extra)
        if not notes:
            raise DevlogError(f"no notes in {args.notes}")
        if args.list:
            for n in notes:
                print(f"{n['id']}  {n['title']}  ({len(n['lines'])} changes)")
            return 0
        if args.all:
            picked = notes
        elif args.note_id:
            picked = [n for n in notes if n["id"] == args.note_id]
            if not picked:
                raise DevlogError(f"no note with id {args.note_id}. Ids: " + ", ".join(n["id"] for n in notes))
        else:
            picked = notes[:1]
        for note in picked:
            note = with_extra(note, extra)
            if args.stdout:
                sys.stdout.write(build_draft(note))
                continue
            path, written = write_draft(note, args.out, args.force)
            try:
                shown = path.relative_to(ROOT).as_posix()
            except ValueError:
                shown = str(path)
            if written:
                print(f"wrote {shown}  ({blanks_left(path.read_text(encoding='utf-8'))} blanks to fill)")
            else:
                print(f"kept  {shown}  (already there; --force replaces it)")
    except DevlogError as e:
        print(f"DEVLOG_FAIL {e}")
        return 1
    if not args.stdout:
        print("DEVLOG_OK nothing was posted")
    return 0


if __name__ == "__main__":
    sys.exit(main())
