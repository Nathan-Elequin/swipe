extends SceneTree
## Matchup results screen — contract API, crowd compare, thin-data honesty, fx-null fallback.
## Run: godot --headless --path . --script res://scripts/dev/matchup_results_selftest.gd
## Expect MATCHUP_RESULTS_OK.

const RESULTS_PATH := "res://scripts/matchup/matchup_results.gd"


class FakeCatalog:
	func card(kind: String, id: String) -> Dictionary:
		return {
			"id": id,
			"kind": kind,
			"group": 1,
			"name": id.capitalize(),
			"text": "Ability text",
			"stats": "1/1",
			"tex": null,
		}

	func group_name(kind: String, group: int) -> String:
		if kind == "monster":
			return ["", "Minion", "Elite", "Boss"][clampi(group, 1, 3)]
		return ["", "Common", "Uncommon", "Rare"][clampi(group, 1, 3)]


class FakeFx:
	var styled_buttons: int = 0
	var styled_panels: int = 0
	var celebrated: int = 0
	var last_sfx: String = ""

	func backdrop() -> Control:
		var c := ColorRect.new()
		c.color = Color(0.2, 0.15, 0.1, 1)
		return c

	func card_view(card: Dictionary, compact: bool = false) -> Control:
		var l := Label.new()
		l.text = str(card.get("name", "?"))
		l.custom_minimum_size = Vector2(64 if compact else 96, 80)
		return l

	func style_button(_b: Variant, _primary: bool = false) -> void:
		styled_buttons += 1

	func style_panel(_p: Variant) -> void:
		styled_panels += 1

	func celebrate(_host: Variant = null) -> void:
		celebrated += 1

	func sfx(name: String) -> void:
		last_sfx = name


