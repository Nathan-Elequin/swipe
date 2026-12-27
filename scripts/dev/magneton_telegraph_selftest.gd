extends SceneTree
## Magneton (Magnanimous) telegraph: how his constant pull looks and sounds.
## The Move rule itself is covered by magneton_selftest.gd and is not touched here.
##
##  (a) leaning art is mirrored by wheel side, and follows him when the wheel turns
##  (b) the faced seat uses the normal facing idle, never the lean
##  (c) an active Magneton keeps animating while unfaced (Reduce Motion aside)
##  (d) Silence: upright idle, no arrow warble, no pull sound
##  (e) hovering a Move arrow he blocks: rhythmic tug + lit Magneton + sound,
##      and only when he is the blocker (not when out of Moves)
##  (f) two Magnetons share one loop; only the one holding the Move back lights up
##
## Run: godot --headless --path . --script res://scripts/dev/magneton_telegraph_selftest.gd
## Expect: MAGNETON_TELEGRAPH_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "MAGNETON_TELEGRAPH_OK"
const FAIL_MARK := "MAGNETON_TELEGRAPH_FAIL"
const AMB := &"amb.magneton_pull"
const RESIST := &"mon.ability.magneton_resist"
const ONE_MAG := ["golem", "magneton", "wizard", "golem", "wizard", "golem"]
const TWO_MAG := ["golem", "magneton", "wizard", "magneton", "wizard", "golem"]

var lib
var failed := false
var main: Node
var wv


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	wv = main.wheel_view
	_wired()
	_sounds_exist()
	await _mirroring()
	_facing_seat()
	_always_animating()
	_silence()
	await _blocked_hover()
	_not_the_blocker()
	_facing_both_blocked()
	_two_magnetons()
	_leaving_stops_sound()
	Engine.time_scale = 1.0
	if main.sfx != null and main.sfx.has_method("loop_stop_all"):
		main.sfx.loop_stop_all(0.0)
	print(FAIL_MARK if failed else OK_MARK)
	quit(1 if failed else 0)


func _check(name: String, ok: bool, why: String = "") -> void:
	if ok:
		print("  ok  ", name)
		return
	print("  FAIL %s %s" % [name, why])
	failed = true


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path).replace("\r\n", "\n")


func _seats_of(id: String) -> Array:
	var out: Array = []
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == id:
			out.append(i)
	return out


## Stage a fight, face `face`, arm Moves (as magneton_selftest does).
func _stage(monsters: Array, face_id: String, face: int = -1) -> bool:
	_unhover()
	if not lib.stage(monsters, face_id, ["shield"]):
		_check("stage", false, str(monsters))
		return false
	if face >= 0:
		main.facing_index = face
		main.wheel[face]["spin_locked"] = true
	main.in_delve = true
	main.delve_deck.clear()
	main.delve_deck.append(LIB.PLAIN_A)
	main.delve_deck.append(LIB.PLAIN_B)
	main.moves_left = 4
	main.phase = "fighting"
	main._refresh()
	main._sync_magneton_telegraph()
	return true


## Golem seat whose live neighbour in `dir` is a Magneton.
func _face_beside(dir: int) -> int:
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) != "golem":
			continue
		var nb: int = main._live_neighbor_seat(i, dir)
		if nb >= 0 and str(main.wheel[nb].get("card_id", "")) == "magneton":
			return i
	return -1


func _arrow(dir: int):
	return main.btn_move_left if dir == 1 else main.btn_move_right


func _hover(dir: int) -> void:
	_unhover()
	_arrow(dir)._on_mouse_entered_arrow()
	main._sync_magneton_telegraph()


func _unhover() -> void:
	if main == null:
		return
	for btn in [main.btn_move_left, main.btn_move_right]:
		if btn != null and btn.pointer_over():
			btn._on_mouse_exited_arrow()
	main._sync_magneton_telegraph()


## Turn the wheel so seat i's middle sits at screen angle `ang` (0 = right, PI/2 = down).
func _put_seat_at(i: int, ang: float) -> void:
	var starts: PackedFloat32Array = wv._wedge_starts(0.0)
	wv.rot = ang - (starts[i] + wv._span(i) * 0.5)


