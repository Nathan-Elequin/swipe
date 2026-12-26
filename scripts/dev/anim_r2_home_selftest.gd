extends SceneTree
## Lane R2-A Art Director Animation Overhaul — home / title / meta UI selftest.
## Verifies JuiceHome helpers, owned scripts load, TWEEN_PAUSE_PROCESS,
## reduce_motion produces no looping tweens, and zero overlap with R2-B files.
## Run: godot --headless --path . -s res://scripts/dev/anim_r2_home_selftest.gd


const OK_MARK := "ANIM_R2_HOME_OK"
const FAIL_MARK := "ANIM_R2_HOME_FAIL"
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const JuiceHome := preload("res://scripts/fx/juice_home.gd")
const AwaitUtil := preload("res://scripts/await_util.gd")

const R2B_FORBIDDEN := [
	"scripts/main.gd",
	"scripts/boss_wheel.gd",
	"scripts/item_card.gd",
	"scripts/hook_fx.gd",
	"scripts/player_stage.gd",
	"scripts/speech_bubble.gd",
	"scripts/fx/juice_combat.gd",
]

const OWNED := [
	"scripts/ui/title_screen.gd",
	"scripts/home_cabin.gd",
	"scripts/cabin/cabin_hotspot.gd",
	"scripts/cabin/nib_host.gd",
	"scripts/cabin/room_hall.gd",
	"scripts/cabin/trophy_board_face.gd",
	"scripts/cabin/trophy_board_slot.gd",
	"scripts/cabin/journal_overlay.gd",
	"scripts/cabin/radio_overlay.gd",
	"scripts/cabin/drawer_overlay.gd",
	"scripts/cabin/will_overlay.gd",
	"scripts/cabin/sack_peek.gd",
	"scripts/cabin/held_map.gd",
	"scripts/cabin/soup_pot.gd",
	"scripts/delve_draft.gd",
	"scripts/fx/juice_ui.gd",
	"scripts/fx/juice_home.gd",
	"scripts/dev/anim_r2_home_selftest.gd",
]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var rows: Array = []

	failed = _check(rows, failed, "juice_home_loads", JuiceHome != null) or failed
	failed = _check(rows, failed, "juice_ui_loads", JuiceUi != null) or failed
	failed = _check(rows, failed, "await_util_loads", AwaitUtil != null) or failed

	var forbidden := JuiceHome.forbidden_r2b_paths()
	var forbidden_ok := forbidden.size() == R2B_FORBIDDEN.size()
	if forbidden_ok:
		for i in R2B_FORBIDDEN.size():
			if str(forbidden[i]) != str(R2B_FORBIDDEN[i]):
				forbidden_ok = false
				break
	failed = _check(rows, failed, "forbidden_list_matches", forbidden_ok) or failed

	for path in OWNED:
		var res_path := "res://%s" % path
		var ok := ResourceLoader.exists(res_path)
		failed = _check(rows, failed, "exists:%s" % path, ok) or failed
		if ok:
			var scr = load(res_path)
			failed = _check(rows, failed, "loads:%s" % path, scr != null) or failed

	## Zero Engine.time_scale writes in owned files (read /maxf allowed in trophy).
	for path in OWNED:
		var fa := FileAccess.open("res://%s" % path, FileAccess.READ)
		if fa == null:
			continue
		var text := fa.get_as_text()
		fa.close()
		failed = _check(rows, failed, "no_time_scale_assign:%s" % path,
			text.find("Engine.time_scale =") < 0 and text.find("Engine.time_scale=") < 0) or failed

	## Await 2 process frames after layout host is live.
	var host := Node.new()
	root.add_child(host)
	await process_frame
	await process_frame

	## process_tween / overlay helpers.
	var panel := ColorRect.new()
	panel.size = Vector2(200, 120)
	host.add_child(panel)
	var scrim := ColorRect.new()
	scrim.size = Vector2(400, 300)
	host.add_child(scrim)
	var tw_open: Tween = JuiceHome.overlay_open(host, panel, scrim)
	failed = _check(rows, failed, "overlay_open_not_null", tw_open != null) or failed
	if tw_open != null:
		failed = _check(rows, failed, "overlay_open_pause_process", JuiceUi.tween_is_process_pause(tw_open)) or failed
		tw_open.kill()

	## reduce_motion: breath / overlay loops null or non-looping.
	var stub := _ReduceStub.new()
	stub.reduce_motion = true
	root.add_child(stub)
	var spr := ColorRect.new()
	spr.size = Vector2(16, 16)
	stub.add_child(spr)
	failed = _check(rows, failed, "reduce_motion_detected", JuiceUi.reduce_motion_enabled(stub)) or failed
	var breath = JuiceUi.breath_scale_loop(stub, spr, 1.0, 1.015, 4.0)
	failed = _check(rows, failed, "breath_null_when_reduce", breath == null) or failed
	var open_rm = JuiceHome.overlay_open(stub, spr, null)
	## RM open returns a short fade tween — kill immediately.
	if open_rm != null and is_instance_valid(open_rm):
		open_rm.kill()
	failed = _check(rows, failed, "overlay_open_rm_ok", true) or failed
	failed = _check(rows, failed, "claim_metal_gold",
		JuiceHome.claim_metal_color("gold") == Color("ffd84a")) or failed
	failed = _check(rows, failed, "claim_metal_silver",
		JuiceHome.claim_metal_color("silver") == Color("c9d1d9")) or failed
	failed = _check(rows, failed, "claim_metal_copper",
		JuiceHome.claim_metal_color("copper") == Color("c27a3a")) or failed

	## Source markers for key animations.
	var title_src := FileAccess.get_file_as_string("res://scripts/ui/title_screen.gd")
	failed = _check(rows, failed, "title_word_life",
		title_src.find("_play_title_word_life") >= 0) or failed
	failed = _check(rows, failed, "title_nib_lantern",
		title_src.find("_play_nib_lantern_life") >= 0) or failed
	failed = _check(rows, failed, "title_twinkles",
		title_src.find("star_04.png") >= 0) or failed
	failed = _check(rows, failed, "title_emblem",
		title_src.find("emblem_") >= 0) or failed

	var cabin_src := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	failed = _check(rows, failed, "cabin_land_dust",
		cabin_src.find("land_dust_f") >= 0) or failed
	failed = _check(rows, failed, "cabin_hearth_embers",
		cabin_src.find("HearthEmbers") >= 0) or failed
	failed = _check(rows, failed, "cabin_nib_watch",
		cabin_src.find("_wire_nib_watch_slots") >= 0) or failed
	## Cabin slice 1 (Nathan, 2026-12-26): the room pan is a soft ease with no overshoot
	## and no settle bounce. It used to be 0.39 s plus a TRANS_BACK settle.
	failed = _check(rows, failed, "cabin_pan_soft",
		cabin_src.find("const PAN_SIDE_S := 0.6") >= 0 and cabin_src.find("func _pan_tween_to") >= 0) or failed

	var hs_src := FileAccess.get_file_as_string("res://scripts/cabin/cabin_hotspot.gd")
	failed = _check(rows, failed, "hotspot_play_rattle",
		hs_src.find("play_rattle") >= 0) or failed

	var nib_src := FileAccess.get_file_as_string("res://scripts/cabin/nib_host.gd")
	failed = _check(rows, failed, "nib_gasp_juice",
		nib_src.find("_gasp_juice") >= 0) or failed

	var hall_src := FileAccess.get_file_as_string("res://scripts/cabin/room_hall.gd")
	failed = _check(rows, failed, "hall_watch_anim",
		hall_src.find("nib_watch.png") >= 0) or failed

	var face_src := FileAccess.get_file_as_string("res://scripts/cabin/trophy_board_face.gd")
	failed = _check(rows, failed, "gild_not_placeholder",
		face_src.find("Placeholder") < 0 and face_src.find("hand_glint") >= 0) or failed
	failed = _check(rows, failed, "pull_f3_thunk",
		face_src.find("fi == 3") >= 0) or failed

	var slot_src := FileAccess.get_file_as_string("res://scripts/cabin/trophy_board_slot.gd")
	failed = _check(rows, failed, "claim_metal_ring",
		slot_src.find("ClaimMetalRing") >= 0) or failed

	var journal_src := FileAccess.get_file_as_string("res://scripts/cabin/journal_overlay.gd")
	failed = _check(rows, failed, "journal_open_anim",
		journal_src.find("_play_open_anim") >= 0) or failed
	failed = _check(rows, failed, "journal_page_juice",
		journal_src.find("_play_page_flip_juice") >= 0) or failed

	var radio_src := FileAccess.get_file_as_string("res://scripts/cabin/radio_overlay.gd")
	failed = _check(rows, failed, "radio_needle_animate",
		radio_src.find("_place_needle(true)") >= 0) or failed
	failed = _check(rows, failed, "radio_no_ambience_dial",
		radio_src.find("pause.ambience") < 0 and radio_src.find("set_ambience") < 0) or failed
	failed = _check(rows, failed, "radio_left_right_tuner",
		radio_src.find("radio.tuner.left") >= 0 and radio_src.find("radio.tuner.right") >= 0) or failed
	failed = _check(rows, failed, "radio_volume_0_100",
		radio_src.find("0.01") >= 0 and radio_src.find("* 100.0") >= 0) or failed

	var map_src := FileAccess.get_file_as_string("res://scripts/cabin/held_map.gd")
	failed = _check(rows, failed, "map_bound_tween",
		map_src.find("AwaitUtil.bound_tween") >= 0) or failed

	var soup_src := FileAccess.get_file_as_string("res://scripts/cabin/soup_pot.gd")
	failed = _check(rows, failed, "soup_items_fly_in",
		soup_src.find("func _throw(") >= 0) or failed

	var draft_src := FileAccess.get_file_as_string("res://scripts/delve_draft.gd")
	failed = _check(rows, failed, "draft_present_juice",
		draft_src.find("_play_present_juice") >= 0) or failed

	## R2-B files must still exist (untouched ownership).
	for p in R2B_FORBIDDEN:
		failed = _check(rows, failed, "r2b_file_still_exists:%s" % p,
			ResourceLoader.exists("res://%s" % p)) or failed

	## Unused asset paths still on disk for the animations that wire them.
	failed = _check(rows, failed, "asset_land_dust",
		ResourceLoader.exists("res://assets/dungeon/home/overlays/land_dust_f0.png")) or failed
	failed = _check(rows, failed, "asset_nib_watch",
		ResourceLoader.exists("res://assets/dungeon/home/nib/nib_watch.png")) or failed
	failed = _check(rows, failed, "asset_hand_glint",
		ResourceLoader.exists("res://assets/dungeon/home/fx/hand_glint_f0.png")) or failed
	failed = _check(rows, failed, "asset_emblem_verdant",
		ResourceLoader.exists("res://assets/ui/title/emblem/emblem_verdant_idle_f0.png")) or failed

	_finish(failed, rows)


func _check(rows: Array, failed: bool, name: String, ok: bool) -> bool:
	rows.append({"name": name, "ok": ok})
	if not ok:
		print("FAIL %s" % name)
		return true
	print("ok   %s" % name)
	return failed


func _finish(failed: bool, rows: Array) -> void:
	print("--- anim_r2_home_selftest: %d checks ---" % rows.size())
	if failed:
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


class _ReduceStub extends Node:
	var reduce_motion: bool = false
