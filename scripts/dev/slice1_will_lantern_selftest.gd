extends SceneTree
## Slice 1 overnight: Will reveal framing, Lantern choice copy, Rest Will-value helpers,
## legacy cabinet/lever gates while will.on, and Ctrl+F9 playlist coverage.
## Run: godot --headless --path . --script res://scripts/dev/slice1_will_lantern_selftest.gd
## Expect SLICE1_WILL_LANTERN_OK.

const COPY := preload("res://scripts/player_copy.gd")
const WILL := preload("res://scripts/will_rules.gd")
const WILL_VALUE := preload("res://scripts/will_value.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")

var failed := false


func _init() -> void:
	COPY.reload()
	var rules: Dictionary = SHELL.read_json(SHELL.DATA_PATH)
	_check("campaign will.on is true", WILL.is_on(rules))

	## --- Reveal framing (inheritance, not danger) ---
	var title: String = COPY.text("will.reveal.title", "")
	_check("will.reveal.title exists", title.strip_edges() != "")
	_check("will.reveal.title is not danger framing", title.to_lower().find("dangerous") < 0)
	_check("will.reveal.title names Will / heirlooms", title.find("Will") >= 0 or title.to_lower().find("heirloom") >= 0)
	_check("bucket.title is not danger framing", COPY.text("bucket.title", "").to_lower().find("dangerous") < 0)

	## --- Lantern choice copy ---
	for key in [
		"cabin.tithe.mantel.on",
		"cabin.tithe.mantel.off",
		"cabin.tithe.peg.lit",
		"cabin.tithe.peg.dim",
		"cabin.tithe.post",
		"map.lantern.forces_verdant",
		"map.abyss.from_top",
		"rope.shut.lantern",
	]:
		var t: String = COPY.text(key, "")
		_check("words for " + key, t.strip_edges() != "")
		_check("no Tier/ATK in " + key, t.find("Tier") < 0 and t.find("ATK") < 0)
		var low: String = t.to_lower()
		_check(key + " names Defeats or Lantern road", low.find("defeat") >= 0 or low.find("lantern") >= 0)
		_check(key + " names Bellyvault or Shadow Abyss road", low.find("bellyvault") >= 0 or low.find("shadow abyss") >= 0 or low.find("verdant") >= 0)

	## --- Rest Will value math (read-only; does not mutate) ---
	var will: Dictionary = WILL.blank()
	var full: int = WILL_VALUE.home_full(rules, 1)
	_check("common home points > 0", full > 0)
	_check("half is floor of full/2", WILL_VALUE.home_half(rules, 1) == int(full / 2.0))
	var prev: Dictionary = WILL_VALUE.preview(rules, will, "boot", 1, false)
	_check("unused unpaid pays full", int(prev.get("pts", 0)) == full and str(prev.get("mode", "")) == "full")
	will["homed"] = {"boot": "full"}
	prev = WILL_VALUE.preview(rules, will, "boot", 1, false)
	_check("already homed pays none", int(prev.get("pts", 0)) == 0 and str(prev.get("mode", "")) == "already")
	will = WILL.blank()
	prev = WILL_VALUE.preview(rules, will, "boot", 1, true)
	_check("used unpaid preview pays half", int(prev.get("pts", 0)) == WILL_VALUE.home_half(rules, 1))
	_check("lantern never pays Will home", int(WILL_VALUE.preview(rules, will, "tithe_lantern", 3, false).get("pts", -1)) == 0)

	## --- Unlock helpers prefer .will for portal cabinet reminders ---
	_check(
		"portal cabinet reminder picks .will",
		COPY.unlock_key("nib.portal.reveal.cabinet", true) == "nib.portal.reveal.cabinet.will"
	)
	_check(
		"portal cabinet .will has no lever",
		COPY.unlock_text("nib.portal.reveal.cabinet", true, "").to_lower().find("lever") < 0
	)
	_check(
		"shelf hotspot .will exists",
		COPY.has_key("cabin.hot.cabinet.will")
	)

	## --- Rest Will copy ---
	for key in ["rest.will.tag", "rest.will.hover", "rest.will.haul", "rest.will.soup"]:
		_check("words for " + key, COPY.has_key(key) and COPY.text(key, "").strip_edges() != "")
		_check("no Tier in " + key, COPY.text(key, "").find("Tier") < 0)

	## --- Ctrl+F9 playlist covers the overnight path ---
	var playlist: String = FileAccess.get_file_as_string("res://scripts/dev/review_reel_will_unlock_playlist.gd")
	for id in [
		"will_ledger_cabin",
		"will_doc_cabin",
		"will_map_abyss_lantern",
		"will_locked_arch",
		"will_rest_tags",
		"will_return_hall",
		"will_area_reveal",
		"will_return_mission",
	]:
		_check("playlist has " + id, playlist.find(id) >= 0)
	var reel: String = FileAccess.get_file_as_string("res://scripts/dev/review_reel.gd")
	for fn in [
		"_do_show_will_ledger",
		"_do_open_map_abyss_lantern",
		"_do_rest_will_tags",
		"_do_will_area_reveal",
	]:
		_check("reel implements " + fn, reel.find(fn) >= 0)

	## will_value.gd is a runtime script (not under scripts/dev).
	_check("will_value.gd ships outside scripts/dev", FileAccess.file_exists("res://scripts/will_value.gd"))

	print("SLICE1_WILL_LANTERN_FAIL" if failed else "SLICE1_WILL_LANTERN_OK")
	quit(1 if failed else 0)


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", what)
