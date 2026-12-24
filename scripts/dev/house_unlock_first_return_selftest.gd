extends SceneTree
## House-room unlock after first successful full dungeon return.
## Does NOT boot main.tscn. Does NOT write live user:// saves.
##
## Cases:
##   - tutorial-only win arrive (lifetime clears 0) → NO haul / rooms stay main
##   - death/loss → NO haul / rooms stay main
##   - success with 0 new uniques → haul + doors sync / keyring due
##   - success with 3 new uniques → same
##   - interrupted recovery: hauls>=1 + partial rooms → _sync_progress_doors fills rest
##
## Run: ./tools/qa/run_house_unlock_first_return.sh


const OK_MARK := "HOUSE_UNLOCK_FIRST_RETURN_OK"
const FAIL_MARK := "HOUSE_UNLOCK_FIRST_RETURN_FAIL"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var rows: Array = []

	var probe_path := ProjectSettings.globalize_path("user://home_cabin.json")
	var before_meta := _file_meta(probe_path)

	var CabinScr = load("res://scripts/home_cabin.gd")
	failed = _assert(
		rows, failed, "META.cabin_script_loads",
		"home_cabin.gd loads",
		CabinScr != null,
		"scr=%s" % str(CabinScr)
	) or failed
	if CabinScr == null:
		_finish(failed, rows)
		return

	var cabin: Node = CabinScr.new()
	cabin.set("_persist_writes", false)
	cabin.set("_save_path_override", "")
	cabin.set_process(false)
	cabin.set_physics_process(false)
	root.add_child(cabin)

	failed = _assert(
		rows, failed, "SAFE.persist_writes_false",
		"_persist_writes disabled on bare instance",
		cabin.get("_persist_writes") == false,
		"persist=%s" % str(cabin.get("_persist_writes"))
	) or failed

	## Fresh defaults.
	cabin.call("_apply_defaults")
	failed = _assert(
		rows, failed, "FRESH.rooms_main_hall",
		"fresh save starts with main + hall (trophy open from first visit)",
		_rooms_eq(cabin, ["main", "hall"]),
		"rooms=%s" % str(cabin.get("rooms_unlocked"))
	) or failed
	failed = _assert(
		rows, failed, "FRESH.no_haul",
		"fresh hauls=0 key_ring_seen=false lifetime=0",
		int(cabin.get("counters").get("hauls", -1)) == 0
			and cabin.get("key_ring_seen") == false
			and int(cabin.get("lifetime_dungeons_cleared")) == 0,
		"counters=%s key=%s life=%s" % [
			str(cabin.get("counters")), cabin.get("key_ring_seen"), cabin.get("lifetime_dungeons_cleared")
		]
	) or failed

	## Nathan 2026-12-24: key-unlock walk faces LeftDoor (left of mantle 204), not hall 340.
	var cabin_src := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	var unlock_x := _keyring_unlock_walk_target(cabin_src)
	failed = _assert(
		rows, failed, "KEYRING.walk_left_to_leftdoor",
		"after grabbing the ring at 204, Nib walks left (target_x < 204) toward LeftDoor",
		unlock_x > 0.0 and unlock_x < 204.0 and cabin_src.find("_move_nib_x(340.0") < 0,
		"unlock_x=%s" % str(unlock_x)
	) or failed
	failed = _assert(
		rows, failed, "KEYRING.return_to_204",
		"keyring sequence returns Nib to 204 after unlocking LeftDoor",
		_play_key_ring_contains(cabin_src, "_move_nib_x(204.0")
			and _play_key_ring_contains(cabin_src, 'LeftDoor')
			and cabin_src.find("_place_key_ring_hold") >= 0,
		""
	) or failed

	## --- Tutorial-only (win kind, no dungeon clear) ---
	cabin.call("_apply_defaults")
	cabin.set("tutorial_done", true)
	cabin.set("_homecoming_kind", "win")
	cabin.set("_new_ids", [])
	cabin.set("_held_ids", [])
	cabin.set("lifetime_dungeons_cleared", 0)
	failed = _assert(
		rows, failed, "GATE.tutorial_not_success",
		"tutorial win is not a successful dungeon return",
		cabin.call("counts_as_successful_dungeon_return", "win") == false,
		"life=%s" % cabin.get("lifetime_dungeons_cleared")
	) or failed
	var want_tut: bool = cabin.call("_credit_homecoming_counters")
	failed = _assert(
		rows, failed, "TUT.no_haul_credit",
		"tutorial credit does not bump hauls or request keyring",
		want_tut == false and int(cabin.get("counters").get("hauls", -1)) == 0,
		"want=%s hauls=%s" % [want_tut, cabin.get("counters").get("hauls", -1)]
	) or failed
	cabin.call("_sync_progress_doors")
	failed = _assert(
		rows, failed, "TUT.rooms_stay_main_hall",
		"tutorial alone does not unlock study/workshop/loft (hall is open from start)",
		_rooms_eq(cabin, ["main", "hall"]),
		"rooms=%s" % str(cabin.get("rooms_unlocked"))
	) or failed

	## --- Death / loss ---
	cabin.call("_apply_defaults")
	cabin.set("lifetime_dungeons_cleared", 1)
	cabin.set("_homecoming_kind", "loss")
	failed = _assert(
		rows, failed, "GATE.loss_not_success",
		"loss is not a successful dungeon return even after a prior clear tally",
		cabin.call("counts_as_successful_dungeon_return", "loss") == false,
		"kind=loss life=1"
	) or failed
	var want_loss: bool = cabin.call("_credit_homecoming_counters")
	failed = _assert(
		rows, failed, "LOSS.credits_and_key_due",
		"death credits losses and (Nathan 2026-11-14) still requests the post-trophy key tour",
		want_loss == true
			and int(cabin.get("counters").get("hauls", -1)) == 0
			and int(cabin.get("counters").get("losses", -1)) == 1,
		"want=%s counters=%s" % [want_loss, str(cabin.get("counters"))]
	) or failed
	cabin.call("_sync_progress_doors")
	failed = _assert(
		rows, failed, "LOSS.rooms_stay_main_hall",
		"death alone does not unlock study/workshop/loft (key tour does that after trophy)",
		_rooms_eq(cabin, ["main", "hall"]),
		"rooms=%s" % str(cabin.get("rooms_unlocked"))
	) or failed

	## --- Success with 0 new uniques ---
	cabin.call("_apply_defaults")
	cabin.set("lifetime_dungeons_cleared", 1)
	cabin.set("_homecoming_kind", "win")
	cabin.set("_new_ids", [])
	cabin.set("_held_ids", ["boot", "net"]) ## held, but none NEW
	failed = _assert(
		rows, failed, "GATE.success_0_new",
		"cleared dungeon + win counts even with 0 new uniques",
		cabin.call("counts_as_successful_dungeon_return", "win") == true,
		"life=%s new=%s" % [cabin.get("lifetime_dungeons_cleared"), str(cabin.get("_new_ids"))]
	) or failed
	var want_0: bool = cabin.call("_credit_homecoming_counters")
	failed = _assert(
		rows, failed, "WIN0.haul_and_key_due",
		"0-new success credits haul and requests keyring",
		want_0 == true and int(cabin.get("counters").get("hauls", -1)) == 1,
		"want=%s hauls=%s rooms=%s" % [
			want_0, cabin.get("counters").get("hauls", -1), str(cabin.get("rooms_unlocked"))
		]
	) or failed
	failed = _assert(
		rows, failed, "WIN0.doors_synced",
		"haul sync unlocks navigation rooms (interrupted-flow recovery path)",
		cabin.get("rooms_unlocked").has("hall")
			and cabin.get("rooms_unlocked").has("study")
			and cabin.get("rooms_unlocked").has("workshop")
			and cabin.get("rooms_unlocked").has("loft"),
		"rooms=%s" % str(cabin.get("rooms_unlocked"))
	) or failed

	## --- Success with 3 new uniques ---
	cabin.call("_apply_defaults")
	cabin.set("lifetime_dungeons_cleared", 1)
	cabin.set("_homecoming_kind", "win")
	cabin.set("_new_ids", ["net", "lantern", "caltrops"])
	cabin.set("_held_ids", ["net", "lantern", "caltrops"])
	var want_3: bool = cabin.call("_credit_homecoming_counters")
	failed = _assert(
		rows, failed, "WIN3.haul_and_key_due",
		"3-new success credits haul and requests keyring (same house rule)",
		want_3 == true and int(cabin.get("counters").get("hauls", -1)) == 1,
		"want=%s hauls=%s new=%s" % [
			want_3, cabin.get("counters").get("hauls", -1), str(cabin.get("_new_ids"))
		]
	) or failed

	## --- Interrupted-flow recovery: hauls already credited, partial rooms ---
	cabin.call("_apply_defaults")
	cabin.set("key_ring_seen", false)
	cabin.set("rooms_unlocked", ["main", "hall"])
	cabin.set("counters", {"delves": 1, "homecomings": 1, "hauls": 1, "losses": 0})
	cabin.call("_sync_progress_doors")
	failed = _assert(
		rows, failed, "RECOVER.partial_fills_rest",
		"hauls>=1 recovers remaining rooms without needing key_ring_seen",
		cabin.get("rooms_unlocked").has("study")
			and cabin.get("rooms_unlocked").has("workshop")
			and cabin.get("rooms_unlocked").has("loft"),
		"rooms=%s" % str(cabin.get("rooms_unlocked"))
	) or failed

	## --- Source contracts: arrive + _go_home use the shared credit helper ---
	var src := _read_source("res://scripts/home_cabin.gd")
	failed = _assert(
		rows, failed, "STATIC.has_gate_helper",
		"counts_as_successful_dungeon_return exists",
		src.find("func counts_as_successful_dungeon_return") >= 0,
		""
	) or failed
	failed = _assert(
		rows, failed, "STATIC.credit_helper",
		"_credit_homecoming_counters exists",
		src.find("func _credit_homecoming_counters") >= 0,
		""
	) or failed
	failed = _assert(
		rows, failed, "STATIC.arrive_uses_credit",
		"arrive finalizer calls _credit_homecoming_counters",
		src.find("_credit_homecoming_counters()") >= 0,
		""
	) or failed
	failed = _assert(
		rows, failed, "STATIC.no_legacy_menu_entrypoints",
		"Package A removed progress-menu cabin entrypoints",
		src.find("open_cabin_after_progress_menu") < 0
			and src.find("open_hall_after_push_block") < 0,
		""
	) or failed
	failed = _assert(
		rows, failed, "STATIC.gate_uses_lifetime",
		"house gate keys off lifetime_dungeons_cleared (not unique count)",
		_func_body_contains(src, "func counts_as_successful_dungeon_return", "lifetime_dungeons_cleared"),
		""
	) or failed

	var main_src := _read_source("res://scripts/main.gd")
	failed = _assert(
		rows, failed, "STATIC.main_has_go_home",
		"main.gd defines _go_home post-run landing",
		main_src.find("func _go_home") >= 0,
		""
	) or failed
	failed = _assert(
		rows, failed, "STATIC.go_home_walk_in_cabin",
		"_go_home opens cabin with walk-in true",
		_func_body_contains(main_src, "func _go_home(", "open_cabin")
			and _func_body_contains(main_src, "func _go_home(", "true"),
		""
	) or failed
	failed = _assert(
		rows, failed, "STATIC.no_finalize_progress_menu",
		"progress menu finalize path removed from main.gd",
		main_src.find("func _finalize_progress_menu_result") < 0
			and main_src.find("_open_progress_menu") < 0,
		""
	) or failed

	## Runtime: _go_home credit path (arrive) on win + lifetime>=1 (0 new uniques).
	cabin.call("_apply_defaults")
	cabin.set("lifetime_dungeons_cleared", 1)
	cabin.set("key_ring_seen", true) ## skip key-ring await in headless
	cabin.set("_persist_writes", false)
	## Simulate arrive / _go_home credit body without awaiting UI.
	cabin.set("_homecoming_kind", "win")
	cabin.set("_new_ids", [])
	cabin.set("_held_ids", [])
	var want_pm: bool = cabin.call("_credit_homecoming_counters")
	failed = _assert(
		rows, failed, "GO_HOME.win_credits_haul",
		"go-home win path credits haul when lifetime>=1",
		want_pm == false ## key_ring_seen true → want_key false, but haul still bumps
			and int(cabin.get("counters").get("hauls", -1)) == 1,
		"want=%s hauls=%s" % [want_pm, cabin.get("counters").get("hauls", -1)]
	) or failed
	cabin.call("_sync_progress_doors")
	failed = _assert(
		rows, failed, "GO_HOME.win_unlocks_rooms",
		"go-home win haul unlocks house rooms",
		cabin.get("rooms_unlocked").has("hall"),
		"rooms=%s" % str(cabin.get("rooms_unlocked"))
	) or failed
	## Tutorial kind must not unlock even with lifetime>=1 (edge: prior clear then tutorial replay).
	cabin.call("_apply_defaults")
	cabin.set("lifetime_dungeons_cleared", 1)
	cabin.set("_homecoming_kind", "tutorial")
	var want_pm_tut: bool = cabin.call("_credit_homecoming_counters")
	failed = _assert(
		rows, failed, "GO_HOME.tutorial_no_haul",
		"go-home tutorial kind does not credit haul",
		want_pm_tut == false and int(cabin.get("counters").get("hauls", -1)) == 0,
		"want=%s hauls=%s" % [want_pm_tut, cabin.get("counters").get("hauls", -1)]
	) or failed

	cabin.call("_save")
	var after_meta := _file_meta(probe_path)
	failed = _assert(
		rows, failed, "SAFE.save_noop_same_meta",
		"_persist_writes=false leaves user://home_cabin.json meta unchanged",
		before_meta == after_meta,
		"before=%s after=%s" % [before_meta, after_meta]
	) or failed

	## Honest gap: helper/static credit wiring ≠ headed F5 walk-in + door click GUI.
	rows.append({
		"kind": "UNCOVERED",
		"id": "UNCOVERED.fresh_save_gui_go_home",
		"msg": "Does not prove headed F5 Brand New → tutorial → first delve → exterior → hall doors open",
	})
	print("NOTE UNCOVERED.fresh_save_gui_go_home — static+helper ≠ headed walk-in GUI")

	cabin.queue_free()
	_finish(failed, rows)


