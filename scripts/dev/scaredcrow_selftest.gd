extends SceneTree
## Scaredcrow — Use → slash + Flee + sticky +2; stack; Boomerang arm; lethal/Silence/Spin gates; one Spin with Hammock.
## Run: godot --headless --path . --script res://scripts/dev/scaredcrow_selftest.gd
## Source + catalog contracts (no main.tscn boot). Mirrors tip smoke style of ballchain_flee_spin_draw_selftest.

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _catalog_contracts() or failed
	failed = _source_contracts() or failed
	if failed:
		push_error("SCAREDCROW_SELFTEST_FAIL")
		print("SCAREDCROW_SELFTEST_FAIL")
		quit(1)
	else:
		print("SCAREDCROW_SELFTEST_OK")
		quit(0)


func _catalog_contracts() -> bool:
	var failed := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "scaredcrow":
			row = m
			break
	failed = _check(failed, "catalog_row", not row.is_empty()) or failed
	failed = _check(failed, "catalog_name", str(row.get("name", "")) == "Scaredcrow") or failed
	failed = _check(failed, "catalog_call", str(row.get("call_name", "")) == "Flee The Coop") or failed
	failed = _check(
		failed,
		"catalog_ability",
		str(row.get("ability", "")) == "After you Use an Item while facing me, I Flee and gain +2 Attack."
	) or failed
	failed = _check(
		failed,
		"catalog_explainer",
		str(row.get("explainer", "")).find("Flees") >= 0 and str(row.get("explainer", "")).find("+2") >= 0
	) or failed
	failed = _check(
		failed,
		"catalog_reminder",
		str(row.get("reminder", "")) == "Use an Item: I Flee, +2 Attack."
	) or failed
	failed = _check(failed, "catalog_hp", int(row.get("hp_base", 0)) == 7) or failed
	failed = _check(failed, "catalog_atk", int(row.get("atk_base", 0)) == 4) or failed
	failed = _check(failed, "catalog_tier", int(row.get("tier", 0)) == 2) or failed
	failed = _check(failed, "catalog_pool", int(row.get("pool", 0)) == 3) or failed
	failed = _check(failed, "catalog_live", str(row.get("status", "")) == "live") or failed
	failed = _check(failed, "catalog_ability_has_Flee", str(row.get("ability", "")).find("Flee") >= 0) or failed
	failed = _check(failed, "catalog_no_ATK_word", str(row.get("ability", "")).find("ATK") < 0) or failed
	var run: Dictionary = _load_json("res://data/runtime.json")
	var mons: Array = run.get("monsters", [])
	failed = _check(failed, "runtime_live", mons.has("scaredcrow")) or failed
	return failed


