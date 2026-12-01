extends SceneTree
## SPI-13: Music players must use Stream playback (web Sample ignores loop_offset).
## Run: godot --headless --path . --script res://scripts/dev/web_music_loop_selftest.gd
## Expect: WEB_MUSIC_LOOP_OK
## Cloud/headless cannot hear the audible loop — this asserts player + bed settings only.


const OK_MARK := "WEB_MUSIC_LOOP_OK"
const FAIL_MARK := "WEB_MUSIC_LOOP_FAIL"
const AUDIO := preload("res://scripts/audio_fx.gd")
const STREAM_TYPE := 1
const DEFAULT_TYPE := 0

const BIOME_LOOP_BEDS := [
	"verdant_hollow",
	"crystal_cavern",
	"ashen_crypt",
	"cinder_forge",
	"shadow_abyss",
	"between_dungeons",
]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _source_locks() or failed
	failed = _runtime() or failed
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _source_locks() -> bool:
	var failed := false
	var audio := FileAccess.get_file_as_string("res://scripts/audio_fx.gd")
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check(failed, "src.stream_const", audio.find("MUSIC_PLAYBACK_TYPE_STREAM") >= 0) or failed
	failed = _check(failed, "src.force_helper", audio.find("func _force_music_stream_playback") >= 0) or failed
	failed = _check(failed, "src.set_playback", audio.find("set_playback_type(MUSIC_PLAYBACK_TYPE_STREAM)") >= 0) or failed
	failed = _check(failed, "src.music_a_forced", audio.find("_force_music_stream_playback(_music_a)") >= 0) or failed
	failed = _check(failed, "src.music_b_forced", audio.find("_force_music_stream_playback(_music_b)") >= 0) or failed
	failed = _check(failed, "src.forge_b_forced", audio.find("_force_music_stream_playback(_forge_b)") >= 0) or failed
	failed = _check(failed, "src.forge_c_forced", audio.find("_force_music_stream_playback(_forge_c)") >= 0) or failed
	## SFX pool must not be forced to Stream.
	failed = _check(
		failed,
		"src.sfx_pool_untouched",
		audio.find("_force_music_stream_playback(_pool") < 0
		and audio.find("p.bus = \"SFX\"") >= 0
	) or failed
	failed = _check(failed, "tip_smoke.wired", smoke.find("web_music_loop_selftest.gd") >= 0) or failed
	failed = _check(failed, "tip_smoke.ok_token", smoke.find("WEB_MUSIC_LOOP_OK") >= 0) or failed
	failed = _check(failed, "no.dev.preload.audio", audio.find('preload("res://scripts/dev/') < 0) or failed
	return failed


func _runtime() -> bool:
	var failed := false
	var sfx = AUDIO.new()
	root.add_child(sfx)
	sfx.setup()

	var types: Dictionary = sfx.music_playback_types()
	for key in ["MusicA", "MusicB", "MusicForgeB", "MusicForgeC"]:
		failed = _check(
			failed,
			"playback.%s_stream" % key,
			int(types.get(key, -1)) == STREAM_TYPE
		) or failed
	failed = _check(
		failed,
		"playback.sfx_stays_default",
		int(types.get("Sfx0", -1)) == DEFAULT_TYPE
	) or failed

	for bed_id in BIOME_LOOP_BEDS:
		var snap: Dictionary = sfx.bed_loop_snapshot(bed_id)
		failed = _check(failed, "bed.%s.exists" % bed_id, not snap.is_empty()) or failed
		if snap.is_empty():
			continue
		failed = _check(failed, "bed.%s.map_loop" % bed_id, bool(snap.get("loop", false))) or failed
		failed = _check(
			failed,
			"bed.%s.stream_loop" % bed_id,
			bool(snap.get("stream_loop", false))
		) or failed

	var title: Dictionary = sfx.bed_loop_snapshot("title_theme")
	failed = _check(failed, "title.exists", not title.is_empty()) or failed
	if not title.is_empty():
		failed = _check(
			failed,
			"title.loop_offset_map",
			is_equal_approx(float(title.get("loop_offset", -1.0)), 26.281)
		) or failed
		failed = _check(
			failed,
			"title.loop_offset_stream",
			is_equal_approx(float(title.get("stream_loop_offset", -1.0)), 26.281)
		) or failed
		failed = _check(failed, "title.stream_loop", bool(title.get("stream_loop", false))) or failed

	## Verdant intro stays one-shot (finished → loop); Stream still required on players.
	var intro: Dictionary = sfx.bed_loop_snapshot("verdant_hollow_intro")
	failed = _check(failed, "intro.exists", not intro.is_empty()) or failed
	if not intro.is_empty():
		failed = _check(failed, "intro.not_loop", not bool(intro.get("loop", true))) or failed
		failed = _check(
			failed,
			"intro.stream_not_loop",
			not bool(intro.get("stream_loop", true))
		) or failed

	return failed


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("OK  ", label)
		return failed
	print("FAIL ", label)
	return true