func _reduce_motion(on: bool) -> void:
	main.settings_ui.reduce_motion = on


func _tex_path(i: int) -> String:
	var t: Texture2D = wv._wheel_tex(i)
	return "" if t == null else str(t.resource_path)


func _wired() -> void:
	var src: String = _src("res://scripts/main.gd")
	var at: int = src.find("func _sync_magneton_telegraph(")
	_check("main_sync_exists", at >= 0)
	_check("main_no_dev_preload", src.find("scripts/dev/magneton") < 0)
	_check("wheel_no_dev_preload", _src("res://scripts/boss_wheel.gd").find("res://scripts/dev/") < 0)
	_check("arrow_no_dev_preload", _src("res://scripts/ui/move_arrow.gd").find("res://scripts/dev/") < 0)
	_check("wheel_signal", wv.has_signal("magnet_tug") and wv.magnet_tug.is_connected(main._on_magneton_tug))
	## The rule and the card are untouched.
	var row: Dictionary = main.monsters_by_id.get("magneton", {})
	_check("card_ability_same", str(row.get("ability", "")) == "When you Move, it must be towards me.")
	_check("card_3_3", int(main._card_base_atk("magneton")) == 3 and int(main._card_base_hp("magneton")) == 3)


func _sounds_exist() -> void:
	var sfx = main.sfx
	if sfx == null:
		_check("sfx", false, "main.sfx is null")
		return
	_check("amb_file", ResourceLoader.exists("res://assets/audio/mon_magneton_pull_loop.ogg"))
	_check("resist_file", ResourceLoader.exists("res://assets/audio/mon_magneton_resist.ogg"))
	_check("amb_cue_loaded", sfx.has_cue_streams(AMB))
	_check("resist_cue_loaded", sfx.has_cue_streams(RESIST))
	var amb: Dictionary = sfx._cues.get(String(AMB), {})
	_check("amb_bus_ambience", str(amb.get("bus", "")) == "Ambience")
	_check("amb_loops", bool(amb.get("loop", false)))
	_check("amb_ducks_on_pause", float(amb.get("pause_duck_db", 0.0)) < 0.0)
	_check("amb_audible_level", float(amb.get("db", -99.0)) >= -20.0)
	_check("resist_audible_level", float(sfx._cues.get(String(RESIST), {}).get("db", -99.0)) >= -14.0)
	## One player for the cue, however many Magnetons there are.
	_check("amb_one_player", sfx._loop_players.has(String(AMB)) and sfx._loop_players[String(AMB)] is AudioStreamPlayer)


## (a) mirrored by side, and it follows the wheel.
func _mirroring() -> void:
	if not _stage(ONE_MAG, "golem", -1):
		return
	var face: int = _face_beside(1)
	if not _stage(ONE_MAG, "golem", face):
		return
	var mag: int = _seats_of("magneton")[0]
	_check("a_active_seat_known", wv.magnet_seat_active(mag) and wv.magnet_pose(mag) == "pull")
	_put_seat_at(mag, PI)
	_check("a_left_not_flipped", wv.magnet_side(mag) == -1 and not wv.magnet_flip_h(mag))
	_put_seat_at(mag, 0.0)
	_check("a_right_flipped", wv.magnet_side(mag) == 1 and wv.magnet_flip_h(mag))
	_put_seat_at(mag, -PI * 0.5)
	_check("a_top_not_flipped", wv.magnet_side(mag) == 0 and not wv.magnet_flip_h(mag))
	_put_seat_at(mag, PI * 0.75)
	_check("a_lower_left_not_flipped", not wv.magnet_flip_h(mag))
	_put_seat_at(mag, PI * 0.25)
	_check("a_lower_right_flipped", wv.magnet_flip_h(mag))
	## A tug twists the picture, never the side he is judged to be on.
	_put_seat_at(mag, -PI * 0.5 + 0.2)
	var side_before: int = wv.magnet_side(mag)
	wv._hint_ang = -0.3
	_check("a_tug_does_not_flip", wv.magnet_side(mag) == side_before)
	wv._hint_ang = 0.0
	## Other monsters are never mirrored by this.
	var golem: int = _seats_of("golem")[0]
	_check("a_only_magneton", not wv.magnet_flip_h(golem) and wv.magnet_pose(golem) == "idle")
	## A real Move turns the wheel: his side is read from where he now sits.
	main._refresh()
	await main._shift_facing(1, true)
	for _i in 4:
		await process_frame
	main._sync_magneton_telegraph()
	_check("a_move_faced_him", main.facing_index == mag, "facing=%s mag=%s" % [main.facing_index, mag])
	_check("a_faced_not_flipped", not wv.magnet_flip_h(mag) and wv.magnet_pose(mag) == "facing")
	## Step past him: he is unfaced again, on one side, and the flip matches it.
	main.facing_index = main._live_neighbor_seat(mag, 1)
	main._refresh()
	main._sync_magneton_telegraph()
	_put_seat_at(main.facing_index, PI * 0.5)
	var x: float = wv._dir_of(mag).x
	_check("a_after_spin_matches_side", absf(x) > 0.2 and wv.magnet_flip_h(mag) == (x > 0.0), "x=%s flip=%s" % [x, wv.magnet_flip_h(mag)])


