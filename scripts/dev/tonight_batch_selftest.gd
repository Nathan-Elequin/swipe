extends SceneTree
## Tonight-batch Phase 2 — headless source locks for the 10-card production polish.
## Catches Boomerang hover / Thrown retention, Echo last-discarded face, Padlock
## Victory Flask defeat bump, Speed Demon Enter+Spin announce, Waste/Hammock/
## Chain/Shadow/B.R.I.C.K. wiring without booting gameplay.
## Run: godot --headless --path . --script res://scripts/dev/tonight_batch_selftest.gd

const OK_MARK := "TONIGHT_BATCH_OK"
const FAIL_MARK := "TONIGHT_BATCH_FAIL"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var wheel_src := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	var deck_src := FileAccess.get_file_as_string("res://scripts/dungeon_deck.gd")
	failed = _check(failed, "main loads", main_src != "") or failed
	failed = _check(failed, "boss_wheel loads", wheel_src != "") or failed
	failed = _check(failed, "dungeon_deck loads", deck_src != "") or failed

	## --- Speed Demon: Spin slash + Moves pulse; Enter Moves wipe removed ---
	failed = _check(
		failed,
		"speed_demon enter wipe removed",
		main_src.find("func _maybe_speed_demon_enter") < 0
		and main_src.find("await _maybe_speed_demon_enter") < 0
	) or failed
	failed = _check(
		failed,
		"speed_demon spin helper",
		main_src.find("func _speed_demon_on_spin") >= 0
	) or failed
	failed = _check(
		failed,
		"moves pulse helper",
		main_src.find("func _pulse_moves_ui") >= 0
	) or failed
	failed = _check(
		failed,
		"wheel punch_moves",
		wheel_src.find("func punch_moves") >= 0
	) or failed
	failed = _check(
		failed,
		"nitrous droplet helper",
		main_src.find("func _nitrous_drop_appear") >= 0
	) or failed
	var spin_i: int = main_src.find("func _speed_demon_on_spin")
	if spin_i >= 0:
		var spin_fn: String = main_src.substr(spin_i, 2800)
		failed = _check(
			failed,
			"spin announces slice",
			spin_fn.find("await _announce_slice") >= 0
		) or failed
		failed = _check(
			failed,
			"spin grants moves via crab rays/pop",
			spin_fn.find("await _crab_move_rays") >= 0 and spin_fn.find("await _crab_pop_move_count") >= 0
		) or failed
		failed = _check(
			failed,
			"spin poison step when moves > 0",
			spin_fn.find("_gain_player_poison") >= 0
			and spin_fn.find("_add_monster_poison") >= 0
			and spin_fn.find("await _radiate_causal") >= 0
		) or failed
		failed = _check(
			failed,
			"spin does not wipe moves_left to 0",
			spin_fn.find("moves_left = 0") < 0
		) or failed
		failed = _check(
			failed,
			"spin appears nitrous droplet after +2",
			spin_fn.find("await _nitrous_drop_appear") >= 0
		) or failed

	## --- B.R.I.C.K.: slash on block + reopen beat ---
	failed = _check(
		failed,
		"brick block announce",
		main_src.find("func _brick_block_announce") >= 0
	) or failed
	var brick_open_i: int = main_src.find("func _brick_open_until_full")
	failed = _check(failed, "brick open helper", brick_open_i >= 0) or failed
	if brick_open_i >= 0:
		var brick_fn: String = main_src.substr(brick_open_i, 700)
		failed = _check(
			failed,
			"brick reopen plays open/bong",
			brick_fn.find('sfx.play("open"') >= 0 and brick_fn.find('sfx.play("bong"') >= 0
		) or failed
		failed = _check(
			failed,
			"brick reopen punches hub",
			brick_fn.find("punch_hub") >= 0
		) or failed

	## --- Shadow Puppet: Attack change FX queue ---
	failed = _check(
		failed,
		"shadow fx queue",
		main_src.find("func _queue_shadow_puppet_fx") >= 0
	) or failed
	failed = _check(
		failed,
		"shadow fx drain",
		main_src.find("func _drain_shadow_puppet_fx") >= 0
	) or failed
	var drain_i: int = main_src.find("func _drain_shadow_puppet_fx")
	if drain_i >= 0:
		var drain_fn: String = main_src.substr(drain_i, 800)
		failed = _check(
			failed,
			"shadow punches atk pip",
			drain_fn.find("punch_atk") >= 0
		) or failed
		failed = _check(
			failed,
			"shadow announces slice",
			drain_fn.find("await _announce_slice") >= 0
		) or failed
	failed = _check(
		failed,
		"shadow fx on across uid not atk delta",
		main_src.find("shadow_src_uid") >= 0 and main_src.find("prev_uid != new_uid") >= 0
	) or failed

	## --- Padlock: telegraph + Victory Flask / mobs_defeated ---
	failed = _check(
		failed,
		"deck set_padlock_telegraph",
		deck_src.find("func set_padlock_telegraph") >= 0
	) or failed
	failed = _check(
		failed,
		"padlock uses telegraph",
		main_src.find("set_padlock_telegraph(true)") >= 0
	) or failed
	failed = _check(
		failed,
		"padlock defeat rewards",
		main_src.find("func _padlock_defeat_rewards") >= 0
	) or failed
	failed = _check(
		failed,
		"victory flask face pulse",
		main_src.find("func _pulse_victory_flask_faces") >= 0
	) or failed
	var pad_i: int = main_src.find("func _use_padlock")
	if pad_i >= 0:
		var pad_fn: String = main_src.substr(pad_i, 1400)
		failed = _check(
			failed,
			"padlock bumps mobs_defeated",
			pad_fn.find("mobs_defeated += 1") >= 0
		) or failed
		failed = _check(
			failed,
			"padlock pulses victory flask",
			pad_fn.find("_pulse_victory_flask_faces") >= 0
		) or failed
		failed = _check(
			failed,
			"padlock awaits defeat rewards",
			pad_fn.find("await _padlock_defeat_rewards") >= 0
		) or failed

	## --- Boomerang: hover no facing damage; Thrown retention ---
	failed = _check(
		failed,
		"boomerang kind excluded from facing-kill preview",
		main_src.find('kind == "atk_move" or kind == "atk_next_spin_keep"') >= 0
	) or failed
	var boom_prev_i: int = main_src.find('"atk_next_spin_keep":')
	## Prefer the preview match arm (after _preview_from_item).
	var preview_i: int = main_src.find("func _preview_from_item")
	failed = _check(failed, "preview_from_item exists", preview_i >= 0) or failed
	if preview_i >= 0:
		## Full preview match is long — take until the next top-level func.
		var preview_end: int = main_src.find("\nfunc ", preview_i + 1)
		if preview_end < 0:
			preview_end = preview_i + 16000
		var preview_fn: String = main_src.substr(preview_i, preview_end - preview_i)
		var boom_arm_i: int = preview_fn.find('"atk_next_spin_keep":')
		failed = _check(failed, "preview has boomerang arm", boom_arm_i >= 0) or failed
		if boom_arm_i >= 0:
			var boom_arm: String = preview_fn.substr(boom_arm_i, 550)
			failed = _check(
				failed,
				"boomerang preview never sets hp ghost",
				boom_arm.find("erase(\"hp\")") >= 0 or boom_arm.find('["hp"]') < 0
			) or failed
			failed = _check(
				failed,
				"boomerang who only when thrown",
				boom_arm.find('bool(it.get("thrown", false))') >= 0
			) or failed
			failed = _check(
				failed,
				"unused boomerang does not mark who via can_use",
				boom_arm.find("can_use") < 0
			) or failed
	## Thrown must NOT clear at spin start (before sandbag / boomerang step).
	var last_item_atk_i: int = main_src.find("last_item_atk = 0")
	failed = _check(failed, "spin clears last_item_atk", last_item_atk_i >= 0) or failed
	if last_item_atk_i >= 0:
		var spin_chunk: String = main_src.substr(last_item_atk_i, 700)
		failed = _check(
			failed,
			"spin start does not release boomerang",
			spin_chunk.find("_release_boomerang_throws") < 0
		) or failed
	failed = _check(
		failed,
		"boomerang stamps thrown_spin_gen",
		main_src.find('it["thrown_spin_gen"] = _spin_gen') >= 0
		or main_src.find("it[\"thrown_spin_gen\"] = _spin_gen") >= 0
	) or failed
	failed = _check(
		failed,
		"boomerang apply after sandbag",
		main_src.find("await _sandbag_after_spin()") >= 0
		and main_src.find("await _apply_boomerang_on_spin()")
		> main_src.find("await _sandbag_after_spin()")
	) or failed
	failed = _check(
		failed,
		"release on player down",
		main_src.find("func _player_down") >= 0
	) or failed
	var down_i: int = main_src.find("func _player_down")
	if down_i >= 0:
		var down_fn: String = main_src.substr(down_i, 500)
		failed = _check(
			failed,
			"player_down releases thrown",
			down_fn.find("_release_boomerang_throws") >= 0
		) or failed
	var clear_i: int = main_src.find("func _enter_dungeon_clear")
	if clear_i >= 0:
		var clear_fn: String = main_src.substr(clear_i, 800)
		failed = _check(
			failed,
			"dungeon clear releases thrown",
			clear_fn.find("_release_boomerang_throws") >= 0
		) or failed
	failed = _check(
		failed,
		"boomerang throw fx",
		main_src.find("func _play_boomerang_throw_fx") >= 0
	) or failed
	failed = _check(
		failed,
		"boomerang return fx",
		main_src.find("func _play_boomerang_return_fx") >= 0
	) or failed
	failed = _check(
		failed,
		"boomerang keep pop",
		main_src.find("func _boomerang_keep_pop") >= 0
	) or failed
	var throw_i: int = main_src.find("func _play_boomerang_throw_fx")
	if throw_i >= 0:
		var throw_fn: String = main_src.substr(throw_i, 500)
		failed = _check(
			failed,
			"throw plays item.use.boomerang",
			throw_fn.find('&"item.use.boomerang"') >= 0
			or throw_fn.find('"item.use.boomerang"') >= 0
		) or failed

	## --- Echo Bell: last Discarded, not last used ---
	var echo_i: int = main_src.find("func _echo_face")
	failed = _check(failed, "echo_face exists", echo_i >= 0) or failed
	if echo_i >= 0:
		var echo_fn: String = main_src.substr(echo_i, 700)
		failed = _check(
			failed,
			"echo prefers last_discarded_item",
			echo_fn.find("last_discarded_item") >= 0
		) or failed
		## last_item_copy may remain as legacy fallback only after discarded check.
		var disc_i: int = echo_fn.find("last_discarded_item")
		var copy_i: int = echo_fn.find("last_item_copy")
		failed = _check(
			failed,
			"echo discarded before last_item_copy fallback",
			disc_i >= 0 and (copy_i < 0 or disc_i < copy_i)
		) or failed
	failed = _check(
		failed,
		"echo fly-in helper",
		main_src.find("func _echo_copy_fly_in") >= 0
	) or failed
	failed = _check(
		failed,
		"echo can_use reads last_discarded",
		main_src.find("fighting and not last_discarded_item.is_empty()") >= 0
	) or failed
	var rows_i: int = main_src.find("func _face_rows")
	if rows_i >= 0:
		var rows_fn: String = main_src.substr(rows_i, 900)
		failed = _check(
			failed,
			"echo hotbar does not paint copied effect glyphs",
			rows_fn.find("return _face_rows(copied") < 0
		) or failed

	## --- Hammock: heal ghost + heal-at-cap beat ---
	failed = _check(
		failed,
		"heal_then_flee kind",
		main_src.find('"heal_then_flee"') >= 0
	) or failed
	var heal_i: int = main_src.find("func _present_player_heal")
	if heal_i >= 0:
		var heal_fn: String = main_src.substr(heal_i, 900)
		failed = _check(
			failed,
			"heal at cap still plays beat",
			heal_fn.find("at_cap") >= 0 and heal_fn.find("_play_heal_sparkle") >= 0
		) or failed
	failed = _check(
		failed,
		"heal_then_flee in ghost preview group",
		main_src.find('"heal_then_flee":') >= 0
		or main_src.find("heal_then_flee") >= 0
	) or failed

	## --- Wastebasket: hover mark + sequential discard ---
	failed = _check(
		failed,
		"waste hover mark targets",
		main_src.find("func _waste_hover_mark_targets") >= 0
	) or failed
	var finish_i: int = main_src.find("func _finish_waste")
	failed = _check(failed, "finish_waste exists", finish_i >= 0) or failed
	if finish_i >= 0:
		var finish_fn: String = main_src.substr(finish_i, 1400)
		failed = _check(
			failed,
			"waste sequential discard loop",
			finish_fn.find("for uid_v in picks") >= 0
			and finish_fn.find("await _discard_from_hand") >= 0
			and finish_fn.find("await _gain_blk") >= 0
		) or failed
		failed = _check(
			failed,
			"waste plays item.use.wastebasket per card",
			finish_fn.find('&"item.use.wastebasket"') >= 0
			or finish_fn.find('"item.use.wastebasket"') >= 0
		) or failed

	## --- Chain Keep grow pop ---
	failed = _check(
		failed,
		"chain keep grow pop",
		main_src.find("func _chain_keep_grow_pop") >= 0
	) or failed
	failed = _check(
		failed,
		"chain calls grow pop",
		main_src.find("await _chain_keep_grow_pop") >= 0
	) or failed

	## --- Recycler: countdown → arm → return → self-discard ---
	var recycle_i: int = main_src.find("func _recycle_after_gone")
	failed = _check(failed, "recycle_after_gone exists", recycle_i >= 0) or failed
	if recycle_i >= 0:
		var recycle_fn: String = main_src.substr(recycle_i, 2800)
		failed = _check(
			failed,
			"recycler tick before arm",
			recycle_fn.find("play_recycle_tick") >= 0
			or recycle_fn.find("ui.slider_tick") >= 0
		) or failed
		failed = _check(
			failed,
			"recycler return pulse before self-discard",
			recycle_fn.find("play_recycle_return") >= 0
			or recycle_fn.find("returned_uids") >= 0
		) or failed

	## Player-facing banned words must not appear in new helper comments as UI.
	## (Source comments are fine; ensure no Tier/ATK labels were added to PLAYER_COPY paths.)
	failed = _check(
		failed,
		"no Tier in new padlock telegraph API",
		deck_src.find("Tier") < 0 or deck_src.find("peek_tier") >= 0
	) or failed

	if failed:
		print(FAIL_MARK)
		print("tonight_batch_selftest: FAIL")
		quit(1)
		return
	print(OK_MARK)
	print("tonight_batch_selftest: OK")
	quit(0)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return failed
	print("  FAIL ", name)
	return true
