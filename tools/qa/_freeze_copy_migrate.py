#!/usr/bin/env python3
"""One-shot Petrify→Freeze / Frozen / Thaw player-facing copy migration.

Rewrites conjugations in data + designer JSON. Does NOT touch internal GDScript
identifiers (petrified keys, set_petrified, etc.) — those stay for save compat.
"""
from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

# Order matters: longer / more specific first.
REPLACEMENTS = [
	(r"\bUnpetrifies\b", "Thaws"),
	(r"\bUnpetrify\b", "Thaw"),
	(r"\bunpetrifies\b", "thaws"),
	(r"\bunpetrify\b", "thaw"),
	(r"\bPetrifies\b", "Freezes"),
	(r"\bPetrified\b", "Frozen"),
	(r"\bPetrify\b", "Freeze"),
	(r"\bpetrifies\b", "freezes"),
	(r"\bpetrified\b", "frozen"),
	(r"\bpetrify\b", "freeze"),
]

# Lore stone metaphors that must become Freeze language (AUDIT).
LORE_PATCHES = {
	"monsters.gargoyle.entry": (
		"A stone grump who turns your strongest weapon to stone until the wheel turns again. He is not evil. He simply cannot abide anyone looking more dangerous than himself. I understand him completely.",
		"A stone grump who Freezes your strongest weapon until the next Spin. He is not evil. He simply cannot abide anyone looking more dangerous than himself. I understand him completely.",
	),
	"monsters.ice_queen.entry": (
		"A frost crown and a gaze that hates anything sharp. When the wheel turns onto her, every Attack Item in your belt goes to stone until you Spin again. I once kept a butter knife. She left it alone. That felt personal.",
		"A frost crown and a gaze that hates anything sharp. When the wheel turns onto her, every Attack Item in your belt is Frozen until you Spin again. I once kept a butter knife. She left it alone. That felt personal.",
	),
}

DATA_FILES = [
	"data/catalog.json",
	"data/content-board.json",
	"data/card-expectations.json",
	"data/player-copy.json",
	"data/keyword-defs.json",
	"data/lore.json",
]


def conjug(s: str) -> str:
	out = s
	for pat, rep in REPLACEMENTS:
		out = re.sub(pat, rep, out)
	return out


def walk(obj):
	if isinstance(obj, dict):
		# Rename keyword-defs key petrify → freeze (keep body, retitle).
		if "petrify" in obj and isinstance(obj["petrify"], dict) and "title" in obj["petrify"]:
			entry = obj.pop("petrify")
			entry["title"] = "Freeze"
			entry["body"] = conjug(str(entry.get("body", "")))
			# Prefer freeze id; keep petrify alias entry pointing at same text for any stale readers.
			obj["freeze"] = entry
			obj["petrify"] = {
				"title": "Freeze",
				"body": entry["body"],
				"player_show": False,
				"category": entry.get("category", "monsters"),
				"alias_of": "freeze",
			}
		# catalog keywords short defs
		if "keywords" in obj and isinstance(obj["keywords"], dict):
			kw = obj["keywords"]
			if "petrify" in kw:
				val = conjug(str(kw["petrify"]))
				kw["freeze"] = val
				# Keep alias key so older code reading keywords.petrify still works.
				kw["petrify"] = val
			for k in list(kw.keys()):
				if isinstance(kw[k], str):
					kw[k] = conjug(kw[k])
		for k, v in list(obj.items()):
			# Player-copy key rename for log.petrified → also add log.frozen
			if k == "key" and isinstance(v, str) and v == "log.petrified":
				obj[k] = "log.frozen"
			obj[k] = walk(v)
		return obj
	if isinstance(obj, list):
		return [walk(x) for x in obj]
	if isinstance(obj, str):
		return conjug(obj)
	return obj


def patch_lore(data: dict) -> None:
	# lore.json shape: {"monsters": {"gargoyle": {"entry": "..."}}}
	for dotted, (_old, new) in LORE_PATCHES.items():
		parts = dotted.split(".")
		cur = data
		for p in parts[:-1]:
			cur = cur[p]
		cur[parts[-1]] = new


def main() -> None:
	for rel in DATA_FILES:
		path = ROOT / rel
		raw = path.read_text(encoding="utf-8")
		data = json.loads(raw)
		data = walk(data)
		if rel.endswith("lore.json"):
			patch_lore(data)
		# player-copy: ensure log.frozen exists and next_spin text updated (walk already did conjug)
		# Also add alias row for log.petrified if rows are list-shaped — handled by walk on key field.
		path.write_text(json.dumps(data, indent="\t", ensure_ascii=False) + "\n", encoding="utf-8")
		print(f"migrated {rel}")

	# Dual-write player-copy keys: if log.frozen exists, also keep log.petrified alias text.
	pc_path = ROOT / "data/player-copy.json"
	pc = json.loads(pc_path.read_text(encoding="utf-8"))
	# player-copy is often {"rows":[...]} or nested by section — find by key field.
	def find_rows(o):
		if isinstance(o, list):
			return o if (o and isinstance(o[0], dict) and "key" in o[0]) else sum((find_rows(x) for x in o), [])
		if isinstance(o, dict):
			if "key" in o and "text" in o:
				return [o]
			out = []
			for v in o.values():
				out.extend(find_rows(v))
			return out
		return []

	rows = find_rows(pc)
	frozen = next((r for r in rows if r.get("key") == "log.frozen"), None)
	if frozen is not None:
		# alias for old lookups
		alias = dict(frozen)
		alias["key"] = "log.petrified"
		alias["where"] = str(alias.get("where", "")) + " (alias of log.frozen)"
		# insert only if missing
		if not any(r.get("key") == "log.petrified" for r in rows):
			# find parent list containing frozen
			def insert_near(o):
				if isinstance(o, list):
					for i, x in enumerate(o):
						if isinstance(x, dict) and x.get("key") == "log.frozen":
							o.insert(i + 1, alias)
							return True
						if insert_near(x):
							return True
				elif isinstance(o, dict):
					for v in o.values():
						if insert_near(v):
							return True
				return False
			insert_near(pc)
	pc_path.write_text(json.dumps(pc, indent="\t", ensure_ascii=False) + "\n", encoding="utf-8")
	print("player-copy dual keys ok")
	print("FREEZE_COPY_MIGRATE_OK")


if __name__ == "__main__":
	main()