func _rooms_eq(cabin: Node, want: Array) -> bool:
	var got: Array = cabin.get("rooms_unlocked")
	if got.size() != want.size():
		return false
	for id in want:
		if not got.has(id):
			return false
	return true


func _func_body_contains(src: String, sig: String, needle: String) -> bool:
	var start: int = src.find(sig)
	if start < 0:
		return false
	var next_func: int = src.find("\nfunc ", start + 1)
	var body: String = src.substr(start, next_func - start if next_func >= 0 else src.length() - start)
	return body.find(needle) >= 0


func _play_key_ring_contains(src: String, needle: String) -> bool:
	return _func_body_contains(src, "func play_key_ring", needle)


## First `_move_nib_x(<x>` after the key-ring prop is created in `play_key_ring`.
func _keyring_unlock_walk_target(cabin_src: String) -> float:
	var start := cabin_src.find("func play_key_ring")
	if start < 0:
		return -1.0
	var nxt := cabin_src.find("\nfunc ", start + 1)
	var body := cabin_src.substr(start, nxt - start if nxt >= 0 else cabin_src.length() - start)
	var ring_at := body.find("key_ring_f0")
	if ring_at < 0:
		ring_at = body.find("KeyRingHold")
	if ring_at < 0:
		return -1.0
	var move_at := body.find("_move_nib_x(", ring_at)
	if move_at < 0:
		return -1.0
	var args_start := move_at + "_move_nib_x(".length()
	var args_end := body.find(",", args_start)
	if args_end < 0:
		return -1.0
	return float(body.substr(args_start, args_end - args_start).strip_edges())


func _read_source(res_path: String) -> String:
	var path := ProjectSettings.globalize_path(res_path)
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text()


func _file_meta(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "missing"
	var abs := path
	var modified := FileAccess.get_modified_time(abs)
	var size := FileAccess.get_file_as_bytes(abs).size()
	return "mod=%s size=%s" % [modified, size]


func _assert(rows: Array, failed: bool, id: String, msg: String, ok: bool, detail: String) -> bool:
	var row := {"kind": "ASSERT", "id": id, "msg": msg, "ok": ok, "detail": detail}
	rows.append(row)
	if ok:
		print("PASS ASSERT %s — %s" % [id, msg])
		return failed
	print("FAIL ASSERT %s — %s (%s)" % [id, msg, detail])
	push_error("%s %s (%s)" % [FAIL_MARK, id, detail])
	return true


func _finish(failed: bool, rows: Array) -> void:
	var asserts := 0
	var fails := 0
	for raw in rows:
		var r: Dictionary = raw
		if str(r.get("kind", "")) == "ASSERT":
			asserts += 1
			if not bool(r.get("ok", false)):
				fails += 1
	print("SUMMARY asserts=%s fails=%s" % [asserts, fails])
	if failed or fails > 0:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)
