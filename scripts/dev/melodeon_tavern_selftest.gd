extends SceneTree
## Snatchwick Melodeon — Storybook Tavern Jukebox (Visual Picker Option C).
## Run: godot --headless --path . --script res://scripts/dev/melodeon_tavern_selftest.gd
## Expect MELODEON_TAVERN_OK.

const OK_MARK := "MELODEON_TAVERN_OK"
const FAIL_MARK := "MELODEON_TAVERN_FAIL"
const RADIO := preload("res://scripts/cabin/radio_overlay.gd")
const Chrome := preload("res://scripts/ui/melodeon_chrome.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	await process_frame
	var failed := false
	var rows: Array = []

	failed = _src_locks(rows, failed) or failed
	failed = await _runtime(rows, failed) or failed

	print("--- melodeon_tavern_selftest: %d checks ---" % rows.size())
	print(FAIL_MARK if failed else OK_MARK)
	quit(1 if failed else 0)


func _src_locks(rows: Array, failed: bool) -> bool:
	var radio := FileAccess.get_file_as_string("res://scripts/cabin/radio_overlay.gd")
	var chrome := FileAccess.get_file_as_string("res://scripts/ui/melodeon_chrome.gd")
	failed = _check(rows, failed, "chrome_file_exists",
		ResourceLoader.exists("res://scripts/ui/melodeon_chrome.gd")) or failed
	failed = _check(rows, failed, "option_c_storybook_tavern",
		radio.find("Storybook Tavern Jukebox") >= 0 and radio.find("Option C") >= 0) or failed
	failed = _check(rows, failed, "firefly_jar_and_conduit",
		radio.find("FireflyJar") >= 0 and radio.find("BrassConduit") >= 0) or failed
	failed = _check(rows, failed, "power_flow_while_playing",
		radio.find("flowing") >= 0 and radio.find("_music_powered") >= 0) or failed
	failed = _check(rows, failed, "track_cards",
		radio.find("TrackCard_") >= 0 and radio.find("_select_station") >= 0) or failed
	failed = _check(rows, failed, "crimson_jukebox_titles",
		chrome.find("dress_jukebox_title") >= 0 and chrome.find("card_title") >= 0) or failed
	failed = _check(rows, failed, "nunito_ui_dress",
		chrome.find("dress_ui") >= 0 and chrome.find("Nunito") >= 0) or failed
	## Wave 2 / anim_r2 locks must survive the restyle.
	failed = _check(rows, failed, "tuner_keys",
		radio.find("radio.tuner.left") >= 0 and radio.find("radio.tuner.right") >= 0) or failed
	failed = _check(rows, failed, "arrow_textures",
		radio.find("arrow_l") >= 0 and radio.find("arrow_r") >= 0) or failed
	failed = _check(rows, failed, "station_cap_removed",
		radio.find("_station_cap = null") >= 0) or failed
	failed = _check(rows, failed, "gloria_hover_z",
		radio.find("z_index = 30") >= 0 or radio.find("z_index = 80") >= 0) or failed
	failed = _check(rows, failed, "plaque_and_dials",
		radio.find("plaque_style") >= 0 and radio.find("melodeon_dials") >= 0) or failed
	failed = _check(rows, failed, "no_ambience_dial",
		radio.find("pause.ambience") < 0 and radio.find("set_ambience") < 0) or failed
	failed = _check(rows, failed, "volume_0_100",
		radio.find("0.01") >= 0 and radio.find("* 100.0") >= 0) or failed
	failed = _check(rows, failed, "needle_animate",
		radio.find("_place_needle(true)") >= 0) or failed
	failed = _check(rows, failed, "no_tier_word",
		radio.find("Tier") < 0 and chrome.find("Tier") < 0) or failed
	failed = _check(rows, failed, "copy_keys_preserved",
		radio.find("radio.title") >= 0 and radio.find("radio.close") >= 0
		and radio.find("radio.gloria") >= 0 and radio.find("radio.station.%d") >= 0) or failed
	return failed


func _runtime(rows: Array, failed: bool) -> bool:
	var host := Node.new()
	root.add_child(host)
	var audio := _AudioStub.new()
	host.add_child(audio)
	var cabin := _CabinStub.new()
	cabin.sfx = _SfxStub.new()
	host.add_child(cabin.sfx)
	host.add_child(cabin)

	var radio = RADIO.new()
	host.add_child(radio)
	radio.setup(cabin, {
		"overlay_origins": {"overlays/radio_close.png": [60, 30]},
		"radio_knobs": [[40, 28], [120, 28], [200, 28], [280, 28], [360, 28]],
		"radio_tube": [138, 14, 24, 34],
		"station_dial": [66, 70, 168, 26],
		"station_knob": [262, 84],
	}, audio)
	await process_frame

	failed = _check(rows, failed, "cabinet_meta",
		radio.get_node_or_null("MelodeonCabinet") != null
		and bool(radio.get_node("MelodeonCabinet").get_meta("tavern_jukebox", false))) or failed
	failed = _check(rows, failed, "cabinet_size_1680",
		radio.get_node("MelodeonCabinet").size.x >= 1200.0
		and radio.get_node("MelodeonCabinet").size.y >= 700.0) or failed
	failed = _check(rows, failed, "firefly_jar_present",
		radio.find_child("FireflyJar", true, false) != null) or failed
	failed = _check(rows, failed, "brass_conduit_present",
		radio.find_child("BrassConduit", true, false) != null) or failed
	failed = _check(rows, failed, "four_track_cards",
		radio.find_child("TrackCard_0", true, false) != null
		and radio.find_child("TrackCard_3", true, false) != null) or failed
	failed = _check(rows, failed, "crimson_title_font",
		radio.find_child("JukeboxTitle", true, false) != null
		and (radio.find_child("JukeboxTitle", true, false) as Label).get_theme_font("font") == GameFonts.card_title()) or failed
	failed = _check(rows, failed, "now_playing_crimson",
		radio.find_child("NowPlayingTitle", true, false) != null
		and (radio.find_child("NowPlayingTitle", true, false) as Label).get_theme_font("font") == GameFonts.card_title()) or failed
	failed = _check(rows, failed, "three_dial_hooks",
		radio.find_child("DialHook_0", true, false) != null
		and radio.find_child("DialHook_2", true, false) != null
		and radio.find_child("DialHook_3", true, false) == null) or failed
	failed = _check(rows, failed, "tuner_arrows",
		radio.find_child("TunerLeft", true, false) != null
		and radio.find_child("TunerRight", true, false) != null) or failed
	failed = _check(rows, failed, "gloria_hit_z30",
		radio.find_child("GloriaHit", true, false) != null
		and int(radio.find_child("GloriaHit", true, false).z_index) >= 30) or failed

	radio.open_radio()
	await process_frame
	failed = _check(rows, failed, "open_visible", radio.visible) or failed
	failed = _check(rows, failed, "conduit_flows_when_music_on",
		bool(radio.find_child("BrassConduit", true, false).get("flowing"))) or failed

	## Mute music → power-flow stops (unlock / mute interaction preserved).
	audio.music_lin = 0.0
	radio._set_vol(1, 0.0)
	await process_frame
	failed = _check(rows, failed, "conduit_dims_when_muted",
		not bool(radio.find_child("BrassConduit", true, false).get("flowing"))) or failed
	failed = _check(rows, failed, "volume_readout_0",
		(radio.find_child("plaque_readout", true, false) != null) or radio._knob_vals.size() == 3) or failed
	if radio._knob_vals.size() >= 2 and radio._knob_vals[1] is Label:
		failed = _check(rows, failed, "music_readout_zero",
			str((radio._knob_vals[1] as Label).text) == "0") or failed

	## Track card selects station 2.
	audio.music_lin = 1.0
	radio._set_vol(1, 1.0)
	radio._select_station(2)
	await process_frame
	failed = _check(rows, failed, "track_select_station",
		int(cabin.radio_station) == 2) or failed
	failed = _check(rows, failed, "track_card_selected_meta",
		bool(radio.find_child("TrackCard_2", true, false).get_meta("selected", false))) or failed
	failed = _check(rows, failed, "track_unlocked_meta",
		bool(radio.find_child("TrackCard_2", true, false).get_meta("unlocked", false))) or failed

	## L/R tuner still steps.
	radio._step_station(1)
	await process_frame
	failed = _check(rows, failed, "step_station_wrap",
		int(cabin.radio_station) == 3) or failed

	## Chrome layout consts match 1680 design.
	failed = _check(rows, failed, "chrome_design_1680",
		Chrome.DESIGN == Vector2(1680, 1040)) or failed
	failed = _check(rows, failed, "cab_fits_viewport",
		Chrome.CAB_POS.x + Chrome.CAB_SIZE.x <= 1680.0
		and Chrome.CAB_POS.y + Chrome.CAB_SIZE.y <= 1040.0) or failed

	## Dec 25 Batch B: Gloria not double-scaled; Done + now-playing clear of volume.
	var gloria: Node2D = radio.find_child("GloriaFirefly", true, false) as Node2D
	failed = _check(rows, failed, "gloria_scale_1x",
		gloria != null and is_equal_approx(gloria.scale.x, 1.0)) or failed
	var done: Control = radio.find_child("MelodeonDone", true, false) as Control
	failed = _check(rows, failed, "done_inside_cabinet",
		done != null
		and done.position.x + done.size.x <= Chrome.CAB_SIZE.x + 1.0
		and done.position.y + done.size.y <= Chrome.CAB_SIZE.y + 1.0) or failed
	failed = _check(rows, failed, "dial_row_below_tracks",
		Chrome.DIAL_ROW_Y >= Chrome.TRACK_POS.y + Chrome.TRACK_SIZE.y + 80.0 - 0.5) or failed

	return failed


func _check(rows: Array, failed: bool, name: String, ok: bool) -> bool:
	rows.append({"name": name, "ok": ok})
	if not ok:
		print("FAIL %s" % name)
		return true
	print("ok   %s" % name)
	return failed


class _AudioStub extends Node:
	var master_lin: float = 1.0
	var music_lin: float = 1.0
	var sfx_lin: float = 1.0
	var ui_lin: float = 1.0

	func set_master(v: float) -> void:
		master_lin = clampf(v, 0.0, 1.0)

	func set_music(v: float) -> void:
		music_lin = clampf(v, 0.0, 1.0)

	func set_sfx(v: float) -> void:
		sfx_lin = clampf(v, 0.0, 1.0)

	func set_ui(v: float) -> void:
		ui_lin = clampf(v, 0.0, 1.0)


class _SfxStub extends Node:
	func loop_start(_id: StringName, _fade: float = 0.0, _db: float = 0.0) -> void:
		pass

	func loop_stop(_id: StringName, _fade: float = 0.0) -> void:
		pass

	func music_to(_id: StringName, _fade: float = 0.0) -> void:
		pass

	func play(_id: StringName) -> void:
		pass


class _CabinStub extends Node:
	var radio_station: int = 0
	var sfx
	var reduce_motion: bool = false
	var invert_scroll: bool = false
	var _hover_tag = null

	func _save() -> void:
		pass

	func show_hover_tag(_key: String, _anchor: Control, _vars: Dictionary = {}) -> void:
		pass

	func hide_hover_tag() -> void:
		pass
