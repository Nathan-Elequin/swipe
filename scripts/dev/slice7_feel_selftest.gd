extends SceneTree
## Slice 7 feel / audio wiring checks (no Godot scene required).
## Run: godot --headless --path . --script res://scripts/dev/slice7_feel_selftest.gd
## Expect SLICE7_FEEL_OK.

const FEEL := preload("res://scripts/fx/slice7_feel.gd")
const HOVER := preload("res://scripts/fx/hover_telegraph.gd")

var failed := false


func _init() -> void:
	_feel_math()
	_audio_wiring()
	_playlist_and_reel()
	_no_tier_in_captions()
	print("SLICE7_FEEL_FAIL" if failed else "SLICE7_FEEL_OK")
	quit(1 if failed else 0)


func _feel_math() -> void:
	_check("rare rank 3", FEEL.is_rare_rank(3))
	_check("not rare rank 2", not FEEL.is_rare_rank(2))
	_check(
		"full-block when blk+gain covers atk",
		FEEL.full_block_preview(0, 4, 3, false) and HOVER.block_would_be_full(0, 4, 3, false)
	)
	_check("not full-block when short", not FEEL.full_block_preview(0, 4, 6, false))
	_check("pierce never full-block preview", not FEEL.full_block_preview(0, 99, 3, true))
	var seats: Array = FEEL.hover_focus_seats([2, 4], 0, true, false)
	_check("hover focus keeps telegraph seats", seats.has(2) and seats.has(4))
	_check("hover focus falls back to facing", FEEL.hover_focus_seats([], 1, true, false) == [1])
	_check("dungeon focus constant is 0.3s", is_equal_approx(FEEL.DUNGEON_FOCUS_S, 0.30))


func _audio_wiring() -> void:
	var fx_src := FileAccess.get_file_as_string("res://scripts/audio_fx.gd")
	_check("audio has feel jitter ±1.2", fx_src.find("randf_range(-1.2, 1.2)") >= 0)
	_check("audio has round-robin index", fx_src.find("_rr_index") >= 0)
	_check("audio has spin_chain_begin", fx_src.find("func spin_chain_begin") >= 0)
	_check("audio keeps voice pool", fx_src.find("sfx_players") >= 0 and fx_src.find("var _pool") >= 0)
	_check("audio excludes music bus from jitter", fx_src.find("Music") >= 0 and fx_src.find("_allows_feel_jitter") >= 0)
	_check("audio excludes speech from jitter", fx_src.find("speech.") >= 0)
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("main begins spin chain", main_src.find("spin_chain_begin") >= 0)
	_check("main ends spin chain helper", main_src.find("_end_on_spin_stack") >= 0)
	_check("main plays rare spend feel", main_src.find("_play_rare_spend_feel") >= 0)
	_check("main dungeon focus beat", main_src.find("_dungeon_start_focus_beat") >= 0)
	_check("main full-block preview setter", main_src.find("_set_full_block_preview") >= 0)
	_check("main never preloads scripts/dev from runtime path for slice7 playlist", main_src.find("review_reel_slice7_playlist") < 0)


func _playlist_and_reel() -> void:
	var pl := FileAccess.get_file_as_string("res://scripts/dev/review_reel_slice7_playlist.gd")
	_check("playlist has eye-flow stop", pl.find("slice7_dungeon_eye_flow") >= 0)
	_check("playlist has hover pop stop", pl.find("slice7_item_hover_pop") >= 0)
	_check("playlist has full-block stop", pl.find("slice7_full_block_hover") >= 0)
	_check("playlist has will glint stop", pl.find("slice7_rare_spend_will_glint") >= 0)
	_check("playlist uses real catalog ids", pl.find("\"shield\"") >= 0 and pl.find("\"sledgehammer\"") >= 0 and pl.find("\"cleaver\"") >= 0)
	_check("playlist uses review helpers", pl.find("_slice7_review_hover_item") >= 0 and pl.find("_slice7_review_deal_six") >= 0)
	var reel := FileAccess.get_file_as_string("res://scripts/dev/review_reel.gd")
	_check("reel appends Slice 7 playlist", reel.find("SLICE7_PLAYLIST_PATH") >= 0)
	_check("reel loads slice7 on Ctrl+F9 will path", reel.find("review_reel_slice7_playlist.gd") >= 0)


func _no_tier_in_captions() -> void:
	var pl := FileAccess.get_file_as_string("res://scripts/dev/review_reel_slice7_playlist.gd")
	_check("no Tier in Slice 7 captions", pl.find("Tier") < 0 and pl.find("ATK") < 0 and pl.find("atk") < 0)


func _check(label: String, ok: bool) -> void:
	if ok:
		return
	failed = true
	push_error("SLICE7_FEEL: " + label)