## (b) the faced seat shows the normal facing idle.
func _facing_seat() -> void:
	if not _stage(["magneton", "golem", "wizard", "golem", "wizard", "golem"], "magneton"):
		return
	var mag: int = main.facing_index
	_check("b_is_faced", str(main.wheel[mag].get("card_id", "")) == "magneton")
	_check("b_pose_facing", wv.magnet_pose(mag) == "facing")
	_check("b_not_pulling_pose", not wv.magnet_pulling(mag) and not wv.magnet_flip_h(mag))
	var face_strip: Array = main.art.monster_facing_idle("magneton")
	_check("b_facing_strip_4", face_strip.size() == 4)
	_check("b_seat_strip_is_facing", wv.magnet_seat_strip(mag) == face_strip)
	_check("b_tex_from_facing_idle", _tex_path(mag).find("magneton_facing_idle_f") >= 0, _tex_path(mag))
	_check("b_tex_not_pull", _tex_path(mag).find("wheel_pull") < 0)
	## Still pulling by ability, so the shared sound applies at the faced seat too.
	_check("b_faced_still_pulls_sound", main._magneton_amb_on and wv.magnet_seat_active(mag))


## (c) never held while active; and the art he shows unfaced.
func _always_animating() -> void:
	if not _stage(ONE_MAG, "golem", -1):
		return
	if not _stage(ONE_MAG, "golem", _face_beside(1)):
		return
	var mag: int = _seats_of("magneton")[0]
	var other: int = -1
	for i in main.wheel.size():
		if i != main.facing_index and i != mag and int(main.wheel[i].get("hp", 0)) > 0:
			other = i
			break
	wv.hover_index = -1
	_check("c_magneton_not_held", not wv._wheel_idle_held(mag))
	_check("c_other_unfaced_held", other >= 0 and wv._wheel_idle_held(other))
	wv._glow_t = 0.0
	var f0: int = wv.seat_frame_index(mag)
	var seen := {f0: true}
	for step in 8:
		wv._glow_t = 0.2 * float(step + 1)
		seen[wv.seat_frame_index(mag)] = true
	_check("c_frames_advance", seen.size() >= 3, str(seen.keys()))
	_check("c_wheel_keeps_redrawing", wv._wheel_wants_live_draw())
	_reduce_motion(true)
	_check("c_reduce_motion_holds", wv._wheel_idle_held(mag))
	_reduce_motion(false)
	## Art: Pixel's lean strip when present, else the upright wheel idle. Never a blank.
	var pull: Array = main.art.monster_wheel_pull_frames("magneton")
	_check("c_pull_strip_all_or_nothing", pull.is_empty() or pull.size() == 4)
	_check("c_pull_ready_matches", wv.magnet_pull_art_ready() == (pull.size() == 4))
	if pull.size() == 4:
		print("  note pull art present: checking magneton_wheel_pull_f0..f3")
		_check("c_tex_is_pull", _tex_path(mag).find("magneton_wheel_pull_f") >= 0, _tex_path(mag))
	else:
		print("  note pull art not in yet: checking the clean fallback to magneton_wheel_idle")
		_check("c_tex_falls_back_to_idle", _tex_path(mag).find("magneton_wheel_idle_f") >= 0, _tex_path(mag))


