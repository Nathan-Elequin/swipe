extends SceneTree
## The postcard picture's pure parts: its file name and which lines fit on it.
## Drawing needs a real screen, so it is not checked here.
## Run: godot --headless --path . --script res://scripts/dev/postcard_picture_selftest.gd
## Expect POSTCARD_PICTURE_OK.

const Pic := preload("res://scripts/ui/postcard_picture.gd")
const Record := preload("res://scripts/run_record.gd")
const COPY := preload("res://scripts/player_copy.gd")

var failed := false


func _init() -> void:
	_check("file name", Pic.file_name({"year": 2026, "month": 12, "day": 20, "hour": 9, "minute": 5}) == "spinheritance-postcard-2026-12-20-0905.png")
	var rec: Dictionary = Record.build({"when": "2026-12-15", "outcome": "home", "start": "Verdant Hollow", "area": "Crystal Cavern", "dungeons": 2, "items": ["Shield", "Sai"], "new": ["Sai"], "bosses": ["Dragon"], "moment": "exact", "dare": "two_deep", "dare_done": true, "quip": 2})
	var all: Array[String] = Record.lines(rec)
	var fit: Array[String] = Pic.picture_lines(rec)
	_check("lines fit", fit.size() <= Pic.MAX_LINES and fit.size() >= 1)
	_check("parting word kept", fit[fit.size() - 1] == all[all.size() - 1])
	_check("address is in the text file", COPY.has_key("postcard.picture.address") and COPY.text("postcard.picture.address").find("spinheritance-playtest") >= 0)
	_check("no picture without a screen", Pic.save(null) == "")
	print("POSTCARD_PICTURE_FAIL" if failed else "POSTCARD_PICTURE_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
