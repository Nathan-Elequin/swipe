extends RefCounted
## F5 / playtest-only clipboard dump for Cursor. Never shown to players.
## `copy_hand.gd` gathers a snapshot from main and this turns it into paste text.

const HEADER := "=== SPINHERITANCE DEBUG DUMP ==="


static func compose(snap: Dictionary) -> String:
	var out: PackedStringArray = PackedStringArray()
	out.append(HEADER)
	out.append("time_unix %s" % str(snap.get("time_unix", "")))
	out.append("ticks_msec %s" % str(snap.get("ticks_msec", "")))
	out.append("playtest_on %s chrome %s editor %s headless %s" % [
		str(snap.get("playtest_on", false)),
		str(snap.get("playtest_chrome", false)),
		str(snap.get("editor", false)),
		str(snap.get("headless", false)),
	])
	out.append("phase %s hp %s/%s blk %s moves %s player_poison %s facing %s" % [
		str(snap.get("phase", "")),
		str(snap.get("hp", 0)),
		str(snap.get("hp_max", 0)),
		str(snap.get("blk", 0)),
		str(snap.get("moves", 0)),
		str(snap.get("player_poison", 0)),
		str(snap.get("facing_index", -1)),
	])
	out.append("in_tutorial %s in_delve %s mobs_defeated %s time_scale %s" % [
		str(snap.get("in_tutorial", false)),
		str(snap.get("in_delve", false)),
		str(snap.get("mobs_defeated", 0)),
		str(snap.get("time_scale", 1.0)),
	])
	out.append("")
	out.append("--- locks ---")
	var locks: Dictionary = snap.get("locks", {})
	if typeof(locks) == TYPE_DICTIONARY:
		var keys: Array = locks.keys()
		keys.sort()
		for k in keys:
			out.append("%s %s" % [str(k), _fmt(locks[k])])
	out.append("")
	out.append("--- pending ---")
	var pending: Dictionary = snap.get("pending", {})
	if typeof(pending) == TYPE_DICTIONARY:
		for k in pending.keys():
			out.append("%s %s" % [str(k), _fmt(pending[k])])
	out.append("")
	out.append("--- wheel ---")
	var wheel: Array = snap.get("wheel", [])
	if wheel.is_empty():
		out.append("(empty)")
	else:
		for i in wheel.size():
			var seat = wheel[i]
			if typeof(seat) != TYPE_DICTIONARY:
				out.append("[%s] %s" % [i, _fmt(seat)])
				continue
			var mark: String = " FACING" if bool(seat.get("facing", false)) else ""
			out.append("[%s]%s %s" % [i, mark, JSON.stringify(seat)])
	out.append("")
	out.append("--- hotbar ---")
	var items: Array = snap.get("hotbar", [])
	if items.is_empty():
		out.append("(empty)")
	else:
		for it in items:
			out.append(JSON.stringify(it) if typeof(it) == TYPE_DICTIONARY else _fmt(it))
	out.append("")
	out.append("--- combat log (player-facing) ---")
	out.append(str(snap.get("combat_log", "")).strip_edges())
	out.append("")
	out.append("--- session log ---")
	out.append(str(snap.get("session_log", "")).strip_edges())
	out.append("")
	out.append("--- end dump ---")
	return "\n".join(out)


static func _fmt(v: Variant) -> String:
	match typeof(v):
		TYPE_DICTIONARY, TYPE_ARRAY:
			return JSON.stringify(v)
		TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_NIL:
			return str(v)
	return "<%s>" % type_string(typeof(v))