## (d) Silence drops every part of the telegraph for that Magneton.
func _silence() -> void:
	if not _stage(ONE_MAG, "golem", -1):
		return
	if not _stage(ONE_MAG, "golem", _face_beside(1)):
		return
	var mag: int = _seats_of("magneton")[0]
	_put_seat_at(mag, 0.0)
	var legal = _arrow(1)
	var blocked = _arrow(-1)
	_check("d_before_pose_pull", wv.magnet_pose(mag) == "pull" and wv.magnet_flip_h(mag))
	_check("d_before_legal_arrow_warbles", not legal.disabled and legal.magnet_warble_on())
	_check("d_before_blocked_arrow_grey_still", blocked.disabled and not blocked.magnet_warble_on())
	var push: PackedFloat32Array = legal.magnet_warble_offsets(28, 0.4)
	var peak := 0.0
	for v in push:
		peak = maxf(peak, absf(v))
	_check("d_before_warble_moves", peak > 0.5 and peak <= 4.0 and is_zero_approx(push[0]), "peak=%s" % peak)
	_check("d_before_sound_on", main._magneton_amb_on and main.sfx.loop_wanted(AMB))
	_reduce_motion(true)
	_check("d_reduce_motion_no_warble", not legal.magnet_warble_on())
	_reduce_motion(false)
	## Hover the blocked arrow so the tug is running when Silence lands.
	_hover(-1)
	_check("d_before_tug_on", wv.magnet_tug_dir == -1)
	main._mark_silenced(main.wheel[mag], true)
	main._refresh()
	_check("d_no_active_seat", wv.magnet_seats.is_empty() and not wv.magnet_seat_active(mag))
	_check("d_pose_upright", wv.magnet_pose(mag) == "idle" and not wv.magnet_flip_h(mag))
	_check("d_strip_is_plain_idle", wv.magnet_seat_strip(mag).is_empty())
	_check("d_tex_upright_idle", _tex_path(mag).find("magneton_wheel_idle_f") >= 0, _tex_path(mag))
	_check("d_held_like_anyone", wv._wheel_idle_held(mag))
	_check("d_warble_off", not _arrow(1).magnet_warble_on() and not _arrow(-1).magnet_warble_on())
	_check("d_arrow_flag_off", not _arrow(1).magnet_pull and not _arrow(-1).magnet_pull)
	_check("d_sound_off", not main._magneton_amb_on and not main.sfx.loop_wanted(AMB))
	_check("d_tug_off", wv.magnet_tug_dir == 0 and wv.magnet_flare_seats.is_empty())
	_unhover()
	## Wand of Nope and Kiss of Death count as Silence too (same main._is_silenced).
	if not _stage(ONE_MAG, "golem", _face_beside(1)):
		return
	mag = _seats_of("magneton")[0]
	main.wheel[mag]["kiss_lifelink"] = true
	main._sync_magneton_telegraph()
	_check("d_kiss_silences", wv.magnet_pose(mag) == "idle" and not main._magneton_amb_on)
	main.wheel[mag]["kiss_lifelink"] = false
	main._sync_magneton_telegraph()
	_check("d_back_on_when_unsilenced", wv.magnet_pose(mag) == "pull" and main._magneton_amb_on)