func _source_contracts() -> bool:
	var failed := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(
		failed,
		"monster_special",
		src.find('"scaredcrow": {"id": "flee_the_coop"}') >= 0
	) or failed
	failed = _check(failed, "sticky_bonus_key", src.find('scaredcrow_bonus') >= 0) or failed
	failed = _check(
		failed,
		"sticky_folded",
		src.find("scaredcrow_bonus") >= 0 and src.find("func _sticky_atk_bonus") >= 0
		and _sticky_includes_scaredcrow(src)
	) or failed
	failed = _check(failed, "after_use_fn", src.find("func _scaredcrow_after_use") >= 0) or failed
	failed = _check(
		failed,
		"commit_calls_scaredcrow",
		src.find("await _amalgam_after_use()") >= 0
		and src.find("await _scaredcrow_after_use()") > src.find("await _amalgam_after_use()")
	) or failed
	failed = _check(
		failed,
		"announce_slice_in_scaredcrow",
		_fn_contains(src, "func _scaredcrow_after_use", "await _announce_slice(")
	) or failed
	failed = _check(
		failed,
		"pending_flee_flag",
		src.find("_pending_scaredcrow_flee") >= 0
		and _fn_contains(src, "func _scaredcrow_after_use", "_pending_scaredcrow_flee = true")
	) or failed
	failed = _check(
		failed,
		"one_spin_gate",
		src.find("var flee_due: bool = _pending_item_flee or _pending_scaredcrow_flee") >= 0
		and src.find("await _flee_spin()") >= 0
	) or failed
	failed = _check(
		failed,
		"silence_and_hp_gates",
		_fn_contains(src, "func _scaredcrow_after_use", "_is_silenced(s)")
		and _fn_contains(src, "func _scaredcrow_after_use", 'int(s.get("hp", 0)) <= 0')
	) or failed
	failed = _check(
		failed,
		"hammock_defers_flee",
		_apply_hammock_sets_pending(src)
	) or failed
	failed = _check(
		failed,
		"hammock_immediate_without_scaredcrow",
		_hammock_immediate_without_scaredcrow(src)
	) or failed
	failed = _check(
		failed,
		"boomerang_flee_path",
		src.find("var flee_pending: bool = _pending_item_flee or _pending_scaredcrow_flee") >= 0
	) or failed
	failed = _check(
		failed,
		"undo_snap_pending",
		src.find('"pending_scaredcrow_flee": _pending_scaredcrow_flee') >= 0
		or src.find("pending_scaredcrow_flee") >= 0
	) or failed
	failed = _check(
		failed,
		"undo_wall_in_flee_spin",
		_fn_contains(src, "func _flee_spin", "_undo_wall()")
	) or failed
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	failed = _check(
		failed,
		"monster_png",
		art.find('"scaredcrow": "res://assets/dungeon/extra/scaredcrow.png"') >= 0
	) or failed
	failed = _check(
		failed,
		"monster_png_exists",
		FileAccess.file_exists("res://assets/dungeon/extra/scaredcrow.png")
	) or failed
	failed = _check(
		failed,
		"facing_idle_f0",
		FileAccess.file_exists("res://assets/dungeon/anim/facing/scaredcrow_facing_idle_f0.png")
	) or failed
	failed = _check(
		failed,
		"slash_f0",
		FileAccess.file_exists("res://assets/dungeon/anim/slash/scaredcrow_slash_f0.png")
	) or failed
	failed = _check(
		failed,
		"flee_fx_f0",
		FileAccess.file_exists("res://assets/dungeon/fx/monsters/scaredcrow/scaredcrow_flee_f0.png")
	) or failed
	failed = _check(
		failed,
		"fx_dir_wired",
		art.find('"res://assets/dungeon/fx/monsters/scaredcrow"') >= 0
	) or failed
	failed = _check(
		failed,
		"flee_fx_player",
		src.find("func _play_scaredcrow_flee_fx") >= 0
		and src.find('fx_frames("scaredcrow_flee")') >= 0
	) or failed
	var sfx: Dictionary = _load_json("res://data/sfx-map.json")
	var look: Dictionary = sfx.get("lookup", {}).get("card_id", {})
	failed = _check(failed, "sfx_card_id", look.has("scaredcrow")) or failed
	failed = _check(failed, "sfx_cue", sfx.get("cues", {}).has("mon.ability.scaredcrow")) or failed
	failed = _check(
		failed,
		"sfx_rustle_cue",
		sfx.get("cues", {}).has("mon.ability.scaredcrow_rustle")
	) or failed
	failed = _check(
		failed,
		"sfx_caw_ogg",
		FileAccess.file_exists("res://assets/audio/mon_ability_scaredcrow.ogg")
	) or failed
	failed = _check(
		failed,
		"sfx_rustle_ogg",
		FileAccess.file_exists("res://assets/audio/mon_ability_scaredcrow_rustle.ogg")
	) or failed
	return failed


func _sticky_includes_scaredcrow(src: String) -> bool:
	var i: int = src.find("func _sticky_atk_bonus")
	if i < 0:
		return false
	var j: int = src.find("\nfunc ", i + 1)
	var block: String = src.substr(i, j - i if j > i else 400)
	return block.find("scaredcrow_bonus") >= 0


func _fn_contains(src: String, sig: String, needle: String) -> bool:
	var i: int = src.find(sig)
	if i < 0:
		return false
	var j: int = src.find("\nfunc ", i + 1)
	var block: String = src.substr(i, j - i if j > i else 2000)
	return block.find(needle) >= 0


func _apply_hammock_sets_pending(src: String) -> bool:
	## Facing live Scaredcrow: Hammock defers Flee so Scaredcrow shares one Spin.
	var i: int = src.find('"heal_then_flee":')
	if i < 0:
		return false
	var j: int = src.find('"flee_then_blk":', i)
	var block: String = src.substr(i, j - i if j > i else 1600)
	return (
		block.find("_pending_item_flee = true") >= 0
		and block.find('"scaredcrow"') >= 0
		and block.find("hammock_face_sc") >= 0
	)


func _hammock_immediate_without_scaredcrow(src: String) -> bool:
	## No Scaredcrow: Hammock still calls await _flee_spin() in its own case (no visible change).
	var i: int = src.find('"heal_then_flee":')
	if i < 0:
		return false
	var j: int = src.find('"flee_then_blk":', i)
	var block: String = src.substr(i, j - i if j > i else 1600)
	return (
		block.find("await _flee_spin()") >= 0
		and block.find("if hammock_face_sc:") >= 0
		and block.find("else:") >= 0
	)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("ok ", name)
		return failed
	push_error("FAIL %s" % name)
	print("FAIL ", name)
	return true


func _load_json(path: String) -> Dictionary:
	var raw := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(raw)
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}