var failed := 0
var results


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	if not ResourceLoader.exists(RESULTS_PATH):
		_fail("missing matchup_results.gd")
		_done()
		return
	var script: Script = load(RESULTS_PATH)
	results = script.new()
	root.add_child(results)
	## Let _ready / build settle.
	for i in 4:
		await process_frame

	_check("builds without fx", results != null and is_instance_valid(results))
	_check("starts hidden", results.visible == false)
	_check("has play_again signal", results.has_signal("play_again"))
	_check("has back signal", results.has_signal("back"))

	var catalog := FakeCatalog.new()
	var picks: Array = [
		{"winner": "boot", "loser": "net", "kind": "item", "group": 1, "mode": "quick", "round": 1, "ms": 400, "session": "s1"},
		{"winner": "shield", "loser": "boot", "kind": "item", "group": 1, "mode": "quick", "round": 2, "ms": 350, "session": "s1"},
		{"winner": "net", "loser": "shield", "kind": "item", "group": 1, "mode": "quick", "round": 3, "ms": 300, "session": "s1"},
	]

	## --- fx null: plain controls still work ---
	results.show_results("item", picks, catalog, {}, null)
	await process_frame
	_check("show_results visible", results.visible == true)
	_check("yours tab has rows", results._list.get_child_count() == 3)
	_check("empty hidden on yours", results._empty.visible == false)

	## --- crowd thin: honest empty ---
	results._set_tab("crowd")
	await process_frame
	_check("thin crowd shows empty", results._empty.visible == true)
	_check("thin message mentions not enough", str(results._empty.text).findn("enough") >= 0)
	_check("thin clears list", results._list.get_child_count() == 0)

	## --- head-to-head compare ---
	var community_h2h := {
		1: {
			"kind": "item",
			"group": 1,
			"total_picks": 40,
			"cards": {},
			"pairs": {
				"boot|net": [8, 2], ## crowd agrees with pick 1 (boot)
				"boot|shield": [1, 9], ## crowd prefers shield — agrees with pick 2
				"net|shield": [6, 4], ## crowd prefers net — agrees with pick 3
			},
		},
	}
	results.show_results("item", picks, catalog, community_h2h, null)
	results._set_tab("crowd")
	await process_frame
	_check("h2h shows rows", results._list.get_child_count() == 3)
	_check("h2h summary visible", results._summary.visible == true)
	_check("h2h agreement 3/3", str(results._summary.text).find("3 of 3") >= 0)
	var cmp0: Dictionary = results._compare_pick(picks[0])
	_check("h2h source labeled", str(cmp0.get("source", "")) == "h2h")
	_check("h2h source_label mentions head-to-head", str(cmp0.get("source_label", "")).findn("head-to-head") >= 0)
	_check("h2h agreed boot", bool(cmp0.get("agreed", false)) == true)

	## --- overall win-rate fallback when pair missing ---
	var community_overall := {
		1: {
			"kind": "item",
			"group": 1,
			"total_picks": 20,
			"cards": {
				"boot": {"rating": 0.7, "wins": 14, "games": 20},
				"net": {"rating": 0.3, "wins": 6, "games": 20},
				"shield": {"rating": 0.55, "wins": 11, "games": 20},
			},
			"pairs": {},
		},
	}
	var one_pick: Array = [picks[0]]
	results.show_results("item", one_pick, catalog, community_overall, null)
	results._set_tab("crowd")
	await process_frame
	var cmp_o: Dictionary = results._compare_pick(picks[0])
	_check("overall source", str(cmp_o.get("source", "")) == "overall")
	_check("overall labeled", str(cmp_o.get("source_label", "")).findn("overall") >= 0)
	_check("overall agrees boot higher", bool(cmp_o.get("agreed", false)) == true)

	## --- update_community refreshes crowd tab ---
	results.show_results("item", picks, catalog, {}, null)
	results._set_tab("crowd")
	await process_frame
	_check("before update: thin", results._empty.visible == true)
	results.update_community(1, community_h2h[1])
	await process_frame
	_check("after update: rows", results._list.get_child_count() == 3)
	_check("after update: empty gone", results._empty.visible == false)

	## --- fx path: style + celebrate + sfx ---
	var fx := FakeFx.new()
	## Rebuild so buttons get fx.style_button on next dress — show_results uses existing buttons
	## but celebrate/sfx/backdrop still fire.
	results.show_results("item", picks, catalog, community_h2h, fx)
	await process_frame
	_check("fx celebrate called", fx.celebrated == 1)
	_check("fx done sfx", fx.last_sfx == "done")
	_check("fx backdrop attached", results.get_node_or_null("MatchupBackdrop") != null)

	## --- signals ---
	var counts := {"again": 0, "back": 0}
	results.play_again.connect(func() -> void: counts["again"] = int(counts["again"]) + 1)
	results.back.connect(func() -> void: counts["back"] = int(counts["back"]) + 1)
	results._btn_again.emit_signal("pressed")
	results._btn_back.emit_signal("pressed")
	_check("play_again emits", int(counts["again"]) == 1)
	_check("back emits", int(counts["back"]) == 1)

	## --- pair key alphabetical ---
	_check("pair key sorted", results._pair_key("net", "boot") == "boot|net")

	## --- tab.png is a 9-slice on tab buttons only (not the host panel) ---
	var src := FileAccess.get_file_as_string(RESULTS_PATH)
	_check("host panel does not stretch tab.png", src.find("_style_host_panel") >= 0 and not _host_panel_uses_tab(src))
	_check("dress_tab helper exists", src.find("func _dress_tab") >= 0)
	_check("tab 9-slice left 20", src.find("texture_margin_left = 20") >= 0)
	_check("tab 9-slice top 16", src.find("texture_margin_top = 16") >= 0)
	_check("tab 9-slice right 20", src.find("texture_margin_right = 20") >= 0)
	_check("tab 9-slice bottom 16", src.find("texture_margin_bottom = 16") >= 0)
	if ResourceLoader.exists("res://assets/matchup/tab.png"):
		var tab_sb: StyleBoxTexture = results._tab_stylebox(load("res://assets/matchup/tab.png") as Texture2D)
		_check("tab stylebox margins L20", is_equal_approx(tab_sb.texture_margin_left, 20.0))
		_check("tab stylebox margins T16", is_equal_approx(tab_sb.texture_margin_top, 16.0))
		_check("tab stylebox margins R20", is_equal_approx(tab_sb.texture_margin_right, 20.0))
		_check("tab stylebox margins B16", is_equal_approx(tab_sb.texture_margin_bottom, 16.0))
		_check("tab buttons nearest", results._tab_yours.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
		var normal: StyleBox = results._tab_yours.get_theme_stylebox("normal")
		_check("tab button uses StyleBoxTexture", normal is StyleBoxTexture)
		var host: PanelContainer = results.get_node("ResultsMargin/ResultsPanel") as PanelContainer
		var host_sb: StyleBox = host.get_theme_stylebox("panel") if host != null else null
		_check("host panel is not tab texture", not (host_sb is StyleBoxTexture))
		var font_c: Color = results._tab_yours.get_theme_color("font_color")
		_check("tab text is light", font_c.v > 0.7)

	## --- no player-facing Tier / ATK ---
	_check("no Tier in results copy literals", src.find('Tier') < 0 and src.find('"tier"') < 0)
	## Internal pick.group / community group ints are fine; ban display word Tier.
	_check("no ATK player copy", src.find("ATK") < 0 and src.find("atk") < 0)

	_done()


func _host_panel_uses_tab(src: String) -> bool:
	## True if _style_host_panel still loads the tab texture (the bug this fix removes).
	var i: int = src.find("func _style_host_panel")
	if i < 0:
		return true
	var j: int = src.find("\nfunc ", i + 1)
	var block: String = src.substr(i, j - i if j > i else src.length() - i)
	return block.find("assets/matchup/tab.png") >= 0 or block.find("_optional_tex(\"res://assets/matchup/tab") >= 0


func _check(name: String, ok: bool) -> void:
	print("CASE %s ok=%s" % [name, ok])
	if not ok:
		failed += 1
		push_error("CASE failed: %s" % name)


func _fail(msg: String) -> void:
	failed += 1
	push_error(msg)
	print("FAIL ", msg)


func _done() -> void:
	if failed > 0:
		print("MATCHUP_RESULTS_FAIL %d" % failed)
		quit(1)
	else:
		print("MATCHUP_RESULTS_OK")
		quit(0)