## (e) the rhythmic tug, the lit Magneton and the sound.
func _blocked_hover() -> void:
	if not _stage(ONE_MAG, "golem", -1):
		return
	if not _stage(ONE_MAG, "golem", _face_beside(1)):
		return
	var mag: int = _seats_of("magneton")[0]
	_check("e_right_is_magneton_blocked", main._magneton_blocks_move(-1) and not main._magneton_blocks_move(1))
	var beats0: int = wv.magnet_tug_count
	var plays0: int = main._magneton_resist_plays
	_hover(-1)
	_check("e_tug_dir", wv.magnet_tug_dir == -1 and main._magneton_tug_dir == -1)
	_check("e_flare_on_him", wv.magnet_flare_seats == [mag] and wv.magnet_flaring(mag))
	_check("e_first_beat_at_once", wv.magnet_tug_count == beats0 + 1)
	_check("e_sound_per_beat", main._magneton_resist_plays == plays0 + 1)
	_check("e_no_yellow_highlight", wv.move_hint_dir == 0)
	_check("e_tugging", wv._magnet_tugging())
	## Three and a bit beats by hand: towards the hovered side, back past rest, again.
	var hi := 0.0
	var lo := 0.0
	var crossings := 0
	var was_out := false
	var steps: int = int(ceil(wv.MAGNET_TUG_PERIOD * 3.3 / 0.02))
	for _s in steps:
		wv._magnet_tug_tick(0.02)
		var toward: float = wv._hint_ang * 1.0
		## Hovering right (dir -1): the normal hover twist would be +0.32.
		hi = maxf(hi, toward)
		lo = minf(lo, toward)
		var out_now: bool = toward > wv.MAGNET_TUG_ANG * 0.6
		if out_now and not was_out:
			crossings += 1
		was_out = out_now
	_check("e_twists_toward_hover", hi > wv.MAGNET_TUG_ANG * 0.9 and hi < 0.32, "hi=%s" % hi)
	_check("e_slingshots_past_rest", lo < -0.01, "lo=%s" % lo)
	_check("e_repeats_rhythmically", crossings >= 3 and wv.magnet_tug_count >= beats0 + 4, "crossings=%s beats=%s" % [crossings, wv.magnet_tug_count - beats0])
	_check("e_sound_every_beat", main._magneton_resist_plays - plays0 == wv.magnet_tug_count - beats0)
	## The real frame loop drives it too.
	var beats1: int = wv.magnet_tug_count
	for _f in 4000:
		await process_frame
		if wv.magnet_tug_count > beats1:
			break
	_check("e_runs_in_real_frames", wv.magnet_tug_count > beats1, "beats=%s" % (wv.magnet_tug_count - beats1))
	_check("e_still_no_highlight", wv.move_hint_dir == 0)
	## Reduce Motion: beat and light stay, the wheel does not twist.
	_reduce_motion(true)
	wv._hint_ang = 0.0
	var rm_peak := 0.0
	var rm_beats: int = wv.magnet_tug_count
	for _s2 in 60:
		wv._magnet_tug_tick(0.02)
		rm_peak = maxf(rm_peak, absf(wv._hint_ang))
	_check("e_reduce_motion_no_twist", rm_peak < 0.001 and wv.magnet_tug_count > rm_beats and wv.magnet_flaring(mag))
	_reduce_motion(false)
	## Pointer leaves: everything stops and the wheel comes back to rest.
	wv._magnet_tug_tick(0.3)
	_unhover()
	var beats2: int = wv.magnet_tug_count
	_check("e_leave_stops", wv.magnet_tug_dir == 0 and wv.magnet_flare_seats.is_empty() and not wv._magnet_tugging())
	for _f2 in 4000:
		await process_frame
		if absf(wv._hint_ang) < 0.002:
			break
	_check("e_wheel_restored", absf(wv._hint_ang) < 0.002, "hint=%s" % wv._hint_ang)
	_check("e_no_beats_after_leave", wv.magnet_tug_count == beats2)
	## A Move or Spin starting ends it even with the pointer still there.
	_hover(-1)
	_check("e_on_again", wv.magnet_tug_dir == -1)
	main._move_busy = true
	main._sync_magneton_telegraph()
	_check("e_move_begins_stops", wv.magnet_tug_dir == 0)
	main._move_busy = false
	main._sync_magneton_telegraph()
	wv.spinning = true
	_check("e_spin_pauses_twist", not wv._magnet_tugging())
	wv.spinning = false
	## Defeated while hovered.
	main.wheel[mag]["hp"] = 0
	main.wheel[mag]["hp_locked"] = true
	main._sync_magneton_telegraph()
	_check("e_defeat_stops", wv.magnet_tug_dir == 0 and not main._magneton_amb_on)
	_unhover()
	## Curve shape, on its own.
	_check("e_curve_rest_at_start", is_zero_approx(wv.magnet_tug_curve(0.0)))
	_check("e_curve_peak_before_snap", wv.magnet_tug_curve(wv.MAGNET_TUG_STRAIN - 0.01) > 0.9)
	_check("e_curve_snaps_back", wv.magnet_tug_curve(wv.MAGNET_TUG_STRAIN + 0.13) < 0.0)
	_check("e_curve_rests", is_zero_approx(wv.magnet_tug_curve(0.95)))


