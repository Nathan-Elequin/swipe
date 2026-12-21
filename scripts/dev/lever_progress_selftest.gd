extends SceneTree
## Lever progress: the pause menu's "n more new finds light it" and the rope's
## "3 new finds. That lights the lever." Pure rules with a made-up mountain.
## Run: godot --headless --path . --script res://scripts/dev/lever_progress_selftest.gd
## Expect LEVER_PROGRESS_OK.

const L := preload("res://scripts/lever_progress.gd")

const RULES := {
	"cabinet_quota": 5,
	"biomes": [{"id": "b1", "name": "Verdant Hollow"}, {"id": "b2", "name": "Crystal Cavern"}],
	"endless": {"id": "endless", "name": "Endless"},
}

var failed := false


func _init() -> void:
	var faces: Array = [
		{"pool_id": "b1", "name": "Verdant Hollow", "index": 0, "ids": ["a1", "a2", "a3", "a4", "a5", "a6"]},
		{"pool_id": "b2", "name": "Crystal Cavern", "index": 1, "ids": ["c1", "c2", "c3", "c4", "c5", "c6"]},
	]
	## --- Nothing home yet. ---
	var st := {"banked": {}, "map_pieces": []}
	var t: Dictionary = L.target(RULES, st, faces)
	_check("fresh save aims at the first lever", str(t.kind) == "need" and str(t.board) == "Verdant Hollow" and int(t.left) == 5)
	_check("pause line names the board and the count", L.pause_line(RULES, st, faces).contains("5 more new finds"))

	## --- Three home. ---
	st = {"banked": {"a1": "b1", "a2": "b1", "a3": "b1"}, "map_pieces": []}
	t = L.target(RULES, st, faces)
	_check("3 of 5 home leaves 2", int(t.have) == 3 and int(t.left) == 2)
	var h: Dictionary = L.haul(RULES, st, faces, ["a1", "a4", "a4", "c1", "lantern", ""])
	_check("only new board finds count, once each", int(h.new) == 2)
	_check("one short of the lever lights nothing", (h.lights as Array).is_empty() and int(h.left) == 1)
	_check("rope line says what is still needed", L.haul_line(RULES, st, faces, ["a4"]).contains("still needs 1"))
	h = L.haul(RULES, st, faces, ["a4", "a5"])
	_check("reaching 5 lights the lever", (h.lights as Array) == ["Verdant Hollow"] and int(h.left) == 0)
	_check("rope line says it lights the lever", L.haul_line(RULES, st, faces, ["a4", "a5", "c2"]).contains("That lights the Verdant Hollow lever."))
	_check("an empty-handed climb says so", L.haul_line(RULES, st, faces, ["a1"]) != "" and int(L.haul(RULES, st, faces, ["a1"]).new) == 0)

	## --- Lit but not pulled, then pulled. ---
	st = {"banked": {"a1": "b1", "a2": "b1", "a3": "b1", "a4": "b1", "a5": "b1"}, "map_pieces": []}
	t = L.target(RULES, st, faces)
	_check("a lit lever waits to be pulled", str(t.kind) == "ready" and str(t.next) == "Crystal Cavern")
	h = L.haul(RULES, st, faces, ["a6"])
	_check("a lit lever is not lit again", (h.lights as Array).is_empty())
	st["map_pieces"] = ["b2"]
	t = L.target(RULES, st, faces)
	_check("after the pull, the next board is the aim", str(t.kind) == "need" and str(t.board) == "Crystal Cavern" and int(t.left) == 5)

	## --- Everything pulled. ---
	st["endless_unlocked"] = true
	t = L.target(RULES, st, faces)
	_check("every lever pulled", str(t.kind) == "done" and L.pause_line(RULES, st, faces) != "")
	_check("no boards, no line", L.pause_line(RULES, st, []) == "")

	print("LEVER_PROGRESS_FAIL" if failed else "LEVER_PROGRESS_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
