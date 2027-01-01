extends SceneTree
## Headless: mill filter default-on, cutoff, rank refill.
## Run: godot --headless --path . --script res://scripts/dev/mill_filter_selftest.gd


func _init() -> void:
	var code: int = 0
	var F: GDScript = load("res://scripts/tools/mill_filter.gd")
	if F == null:
		push_error("mill_filter_selftest: missing mill_filter.gd")
		quit(1)
		return
	var f: RefCounted = F.new()
	code = maxi(code, _check_default_on(f))
	code = maxi(code, _check_cutoff(f, F))
	code = maxi(code, _check_refill(f))
	code = maxi(code, _check_ranked_object_stamps(f))
	quit(code)


func _check_default_on(f: RefCounted) -> int:
	if f.is_off("item", "shield"):
		push_error("mill_filter_selftest: default should be on")
		return 1
	if not f.allows("item", "shield", false):
		push_error("mill_filter_selftest: allows failed")
		return 1
	if not f.allows("item", "shield", true):
		push_error("mill_filter_selftest: tutorial must allow")
		return 1
	f.set_off("item", "shield", true)
	if f.allows("item", "shield", false):
		push_error("mill_filter_selftest: off card still allowed")
		return 1
	if not f.allows("item", "shield", true):
		push_error("mill_filter_selftest: tutorial must ignore off")
		return 1
	print("mill_filter_selftest: default / tutorial ok")
	return 0


func _check_cutoff(f: RefCounted, _F: GDScript) -> int:
	f.clear()
	var monsters := {
		"a": {"id": "a", "status": "live", "tier": 1},
		"b": {"id": "b", "status": "live", "tier": 1},
		"c": {"id": "c", "status": "live", "tier": 1},
	}
	var items := {
		"x": {"id": "x", "status": "live", "tier": 1, "card_color": "atk"},
		"y": {"id": "y", "status": "live", "tier": 2, "card_color": "blk"},
		"z": {"id": "z", "status": "live", "tier": 3, "card_color": "defeat"},
	}
	## No recent-edits stamps: live_ids falls through to sorted leftovers.
	f.cutoff("item", 1, true, monsters, items)
	var ids: PackedStringArray = f.live_ids("item", monsters, items)
	if ids.size() < 2:
		push_error("mill_filter_selftest: expected leftover items")
		return 1
	if f.is_off("item", str(ids[0])):
		push_error("mill_filter_selftest: cutoff should leave index 0 on")
		return 1
	if not f.is_off("item", str(ids[1])):
		push_error("mill_filter_selftest: cutoff should turn index 1 off")
		return 1
	print("mill_filter_selftest: cutoff ok")
	return 0


func _check_refill(f: RefCounted) -> int:
	f.clear()
	f.set_off("monster", "boss_a", true)
	f.set_off("monster", "boss_b", true)
	var by := {
		"minion": {"tier": 1},
		"boss_a": {"tier": 3},
		"boss_b": {"tier": 3},
	}
	var pool: Array = ["minion"]
	var skipped: Array = ["boss_a", "boss_b"]
	f.refill_missing_ranks(pool, skipped, by)
	if not pool.has("boss_a") or not pool.has("boss_b"):
		push_error("mill_filter_selftest: missing Boss rank should refill")
		return 1
	pool = ["minion", "elite"]
	by["elite"] = {"tier": 2}
	skipped = ["minion_off"]
	by["minion_off"] = {"tier": 1}
	f.refill_missing_ranks(pool, skipped, by)
	if pool.has("minion_off"):
		push_error("mill_filter_selftest: should not refill a rank that is still on")
		return 1
	print("mill_filter_selftest: refill ok")
	return 0


func _check_ranked_object_stamps(f: RefCounted) -> int:
	## Live recent-edits.json mixes unix numbers and {at:...} objects.
	## Opening the mill filter used to crash on int(Dictionary).
	var monsters := {
		"admirer": {"id": "admirer", "status": "live", "tier": 1},
		"brick": {"id": "brick", "status": "live", "tier": 1},
	}
	var items := {
		"blightblade": {"id": "blightblade", "status": "live", "tier": 1, "card_color": "atk"},
		"shield": {"id": "shield", "status": "live", "tier": 1, "card_color": "blk"},
	}
	var ids: PackedStringArray = f.live_ids("monster", monsters, items)
	if ids.size() < 1:
		push_error("mill_filter_selftest: ranked object stamps returned no monsters")
		return 1
	print("mill_filter_selftest: ranked object stamps ok (%s)" % ids.size())
	return 0