## (e) only when Magneton is the blocker.
func _not_the_blocker() -> void:
	if not _stage(ONE_MAG, "golem", -1):
		return
	if not _stage(ONE_MAG, "golem", _face_beside(1)):
		return
	var beats0: int = wv.magnet_tug_count
	var plays0: int = main._magneton_resist_plays
	## The legal arrow: no tug.
	_hover(1)
	_check("n_legal_arrow_no_tug", wv.magnet_tug_dir == 0 and wv.magnet_flare_seats.is_empty())
	## Out of Moves: the arrow is grey, but not because of him.
	main.moves_left = 0
	main._refresh()
	_hover(-1)
	_check("n_out_of_moves_grey", _arrow(-1).disabled and not main._magneton_blocks_move(-1))
	_check("n_out_of_moves_no_tug", wv.magnet_tug_dir == 0 and wv.magnet_flare_seats.is_empty())
	_check("n_ambient_still_on", main._magneton_amb_on)
	main.moves_left = 4
	## Outside the Move window (not fighting yet).
	main.phase = "ready"
	main._sync_magneton_telegraph()
	_check("n_outside_window_no_tug", wv.magnet_tug_dir == 0)
	main.phase = "fighting"
	## Over-10 toss open.
	main.pending_feed = {"kind": "forced_gain"}
	main._sync_magneton_telegraph()
	_check("n_toss_open_no_tug", wv.magnet_tug_dir == 0)
	main.pending_feed = {}
	main._sync_magneton_telegraph()
	_check("n_blocked_again_tugs", wv.magnet_tug_dir == -1)
	_unhover()
	## No Magneton at all: a grey arrow does nothing.
	if not _stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem"):
		return
	main.moves_left = 0
	main._refresh()
	var b1: int = wv.magnet_tug_count
	_hover(-1)
	_check("n_no_magneton_no_tug", wv.magnet_tug_dir == 0 and wv.magnet_tug_count == b1)
	_check("n_no_magneton_no_sound", not main._magneton_amb_on and not _arrow(1).magnet_pull)
	_unhover()
	_check("n_counts_only_from_real_blocks", wv.magnet_tug_count - beats0 == main._magneton_resist_plays - plays0)


## (e) at the faced seat both arrows are his.
func _facing_both_blocked() -> void:
	if not _stage(["magneton", "golem", "wizard", "golem", "wizard", "golem"], "magneton"):
		return
	var mag: int = main.facing_index
	_check("fb_both_blocked", main._magneton_blocks_move(1) and main._magneton_blocks_move(-1))
	_hover(1)
	_check("fb_left_tugs", wv.magnet_tug_dir == 1 and wv.magnet_flare_seats == [mag])
	wv._magnet_tug_tick(wv.MAGNET_TUG_PERIOD * wv.MAGNET_TUG_STRAIN * 0.9)
	_check("fb_left_twists_left", wv._hint_ang < -0.05, "hint=%s" % wv._hint_ang)
	_hover(-1)
	_check("fb_right_tugs", wv.magnet_tug_dir == -1 and wv.magnet_flare_seats == [mag])
	wv._magnet_tug_tick(wv.MAGNET_TUG_PERIOD * wv.MAGNET_TUG_STRAIN * 0.9)
	_check("fb_right_twists_right", wv._hint_ang > 0.05, "hint=%s" % wv._hint_ang)
	_check("fb_faced_keeps_facing_idle", wv.magnet_pose(mag) == "facing")
	_unhover()


