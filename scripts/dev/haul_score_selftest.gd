extends SceneTree
## The haul score on the postcard: what came home, Bosses beaten and the best moment,
## added up; the hover lists the parts; old records score too.
## Run: godot --headless --path . --script res://scripts/dev/haul_score_selftest.gd
## Expect HAUL_SCORE_OK.

const H := preload("res://scripts/haul_score.gd")
const Record := preload("res://scripts/run_record.gd")
const Card := preload("res://scripts/ui/postcard_card.gd")

var failed := false


func _init() -> void:
	var home: Dictionary = Record.build({"outcome": "home", "area": "Crystal Cavern", "dungeons": 2, "items": ["Shield", "Sai", "Fangs"], "new": ["Sai"], "bosses": ["Dragon"], "moment": "exact"})
	## 3 items home, 1 new find (+2), 1 Boss (5), an exact kill (2).
	_check("a trip home adds up (%d)" % H.total(home), H.total(home) == 3 + 2 + 5 + 2)
	var lost: Dictionary = Record.build({"outcome": "lost", "area": "Ashen Crypt", "by": "Dragon", "items": ["Shield", "Sai"], "new": ["Sai"], "bosses": ["Ogre"], "moment": "last_heart"})
	_check("items left behind do not count (%d)" % H.total(lost), H.total(lost) == 5 + 5)
	_check("an empty outing scores 0", H.total(Record.build({"outcome": "lost"})) == 0)
	_check("every cheer is worth something", H.CHEERS.CHEERS.keys().all(func(k): return H.moment_points(str(k)) > 0) and H.moment_points("nonsense") == 0)
	_check("a rarer cheer never scores less than overkill", H.moment_points("way_too_much") >= H.MOMENT["overkill"])
	_check("a rarer moment is worth more", H.MOMENT["last_heart"] > H.MOMENT["boss_blocked"] and H.MOMENT["boss_blocked"] > H.MOMENT["overkill"] and H.MOMENT["overkill"] > H.MOMENT["exact"])
	_check("an old record with no lists still scores", H.total({"outcome": "home"}) == 0)

	var how: String = H.breakdown(home)
	_check("the hover lists every part", how.split("\n").size() == 4 and how.contains("(3): 3") and how.contains("+2") and how.contains("(1): 5"))
	_check("the hover for nothing says so", H.breakdown(Record.build({"outcome": "lost"})) != "")
	var parts_sum := 0
	for p in H.parts(home):
		parts_sum += int(p.pts)
	_check("the parts add up to the score", parts_sum == H.total(home))

	var text: String = "\n".join(PackedStringArray(Record.lines(home)))
	_check("the postcard shows the score", text.contains(H.line(home)) and H.line(home).contains("12"))
	## Sign-off / wish-you-were-here flavor is tabled on the core-only postcard (Dec 25 2026).
	_check("the score line is last (no sign-off)", Record.lines(home)[Record.lines(home).size() - 1] == H.line(home))
	_check("the share text carries the score", Record.share_text(home).contains("12") and Record.share_text(home).split("\n").size() <= 6)
	var hint: String = Card.score_hint(home)
	_check("the postcard wraps the score in a hover", hint.begins_with("[hint=\"") and hint.contains("[u]") and hint.contains(H.line(home)))
	_check("the hover text cannot break the markup", hint.count("[") == 4 and hint.count("]") == 4)

	print("HAUL_SCORE_FAIL" if failed else "HAUL_SCORE_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
