extends SceneTree
## 3 Laws of the Wheel: copy, combat-code anchors, rules card, Ctrl+F9 stop.
## Run: godot --headless --path . --script res://scripts/dev/laws_of_wheel_selftest.gd
## Expect LAWS_OF_WHEEL_OK.

const CARD := preload("res://scripts/ui/rules_card.gd")

var failed := false


func _init() -> void:
	_laws_copy()
	_combat_anchors()
	_playlist_and_reel()
	_no_banned_words()
	print("LAWS_OF_WHEEL_FAIL" if failed else "LAWS_OF_WHEEL_OK")
	quit(1 if failed else 0)


func _laws_copy() -> void:
	_check("Laws title", CARD.laws_title() == "3 Laws of the Wheel")
	var laws: Array[String] = CARD.laws_lines()
	_check("exactly three Laws", laws.size() == 3)
	_check(
		"Law 1: On Spin finishes before bonus Spin",
		laws.size() >= 1
		and laws[0] == "All On Spin effects finish before any bonus Spin."
	)
	_check(
		"Law 2: Full Block = Defeat",
		laws.size() >= 2 and laws[1] == "Full Block = Defeat."
	)
	_check(
		"Law 3: Lose HP bypasses Block",
		laws.size() >= 3 and laws[2] == "Lose HP bypasses Block."
	)
	## Style guide: On Spin (not On-Spin), Lose HP, Defeat, Block; no enemy/tier.
	for ln in laws:
		_check("no On-Spin hyphen in: " + ln, ln.find("On-Spin") < 0)
		_check("no enemy in Laws: " + ln, ln.to_lower().find("enemy") < 0)
		_check("Law stays short: " + ln, ln.length() <= 72)


func _combat_anchors() -> void:
	## Sanity: the three Laws still match the live resolve helpers' comments / paths.
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("On Spin stack end helper exists", main_src.find("func _end_on_spin_stack") >= 0)
	_check(
		"held On Spin Defeat flushes before bonus Spin",
		main_src.find("after those effects and before any bonus Spin") >= 0
		or main_src.find("before any bonus Spin") >= 0
	)
	_check("full-block path still Defeats via _begin_slay", main_src.find("await _begin_slay") >= 0)
	_check("Lose HP uses _bleed / direct HP damage", main_src.find("func _bleed(") >= 0)
	_check("Attack uses _swing Block math", main_src.find("func _swing(") >= 0)
	_check(
		"runtime never preloads laws playlist",
		main_src.find("review_reel_laws_playlist") < 0
	)
	var rules_src := FileAccess.get_file_as_string("res://scripts/ui/rules_card.gd")
	_check("rules card builds LawsCard panel", rules_src.find("LawsCard") >= 0)
	_check("rules card keeps Laws off Keywords", rules_src.find("_laws_panel.visible = _page == \"basics\"") >= 0)


func _playlist_and_reel() -> void:
	_check(
		"laws playlist path exists",
		ResourceLoader.exists("res://scripts/dev/review_reel_laws_playlist.gd")
	)
	var pl: Script = load("res://scripts/dev/review_reel_laws_playlist.gd") as Script
	_check("laws playlist loads", pl != null)
	if pl != null:
		_check("laws playlist has one stop", pl.STOPS.size() == 1)
		var stop: Dictionary = pl.STOPS[0]
		_check("stop id is laws_of_the_wheel", str(stop.get("id", "")) == "laws_of_the_wheel")
		_check("stop opens rules", str(stop.get("after", [{}])[0].get("do", "")) == "open_rules")
		var look: String = str(stop.get("look", ""))
		_check("caption names the three Laws", look.find("On Spin") >= 0 and look.find("Full Block") >= 0 and look.find("Lose HP") >= 0)
	var reel := FileAccess.get_file_as_string("res://scripts/dev/review_reel.gd")
	_check("reel knows LAWS_PLAYLIST_PATH", reel.find("LAWS_PLAYLIST_PATH") >= 0)
	_check("reel appends laws playlist on Ctrl+F9", reel.find("review_reel_laws_playlist.gd") >= 0)
	_check("reel has open_rules step", reel.find("\"open_rules\"") >= 0 and reel.find("func _do_open_rules") >= 0)
	_check("reel closes rules between stops", reel.find("rules_card") >= 0 and reel.find("close_card") >= 0)


func _no_banned_words() -> void:
	var pl := FileAccess.get_file_as_string("res://scripts/dev/review_reel_laws_playlist.gd")
	_check("no Tier in laws playlist", pl.find("Tier") < 0 and pl.find("ATK") < 0 and pl.find("atk") < 0)
	for ln in CARD.laws_lines():
		_check("no tier in Law copy", ln.to_lower().find("tier") < 0)


func _check(label: String, ok: bool) -> void:
	if ok:
		return
	failed = true
	push_error("LAWS_OF_WHEEL: " + label)
