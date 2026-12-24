extends SceneTree
## Personal bests (scripts/run_bests.gd): the counting during an outing, what counts as
## a best, which records are called out as broken, old saves, and the words.
## Run: godot --headless --path . --script res://scripts/dev/run_bests_selftest.gd
## Expect RUN_BESTS_OK.

const B := preload("res://scripts/run_bests.gd")
const Record := preload("res://scripts/run_record.gd")

var failed := false


func _init() -> void:
	## --- Counting during an outing. ---
	var shut := {}
	B.note_spin(shut)
	B.note_hp_lost(shut, 2)
	B.note_clear(shut, "b1", "Verdant Hollow", false)
	_check("nothing is counted when no outing is on (the tutorial)", shut.is_empty())
	var o := {"open": true}
	for i in 14:
		B.note_spin(o)
	B.note_hp_lost(o, 0)
	_check("Spins are counted, and a hit that takes no HP is not a loss", int(o["spins"]) == 14 and int(o.get("hp_lost", 0)) == 0)
	B.note_clear(o, "b1", "Verdant Hollow", false)
	_check("a clear writes the dungeon down and starts the count again", (o["rooms"] as Array).size() == 1 and int(o["spins"]) == 0 and int(o["hp_lost"]) == 0)
	for i in 9:
		B.note_spin(o)
	B.note_hp_lost(o, 2)
	B.note_hp_lost(o, 1)
	B.note_clear(o, "b2", "Crystal Cavern", false)
	var room2: Dictionary = (o["rooms"] as Array)[1]
	_check("the second dungeon has its own Spins and HP lost", int(room2["spins"]) == 9 and int(room2["hp_lost"]) == 3 and str(room2["area"]) == "b2")
	## The tally survives being saved as text (whole numbers come back as fractions).
	var back: Variant = JSON.parse_string(JSON.stringify(o))
	B.note_spin(back)
	_check("the count carries on after a save and load", int(back["spins"]) == 1 and (back["rooms"] as Array).size() == 2)

	## --- The first outing sets marks quietly. ---
	var t1: Dictionary = B.tally(o, true, 2, 7, 0)
	var r1: Dictionary = B.update({}, t1)
	var b1: Dictionary = r1["bests"]
	_check("first marks are written down", int(b1["spins"]["b1"]["n"]) == 14 and int(b1["spins"]["b2"]["n"]) == 9 and int(b1["items"]) == 7 and int(b1["clean"]) == 1 and int(b1["streak"]) == 1 and int(b1["dungeons"]) == 2 and int(b1["endless"]) == 0)
	_check("a first mark is not a broken record", (r1["broken"] as Array).is_empty())
	_check("the stored bests are not changed in place", B.clean({}) == B.clean({}) and not t1.is_empty() and int(B.clean({})["items"]) == 0)

	## --- Beating them. ---
	var o2 := {"open": true}
	for i in 12:
		B.note_spin(o2)
	B.note_clear(o2, "b1", "Verdant Hollow", false)
	for i in 11:
		B.note_spin(o2)
	B.note_clear(o2, "b2", "Crystal Cavern", false)
	for i in 20:
		B.note_spin(o2)
	B.note_clear(o2, "b3", "Ashen Crypt", false)
	var r2: Dictionary = B.update(b1, B.tally(o2, true, 3, 9, 0))
	var b2: Dictionary = r2["bests"]
	var kinds: Array = []
	for row in r2["broken"]:
		kinds.append(str(row["kind"]))
	_check("fewer Spins is a new best, more is not", int(b2["spins"]["b1"]["n"]) == 12 and int(b2["spins"]["b2"]["n"]) == 9)
	_check("a new area is written down quietly", int(b2["spins"]["b3"]["n"]) == 20)
	_check("every record broken is listed once, best first", kinds == ["spins", "items", "clean", "streak", "dungeons"])
	_check("the Spins record names its area", str(r2["broken"][0]["area"]) == "Verdant Hollow" and int(r2["broken"][0]["n"]) == 12)
	_check("homecomings in a row count up", int(b2["streak"]) == 2 and int(b2["streak_now"]) == 2)

	## --- A lost outing. ---
	var o3 := {"open": true}
	for i in 5:
		B.note_spin(o3)
	B.note_clear(o3, "b1", "Verdant Hollow", false)
	var r3: Dictionary = B.update(b2, B.tally(o3, false, 1, 10, 0))
	var b3: Dictionary = r3["bests"]
	_check("a dungeon cleared still counts on a lost outing", int(b3["spins"]["b1"]["n"]) == 5)
	_check("items left behind are no best", int(b3["items"]) == 9)
	_check("a loss ends the row but keeps the best row", int(b3["streak_now"]) == 0 and int(b3["streak"]) == 2)
	_check("a worse outing breaks nothing else", (r3["broken"] as Array).size() == 1 and str(r3["broken"][0]["kind"]) == "spins")
	var r4: Dictionary = B.update(b3, B.tally({"open": true}, true, 0, 0, 0))
	_check("coming home starts a new row at 1", int(r4["bests"]["streak_now"]) == 1 and (r4["broken"] as Array).is_empty())

	## --- Endless. ---
	var oe := {"open": true}
	B.note_spin(oe)
	B.note_clear(oe, "b1", "Verdant Hollow", true)
	var re: Dictionary = B.update(b3, B.tally(oe, false, 1, 0, 4))
	_check("Endless dungeons do not race the area's Spins", int(re["bests"]["spins"]["b1"]["n"]) == 5)
	_check("Endless depth is kept, quietly the first time", int(re["bests"]["endless"]) == 4 and (re["broken"] as Array).is_empty())
	var re2: Dictionary = B.update(re["bests"], B.tally({"open": true}, false, 0, 0, 6))
	_check("a deeper Endless dungeon is a broken record", int(re2["bests"]["endless"]) == 6 and str(re2["broken"][0]["kind"]) == "endless")
	_check("a clear in 0 Spins is not a record", int(B.update({}, {"home": true, "rooms": [{"area": "b1", "name": "A", "spins": 0, "hp_lost": 0}]})["bests"]["spins"].size()) == 0)

	## --- Old and odd saves. ---
	var blank: Dictionary = B.clean(null)
	_check("a save with no bests loads as none yet", (blank["spins"] as Dictionary).is_empty() and int(blank["items"]) == 0 and int(blank["streak_now"]) == 0 and blank.has("endless") and blank.has("dungeons") and blank.has("clean"))
	var odd: Dictionary = B.clean({"spins": {"b1": {"n": 7.0, "name": "Verdant Hollow"}, "b2": "junk", "b3": {"n": -2}}, "items": "lots", "clean": -4, "streak": 1, "streak_now": 3.0, "junk": 9})
	_check("odd values are dropped, good ones kept", int(odd["spins"]["b1"]["n"]) == 7 and typeof(odd["spins"]["b1"]["n"]) == TYPE_INT and (odd["spins"] as Dictionary).size() == 1 and int(odd["items"]) == 0 and int(odd["clean"]) == 0 and not odd.has("junk"))
	_check("the best row is never shorter than the row in hand", int(odd["streak"]) == 3)
	_check("cleaning twice changes nothing", B.clean(b3) == B.clean(B.clean(b3)))
	var hist: Array = [
		Record.build({"outcome": "home", "dungeons": 1, "items": ["Shield", "Sai"]}),
		Record.build({"outcome": "home", "dungeons": 3, "items": ["Shield", "Sai", "Fangs", "Helmet"]}),
		Record.build({"outcome": "lost", "dungeons": 4, "items": ["A", "B", "C", "D", "E", "F"]}),
		Record.build({"outcome": "home", "dungeons": 1, "items": []}),
		Record.build({"outcome": "home", "dungeons": 1, "items": []}),
		Record.build({"outcome": "home", "dungeons": 1, "items": []}),
	]
	var seed: Dictionary = B.seed_from_history(hist)
	_check("an older save starts from its last outings", int(seed["dungeons"]) == 4 and int(seed["items"]) == 4 and int(seed["streak_now"]) == 2 and int(seed["streak"]) == 3)
	_check("no outings on file, no bests", B.seed_from_history([]) == B.clean({}))

	## --- The words. ---
	var spin_line: String = B.line("spins", 14, "Verdant Hollow")
	_check("a Spins best reads plainly (%s)" % spin_line, spin_line.contains("Spins") and spin_line.contains("Verdant Hollow") and spin_line.contains("14"))
	for k in B.KINDS:
		var words: String = B.line(str(k), 3, "Ashen Crypt")
		_check("%s has words with its number and no name tag left" % k, words.contains("3") and not words.contains("{") and words.length() <= 48)
	_check("an unknown kind has no words", B.line("score", 3) == "")
	var all: Array[String] = B.all_lines(b3, ["b3", "b2", "b1"])
	_check("the Bests page lists areas in the mountain's order, then the numbers", all.size() == 7 and all[0].contains("Ashen Crypt") and all[2].contains("Verdant Hollow") and not "\n".join(PackedStringArray(all)).contains("Endless"))
	_check("the Brag-o-Meter takes only the kinds it asks for", B.number_lines(b3, ["items", "endless"]).size() == 1 and B.number_lines({}).is_empty() and B.spin_lines({}).is_empty())
	_check("no record broken, no postcard line", B.postcard_line([]) == "" and B.postcard_line("junk") == "")
	var one: String = B.postcard_line(r3["broken"])
	_check("one record broken is one short line (%s)" % one, one.begins_with("New best: ") and one.contains("Verdant Hollow: 5"))
	var many: String = B.postcard_line(r2["broken"])
	_check("several are still one line, three at most (%s)" % many, many.begins_with("New bests: ") and many.split("; ").size() == B.POSTCARD_MAX and not many.contains("\n"))

	## --- On the outing record. ---
	var rec: Dictionary = Record.build({"outcome": "home", "area": "Verdant Hollow", "dungeons": 1, "bests": r3["broken"]})
	## Wave 2 lean postcard lines() no longer carry the bests sentence; the visual card
	## paints B.postcard_line on the Highlights row.
	_check("the postcard says so when a record was broken", B.postcard_line(rec.get("bests", [])) == one)
	_check("the record survives being built again", Record.build(rec) == rec)
	var plain: Dictionary = Record.build({"outcome": "home", "area": "Verdant Hollow", "dungeons": 1})
	_check("an older record with no bests reads as before", (plain["bests"] as Array).is_empty() and not "\n".join(PackedStringArray(Record.lines(plain))).contains("New best"))
	_check("made-up records are dropped", (Record.build({"bests": [{"kind": "score", "n": 5}, {"kind": "spins", "n": 5}, {"kind": "items", "n": 0}, "junk"]})["bests"] as Array).is_empty())

	print("RUN_BESTS_FAIL" if failed else "RUN_BESTS_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
