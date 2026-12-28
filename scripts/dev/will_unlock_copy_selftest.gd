extends SceneTree
## Grandpa's Will unlock explainers: shared `.will` copy keys exist, unlock_key prefers them
## while the Will is on, and lever/cabinet unlock lines stay for the off path.
## Run: godot --headless --path . --script res://scripts/dev/will_unlock_copy_selftest.gd
## Expect WILL_UNLOCK_COPY_OK.

const COPY := preload("res://scripts/player_copy.gd")
const WILL := preload("res://scripts/will_rules.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")

var failed := false


func _init() -> void:
	COPY.reload()
	var rules: Dictionary = SHELL.read_json(SHELL.DATA_PATH)
	_check("campaign will.on is true", WILL.is_on(rules))

	var need_on := [
		"will.p3.will",
		"will.p4.will",
		"nib.return.continue_mission.will",
		"nib.lesson.five_finds.will",
		"nib.board.first_light.2.will",
		"board.locked.tip.will",
		"board.lights.tip.will",
		"endless.complete.headline.will",
		"endless.complete.body.will",
		"map.endless.sealed_will",
		"rope.shut.sub",
		"nib.push_block.will",
		"nib.portal.cold",
	]
	for key in need_on:
		_check("words for " + key, COPY.has_key(key) and COPY.text(key, "").strip_edges() != "")

	## Shared helper prefers .will while on.
	_check(
		"unlock_key picks will.p3.will",
		COPY.unlock_key("will.p3", true) == "will.p3.will"
	)
	_check(
		"unlock_key keeps will.p3 while off",
		COPY.unlock_key("will.p3", false) == "will.p3"
	)
	_check(
		"cover p3 does not teach cabinets while on",
		COPY.unlock_text("will.p3", true, "").to_lower().find("cabinet") < 0
	)
	_check(
		"cover p4 names gold seals / Will, not Cabinet full",
		COPY.unlock_text("will.p4", true, "").to_lower().find("cabinet") < 0
		and COPY.unlock_text("will.p4", true, "").to_lower().find("will") >= 0
	)
	_check(
		"continue mission while on names Grandpa's Will",
		COPY.unlock_text("nib.return.continue_mission", true, "").find("Grandpa's Will") >= 0
	)
	_check(
		"endless headline while on is not cabinet full",
		COPY.unlock_text("endless.complete.headline", true, "").to_lower().find("cabinet") < 0
	)
	_check(
		"off path still has cabinet deed language",
		COPY.unlock_text("will.p4", false, "").to_lower().find("cabinet") >= 0
	)
	## No Tier in player-facing Will unlock lines.
	for key in need_on:
		var t: String = COPY.text(key, "")
		_check("no Tier in " + key, t.find("Tier") < 0 and t.find("ATK") < 0)

	## Dev playlist for Ctrl+F9 exists and stays under scripts/dev.
	var playlist: String = FileAccess.get_file_as_string("res://scripts/dev/review_reel_will_unlock_playlist.gd")
	_check("will unlock playlist on disk", playlist.find("will_doc_cabin") >= 0 and playlist.find("will_ledger_cabin") >= 0)
	_check("playlist covers Shadow Abyss Lantern map", playlist.find("will_map_abyss_lantern") >= 0)
	_check("playlist covers Rest Will tags", playlist.find("will_rest_tags") >= 0 and playlist.find("rest_will_tags") >= 0)
	_check("playlist covers area unlock reveal", playlist.find("will_area_reveal") >= 0)
	_check("playlist shows return-home continue mission", playlist.find("will_return_mission") >= 0 and playlist.find("show_return_mission") >= 0)
	_check("playlist marks locked rest arch", playlist.find("locked_next") >= 0)
	var reel: String = FileAccess.get_file_as_string("res://scripts/dev/review_reel.gd")
	_check("Ctrl+F9 enters will unlock reel", reel.find("enter_will_unlock") >= 0 and reel.find("ctrl_pressed") >= 0)
	_check("reel can stage return-mission line", reel.find("_do_show_return_mission") >= 0)
	_check("return-mission opens talk bar without awaiting finished", reel.find("dialog.say") >= 0 and reel.find("await _dialog.finished") < 0 and reel.find("await c._point_map_continue_mission") < 0)
	_check("open_will forces cover not ledger", reel.find("will_read = false") >= 0 and reel.find("cover_visible") >= 0)
	_check("open_will does not preload cabin_kit", reel.find("cabin_kit.gd") < 0)
	_check("lock_next_arch uses real shut hover", reel.find("_rest_locked_arch") >= 0 and reel.find("_set_delve_hot") >= 0)
	_check("rest stop duplicates playlist row before mutate", reel.find("stop.duplicate") >= 0 or reel.find("stop_live") >= 0)
	_check("quiesce closes held map", reel.find("hide_map") >= 0)
	_check("locked rest hides cabinet chips", reel.find("\"hidden\": locked") >= 0 or reel.find("\"hidden\":locked") >= 0 or reel.find("hidden\": locked") >= 0)

	print("WILL_UNLOCK_COPY_FAIL" if failed else "WILL_UNLOCK_COPY_OK")
	quit(1 if failed else 0)


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", what)