## (f) two Magnetons: one loop, and only the one holding the Move back lights up.
func _two_magnetons() -> void:
	if not _stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem"):
		return
	_check("f_start_silent", not main._magneton_amb_on)
	var starts0: int = main._magneton_amb_starts
	if not _stage(TWO_MAG, "golem", -1):
		return
	var face: int = -1
	for i in main.wheel.size():
		var a: int = main._live_neighbor_seat(i, 1)
		var b: int = main._live_neighbor_seat(i, -1)
		if a >= 0 and b >= 0 and a != b and str(main.wheel[a].get("card_id", "")) == "magneton" and str(main.wheel[b].get("card_id", "")) == "magneton":
			face = i
			break
	_check("f_face_between", face >= 0)
	if face < 0 or not _stage(TWO_MAG, "golem", face):
		return
	var left: int = main._live_neighbor_seat(face, 1)
	var right: int = main._live_neighbor_seat(face, -1)
	_check("f_two_active", wv.magnet_seats.size() == 2 and wv.magnet_seat_active(left) and wv.magnet_seat_active(right))
	_check("f_one_loop_start", main._magneton_amb_starts == starts0 + 1 and main._magneton_amb_on, "starts=%s" % (main._magneton_amb_starts - starts0))
	_check("f_one_loop_player", main.sfx.loop_wanted(AMB) and main.sfx._loop_players[String(AMB)] is AudioStreamPlayer)
	for _n in 5:
		main._refresh()
		main._sync_magneton_telegraph()
	_check("f_no_restart_on_refresh", main._magneton_amb_starts == starts0 + 1)
	## Each one opposes only the Move away from him.
	_check("f_left_move_opposed_by_right_only", main._magneton_opposing_seats(1) == [right], str(main._magneton_opposing_seats(1)))
	_check("f_right_move_opposed_by_left_only", main._magneton_opposing_seats(-1) == [left], str(main._magneton_opposing_seats(-1)))
	## With one on each side both Moves are legal, so nothing tugs.
	_hover(1)
	_check("f_both_legal_no_tug", wv.magnet_tug_dir == 0 and wv.magnet_flare_seats.is_empty())
	_unhover()
	## Silence the left one: the other keeps the loop going, with no second start.
	main._mark_silenced(main.wheel[left], true)
	main._refresh()
	_check("f_other_keeps_loop", main._magneton_amb_on and main._magneton_amb_starts == starts0 + 1 and wv.magnet_seats == [right])
	_check("f_silenced_one_upright", wv.magnet_pose(left) == "idle" and wv.magnet_pose(right) == "pull")
	_check("f_arrows_still_warble", _arrow(-1).magnet_warble_on())
	## Now the left Move is blocked by the right Magneton alone: only he lights up.
	_hover(1)
	_check("f_only_opposing_flares", wv.magnet_tug_dir == 1 and wv.magnet_flare_seats == [right], str(wv.magnet_flare_seats))
	_check("f_silenced_one_dark", not wv.magnet_flaring(left) and wv.magnet_flaring(right))
	_unhover()
	main._mark_silenced(main.wheel[right], true)
	main._refresh()
	_check("f_both_silenced_off", not main._magneton_amb_on and not main.sfx.loop_wanted(AMB) and wv.magnet_seats.is_empty())


## Leaving the dungeon stops the sound even though the wheel data is still there.
func _leaving_stops_sound() -> void:
	if not _stage(ONE_MAG, "golem", -1):
		return
	_check("l_on_in_dungeon", main._magneton_amb_on)
	var was: String = main.phase
	main.phase = "title"
	main._sync_magneton_telegraph()
	_check("l_title_off", not main._magneton_amb_on and not main.sfx.loop_wanted(AMB) and wv.magnet_seats.is_empty())
	_check("l_title_arrows_still", not _arrow(1).magnet_pull)
	main.phase = "rest"
	main._sync_magneton_telegraph()
	_check("l_rest_room_off", not main._magneton_amb_on)
	main.phase = was
	main._sync_magneton_telegraph()
	_check("l_back_on", main._magneton_amb_on)
	if main.home_cabin != null:
		main.home_cabin.visible = true
		main._sync_magneton_telegraph()
		_check("l_cabin_off", not main._magneton_amb_on)
		main.home_cabin.visible = false
		main._sync_magneton_telegraph()
