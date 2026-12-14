extends SceneTree
## Headless checks for the pip purse (pure carry_purse.gd). Does not boot main.gd.
##
## Run: godot --headless --path . --script res://scripts/dev/carry_purse_selftest.gd

const OK_MARK := "CARRY_PURSE_OK"
const FAIL_MARK := "CARRY_PURSE_FAIL"
const P := preload("res://scripts/carry_purse.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var rows: Array = []
	var failed := false
	var c1 := _it(1, 1)
	var u2 := _it(2, 2)
	var r3 := _it(3, 3)
	var lantern := _it(4, 3, "tithe_lantern")
	var curse := _it(5, 1, "rust")
	curse["curse"] = true

	## Costs / values.
	failed = _check(rows, failed, "cost.common", P.cost(c1) == 2, str(P.cost(c1)))
	failed = _check(rows, failed, "cost.uncommon", P.cost(u2) == 4, str(P.cost(u2)))
	failed = _check(rows, failed, "cost.rare", P.cost(r3) == 6, str(P.cost(r3)))
	failed = _check(rows, failed, "leave.half", P.leave_value(c1) == 1 and P.leave_value(u2) == 2 and P.leave_value(r3) == 3, "")
	failed = _check(rows, failed, "expire.full", P.expire_value(r3) == 6, "")
	failed = _check(rows, failed, "lantern.free", P.cost(lantern) == 0 and P.leave_value(lantern) == 0, "")
	failed = _check(rows, failed, "curse.free", P.cost(curse) == 0 and P.leave_value(curse) == 0, "")

	## Fresh room: 8 pips, nothing expiring.
	var hand: Array = [c1, u2, r3, lantern]
	var e: Dictionary = P.enter_room(0, hand)
	failed = _check(rows, failed, "enter.allowance", int(e.purse) == 8, str(e.purse))
	failed = _check(rows, failed, "enter.no_expire", (e.expiring_uids as Array).is_empty(), "")

	## Example from design: take the common, leave uncommon + rare.
	## 8 - 2 = 6 left, + 2 + 3 = 11 saved.
	var res: Dictionary = P.resolve_portal(8, hand, [1, 4])
	failed = _check(rows, failed, "portal.ok", bool(res.ok), "")
	failed = _check(rows, failed, "portal.saved_11", int(res.saved) == 11, str(res.saved))
	failed = _check(rows, failed, "portal.kept_2", (res.kept as Array).size() == 2, "")
	failed = _check(rows, failed, "portal.trip_counted", int((res.kept[0] as Dictionary).get("carry_trips", 0)) == 1, "")
	failed = _check(rows, failed, "portal.lantern_no_trip", int((res.kept[1] as Dictionary).get("carry_trips", 0)) == 0, "")
	failed = _check(rows, failed, "portal.source_untouched", int(c1.get("carry_trips", 0)) == 0, "")

	## Overspend rejected.
	failed = _check(rows, failed, "portal.overspend", not bool(P.resolve_portal(8, hand, [1, 2, 3]).ok), "")
	failed = _check(rows, failed, "portal.unknown_uid", not bool(P.resolve_portal(8, hand, [99]).ok), "")
	failed = _check(rows, failed, "portal.dupe_uid", not bool(P.resolve_portal(8, hand, [1, 1]).ok), "")

	## Next room: the carried common expires and pays 2; saved 11 + 8 + 2 = 21.
	var hand2: Array = res.kept
	var e2: Dictionary = P.enter_room(11, hand2)
	failed = _check(rows, failed, "expire.listed", e2.expiring_uids == [1], str(e2.expiring_uids))
	failed = _check(rows, failed, "expire.purse", int(e2.purse) == 21, str(e2.purse))
	failed = _check(rows, failed, "expire.not_packable", not bool(P.resolve_portal(21, hand2, [1], e2.expiring_uids).ok), "")
	var res2: Dictionary = P.resolve_portal(21, hand2, [4], e2.expiring_uids)
	failed = _check(rows, failed, "expire.removed", (res2.expired as Array).size() == 1 and (res2.kept as Array).size() == 1, "")
	failed = _check(rows, failed, "expire.saved_21", int(res2.saved) == 21, str(res2.saved))

	## Lantern never expires across three rooms.
	var lh: Array = [lantern]
	for k in 3:
		var er: Dictionary = P.enter_room(0, lh)
		failed = _check(rows, failed, "lantern.never_expires.%d" % k, (er.expiring_uids as Array).is_empty(), "")
		lh = P.resolve_portal(int(er.purse), lh, [4], er.expiring_uids).kept

	## Savings cap 24 + fizzle.
	var big: Array = [_it(10, 3), _it(11, 3), _it(12, 3), _it(13, 3)]
	var rc: Dictionary = P.resolve_portal(20, big, [])
	failed = _check(rows, failed, "cap.saved", int(rc.saved) == 24, str(rc.saved))
	failed = _check(rows, failed, "cap.fizzled", int(rc.fizzled) == 8, str(rc.fizzled))
	## Spending more than 24 inside the room is fine.
	var big5: Array = big + [_it(14, 1)]
	failed = _check(rows, failed, "cap.spend_over_24", bool(P.resolve_portal(26, big5, [10, 11, 12, 13, 14]).ok), "26 pips spent")
	failed = _check(rows, failed, "cap.spend_over_purse", not bool(P.resolve_portal(25, big5, [10, 11, 12, 13, 14]).ok), "")

	## Default pack: lantern first, then highest rank that fits.
	var dh: Array = [c1, u2, r3, lantern, curse]
	var dp: Array = P.default_pack(8, dh)
	failed = _check(rows, failed, "default.lantern_rare_common", dp == [4, 3, 1], str(dp))
	failed = _check(rows, failed, "default.no_curse", not dp.has(5), "")
	failed = _check(rows, failed, "default.skips_expiring", not P.default_pack(8, dh, [3]).has(3), "")

	## Rank read now: an upgraded item costs its new rank.
	var up := _it(20, 1)
	up["pack_tier"] = 3
	failed = _check(rows, failed, "rank.read_now", P.cost(up) == 6, "")

	for r in rows:
		print(r)
	print(FAIL_MARK if failed else OK_MARK)
	quit(1 if failed else 0)


func _it(uid: int, tier: int, cid: String = "") -> Dictionary:
	return {"uid": uid, "card_id": cid if cid != "" else "item_%d" % uid, "pack_tier": tier, "name": "I%d" % uid}


func _check(rows: Array, failed: bool, id: String, ok: bool, detail: String) -> bool:
	rows.append("%s %s %s" % ["PASS" if ok else "FAIL", id, detail])
	return failed or not ok
