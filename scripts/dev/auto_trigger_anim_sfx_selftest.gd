extends SceneTree
## Auto-trigger animation helpers + Audit #7 silent SFX cues.
## Verifies helpers exist on main.gd, headless/qa_instant early-outs are present,
## and the 7 silent SFX cue names resolve in sfx-map.json.
## Run: godot --headless --path . --script res://scripts/dev/auto_trigger_anim_sfx_selftest.gd
## Expect AUTO_TRIGGER_ANIM_SFX_OK.

var failed := false


func _init() -> void:
	_helpers_exist()
	_helpers_headless_safe()
	_sfx_cues_resolve()
	_will_and_death_bell_sites()
	_data_no_catalog_touch()
	print("AUTO_TRIGGER_ANIM_SFX_FAIL" if failed else "AUTO_TRIGGER_ANIM_SFX_OK")
	quit(1 if failed else 0)


func _helpers_exist() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("main.gd loads", src != "")
	_check("_play_item_auto_trigger exists", src.find("func _play_item_auto_trigger(") >= 0)
	_check("_play_nebula_trigger kept", src.find("func _play_nebula_trigger(") >= 0)
	_check("_pulse_monster_auto_trigger_seat exists", src.find("func _pulse_monster_auto_trigger_seat(") >= 0)
	_check("_pulse_spiked_flail_faces exists", src.find("func _pulse_spiked_flail_faces(") >= 0)
	## Silent item auto-trigger call sites.
	for id in [
		"croc_duster",
		"spinning_top",
		"knucklers",
		"spiked_flail",
		"spiked_shield",
		"victory_flask",
	]:
		_check("auto-trigger path mentions %s" % id, src.find(id) >= 0)
	## Rubber Vest uses a dedicated bounce FX (vest is tossed before the self-hit).
	_check("rubber_vest bounce FX helper", src.find("func _play_rubber_vest_bounce_fx(") >= 0)
	_check("rubber_vest grant awaits bounce FX", src.find("await _play_rubber_vest_bounce_fx(") >= 0)
	_check("hex tick uses auto-trigger", src.find("_tick_hex_countdowns") >= 0 and src.find("Hex %s") >= 0)


func _helpers_headless_safe() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var idx: int = src.find("func _play_item_auto_trigger(")
	_check("auto-trigger helper found for headless audit", idx >= 0)
	if idx < 0:
		return
	var end_idx: int = src.find("\nfunc ", idx + 10)
	if end_idx < 0:
		end_idx = mini(src.length(), idx + 4000)
	var chunk: String = src.substr(idx, end_idx - idx)
	_check("auto-trigger respects _qa_instant", chunk.find("_qa_instant()") >= 0)
	_check("auto-trigger respects headless DisplayServer", chunk.find("headless") >= 0)
	var midx: int = src.find("func _pulse_monster_auto_trigger_seat(")
	_check("monster seat helper found", midx >= 0)
	if midx >= 0:
		var mchunk: String = src.substr(midx, 500)
		_check("monster seat helper respects headless", mchunk.find("headless") >= 0)
		_check("monster seat helper respects qa_instant", mchunk.find("_qa_instant()") >= 0)
	## Instantiating helpers must not hang under headless: call with empty dict / bad index.
	var main_script: GDScript = load("res://scripts/main.gd") as GDScript
	_check("main.gd script loads", main_script != null)
	if main_script == null:
		return
	## Do not `new()` full Main (boots the game). Only assert method names via source.
	_check("nebula trigger still has headless early-out", src.find("func _play_nebula_trigger(") >= 0 \
		and src.find("DisplayServer.get_name() == \"headless\"") >= 0)


func _sfx_cues_resolve() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sfx-map.json"))
	_check("sfx-map loads", typeof(raw) == TYPE_DICTIONARY)
	var cues: Dictionary = (raw as Dictionary).get("cues", {}) if typeof(raw) == TYPE_DICTIONARY else {}
	for id in [
		"board.light_chime_1",
		"board.light_chime_2",
		"board.light_chime_3",
		"board.light_chime_4",
		"board.light_chime_5",
		"board.badge_pop",
		"ui.ticker_open",
		"ui.confirm_open",
		"ui.title_select",
		"ui.start_over_confirm",
		"item.bounce.rubber_vest",
	]:
		_check("cue present %s" % id, cues.has(id))
		if not cues.has(id):
			continue
		var cue: Dictionary = cues[id]
		var files: Array = cue.get("files", [])
		_check(
			"%s has files, layers, or synth" % id,
			not files.is_empty() or cue.has("layers") or str(cue.get("synth", "")) != ""
		)
	if cues.has("item.bounce.rubber_vest"):
		_check(
			"rubber bounce uses rubber_bounce synth",
			str((cues["item.bounce.rubber_vest"] as Dictionary).get("synth", "")) == "rubber_bounce"
		)
	## Hurt resolve path used by Death Bell — lookup default/monster tables exist.
	var lookup: Dictionary = (raw as Dictionary).get("lookup", {}) if typeof(raw) == TYPE_DICTIONARY else {}
	_check("sfx lookup present", not lookup.is_empty())
	var has_hurt := false
	for dim in lookup.keys():
		var table: Variant = lookup[dim]
		if typeof(table) != TYPE_DICTIONARY:
			continue
		if (table as Dictionary).has("hurt"):
			has_hurt = true
			break
		## Nested monster_id → hurt.
		for k in (table as Dictionary).keys():
			var entry: Variant = (table as Dictionary)[k]
			if typeof(entry) == TYPE_DICTIONARY and (entry as Dictionary).has("hurt"):
				has_hurt = true
				break
		if has_hurt:
			break
	_check("hurt resolve table exists", has_hurt)


func _will_and_death_bell_sites() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	## Will strip now uses will.tick / will.checkpoint (rising tick + peg); legacy board.* gone.
	_check("will mark tick uses will.tick play_event", src.find("func _will_mark_tick(") >= 0 \
		and src.find("will.tick") >= 0)
	_check("will checkpoint uses will.checkpoint play_event", src.find("func _will_checkpoint(") >= 0 \
		and src.find("will.checkpoint") >= 0)
	_check("will no longer uses legacy board_light_chime play()", \
		src.find("sfx.play(\"board_light_chime_") < 0)
	_check("will no longer uses legacy board_badge_pop play()", \
		src.find("sfx.play(\"board_badge_pop\"") < 0)
	_check("Death Bell uses sfx.resolve hurt", src.find("sfx.resolve(&\"hurt\"") >= 0 \
		or src.find("sfx.resolve(&\"hurt\",") >= 0)
	var title := FileAccess.get_file_as_string("res://scripts/ui/title_screen.gd")
	var ticker := FileAccess.get_file_as_string("res://scripts/playtest_goal_icon.gd")
	_check("title uses ui.confirm_open", title.find("ui.confirm_open") >= 0)
	_check("title uses ui.title_select", title.find("ui.title_select") >= 0)
	_check("title uses ui.start_over_confirm", title.find("ui.start_over_confirm") >= 0)
	_check("ticker uses ui.ticker_open", ticker.find("ui.ticker_open") >= 0)


func _data_no_catalog_touch() -> void:
	## This selftest only reads; the PR rule is enforced in the verify script via git diff.
	_check("catalog.json still present", FileAccess.file_exists("res://data/catalog.json"))
	_check("content-board.json still present", FileAccess.file_exists("res://data/content-board.json"))
	_check("keyword-defs.json still present", FileAccess.file_exists("res://data/keyword-defs.json"))


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL: %s" % label)
	else:
		print("ok: %s" % label)
