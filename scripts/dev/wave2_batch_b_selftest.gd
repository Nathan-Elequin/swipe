extends SceneTree
## Wave 2 Batch B — cabin / Melodeon / journal / trophy locks (source + light runtime).
## Run: godot --headless --path . --script res://scripts/dev/wave2_batch_b_selftest.gd
## Expect WAVE2_BATCH_B_OK.

var failed := false


func _initialize() -> void:
	_src_locks()
	_filter_rank()
	_designed_with_logan()
	print("WAVE2_BATCH_B_FAIL" if failed else "WAVE2_BATCH_B_OK")
	quit(1 if failed else 0)


func _src_locks() -> void:
	var cabin := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	_check("sprout re-arms rock after hall-first arrive",
		cabin.find("_start_rock()") >= 0 and cabin.find("hall-first return used to leave Sprout") >= 0)
	_check("hover tag clamps on-screen", cabin.find("_place_hover_tag_above") >= 0)
	_check("trophy click opens journal", cabin.find("_open_journal_for_card") >= 0)

	var radio := FileAccess.get_file_as_string("res://scripts/cabin/radio_overlay.gd")
	_check("melodeon left/right tuner keys present",
		radio.find("radio.tuner.left") >= 0 and radio.find("radio.tuner.right") >= 0)
	_check("melodeon uses directional arrow textures",
		radio.find("arrow_l") >= 0 and radio.find("arrow_r") >= 0)
	_check("station caption removed", radio.find("_station_cap = null") >= 0)
	_check("gloria hover z on top", radio.find("z_index = 30") >= 0 or radio.find("z_index = 80") >= 0)
	_check("plaque style + dial hooks",
		radio.find("plaque_style") >= 0 and radio.find("melodeon_dials") >= 0)

	var journal := FileAccess.get_file_as_string("res://scripts/cabin/journal_overlay.gd")
	_check("search UI removed", journal.find("Search by name") < 0 and journal.find("_build_search") < 0)
	_check("index + entry modes", journal.find('mode = "index"') >= 0 and journal.find("open_entry") >= 0)
	_check("friends tab + glass dome",
		journal.find('"friends"') >= 0 and journal.find("glass_dome") >= 0)
	_check("memories photos off crease", journal.find("210.0") >= 0)
	_check("tab hits non-overlapping", journal.find("TAB_HIT_NATIVE") >= 0)

	var face := FileAccess.get_file_as_string("res://scripts/cabin/trophy_board_face.gd")
	_check("trophy count is slash form", face.find('"%s / %s"') >= 0 or face.find("_count_home") >= 0)
	_check("no brought-home COPY fill in face apply",
		face.find('board.rank.count') < 0 and face.find("{n} of {all}") < 0)

	var board := FileAccess.get_file_as_string("res://scripts/cabin/trophy_board.gd")
	_check("trophy click emits inspect_wanted",
		board.find("inspect_wanted.emit(card_id)") >= 0)
	_check("tier sign hooks", board.find("tier_sign") >= 0)

	var kit := FileAccess.get_file_as_string("res://scripts/cabin/cabin_kit.gd")
	_check("cabin scale hooks parameterized",
		kit.find("SCALE_MAIN_NIB") >= 0 and kit.find("NIB_TALK_W_CLEAR") >= 0)


func _filter_rank() -> void:
	var F := preload("res://scripts/cabin/journal_filter.gd")
	var rows := [
		{"id": "wizard", "name": "Wizard", "tier": 2},
		{"id": "goblin", "name": "Goblin", "tier": 1},
		{"id": "dragon", "name": "Dragon", "tier": 3},
		{"id": "imp", "name": "Imp", "call_name": "Grumpy Imp", "tier": 1},
	]
	var ids: Array = []
	for r in F.apply(rows, "", "rank"):
		ids.append(str(r.get("id", "")))
	_check("index sort tier then alpha", ids == ["goblin", "imp", "wizard", "dragon"])


func _designed_with_logan() -> void:
	var DW := preload("res://scripts/designed_with.gd")
	var cat_txt := FileAccess.get_file_as_string("res://data/catalog.json")
	_check("catalog credits fungal_colony to Logan",
		cat_txt.find('"id": "fungal_colony"') >= 0 and cat_txt.find('"designed_with": "Logan"') >= 0)
	var row := {"id": "fungal_colony", "name": "Fungal Colony", "designed_with": "Logan", "status": "live"}
	var line: String = DW.journal_line(row)
	_check("journal line names Logan", line.find("Logan") >= 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
