extends SceneTree
## Slice 6: lever cutscene + reveal copy for Crystal / Ashen / Cinder.
## Asserts every required key exists and is non-empty; tease escalation markers present.
## Run: godot --headless --path . --script res://scripts/dev/portal_cutscene_copy_selftest.gd
## Expect: PORTAL_CUTSCENE_COPY_OK


const COPY := preload("res://scripts/player_copy.gd")

const BIOMES := [
	{
		"slug": "crystal",
		"parts": ["1", "2", "rumble_wake", "map", "reveal.1", "reveal.2", "reveal.cabinet"],
		"opened_needle": "Crystal Cavern",
		"from_needle": "Verdant Hollow",
		"cabinet_needle": "Ashen Crypt",
	},
	{
		"slug": "ashen",
		"parts": ["1", "2", "rumble_wake", "map", "reveal.1", "reveal.2", "reveal.cabinet"],
		"opened_needle": "Ashen Crypt",
		"from_needle": "Crystal Cavern",
		"cabinet_needle": "Cinder Forge",
	},
	{
		"slug": "cinder",
		"parts": ["1", "2", "rumble_wake", "map", "reveal.1", "reveal.2", "reveal.cabinet"],
		"opened_needle": "Cinder Forge",
		"from_needle": "Ashen Crypt",
		"cabinet_needle": "Abyss",
	},
]

const FORBIDDEN_LOWER := ["tier", "atk", "lantern"]


func _init() -> void:
	COPY.reload()
	var failed := false
	failed = _check_biomes() or failed
	failed = _check_generics() or failed
	failed = _check_abyss_reminder() or failed
	failed = _check_doc() or failed
	if failed:
		print("PORTAL_CUTSCENE_COPY_FAIL")
		quit(1)
		return
	print("PORTAL_CUTSCENE_COPY_OK")
	quit(0)


func _check_biomes() -> bool:
	var failed := false
	for row in BIOMES:
		var slug: String = str(row["slug"])
		for part in row["parts"]:
			var key := "nib.portal.%s.%s" % [slug, part]
			var text: String = COPY.text(key, "")
			failed = _check(failed, "exists.%s" % key, text.strip_edges() != "") or failed
			var low := text.to_lower()
			for bad in FORBIDDEN_LOWER:
				failed = _check(failed, "no_%s.%s" % [bad, key], low.find(bad) < 0) or failed
		## 2026-12-20 (Nib at the portals): line 1 says what opened, line 2 how to get there.
		var line1: String = COPY.text("nib.portal.%s.1" % slug, "")
		var line2: String = COPY.text("nib.portal.%s.2" % slug, "")
		failed = _check(failed, "opened.%s" % slug, line1.find(str(row["opened_needle"])) >= 0) or failed
		failed = _check(
			failed,
			"next_step.%s" % slug,
			line2.find("go deeper") >= 0 and line2.find(str(row["from_needle"])) >= 0
		) or failed
		var cab: String = COPY.text("nib.portal.%s.reveal.cabinet" % slug, "")
		failed = _check(
			failed,
			"cabinet.%s" % slug,
			cab.find("five") >= 0 or cab.find("Five") >= 0
		) or failed
		failed = _check(
			failed,
			"cabinet.next.%s" % slug,
			cab.find(str(row["cabinet_needle"])) >= 0
		) or failed
	return failed


func _check_generics() -> bool:
	var failed := false
	for key in [
		"nib.portal.1",
		"nib.portal.2",
		"nib.portal.rumble_wake",
		"nib.portal.map",
		"nib.portal.reveal.1",
		"nib.portal.reveal.2",
		"nib.portal.reveal.cabinet",
	]:
		var text: String = COPY.text(key, "")
		failed = _check(failed, "generic.%s" % key, text.strip_edges() != "") or failed
	return failed


func _check_abyss_reminder() -> bool:
	var failed := false
	var key := "nib.portal.shadow.reveal.cabinet"
	var text: String = COPY.text(key, "")
	var low := text.to_lower()
	failed = _check(failed, "exists.%s" % key, text.strip_edges() != "") or failed
	## 2026-12-20: shown right after the Cinder lever opens the Abyss. Say what comes next:
	## the Abyss's own lever (to Endless) and the true-end tease. Never "no lever".
	failed = _check(failed, "abyss.own_lever", text.find("Shadow Abyss") >= 0 and low.find("lever") >= 0) or failed
	failed = _check(failed, "abyss.no_false_no_lever", low.find("no lever") < 0) or failed
	failed = _check(failed, "abyss.no_lantern", low.find("lantern") < 0) or failed
	failed = _check(failed, "abyss.true_end_tease", low.find("true end") >= 0 and low.find("verdant") >= 0) or failed
	failed = _check(
		failed,
		"abyss.not_only_long_road",
		low.find("only the long road") < 0
	) or failed
	return failed


func _check_doc() -> bool:
	var failed := false
	var doc := FileAccess.get_file_as_string("res://docs/copy/lever-biome-cutscenes-2026-12-01.md")
	failed = _check(failed, "doc.exists", doc.strip_edges() != "") or failed
	for slug in ["crystal", "ashen", "cinder"]:
		failed = _check(
			failed,
			"doc.%s.cabinet" % slug,
			doc.find("nib.portal.%s.reveal.cabinet" % slug) >= 0
		) or failed
	failed = _check(failed, "doc.tease", doc.find("Tease escalation") >= 0) or failed
	return failed


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("OK ", label)
		return failed
	print("FAIL ", label)
	return true
