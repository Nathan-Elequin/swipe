extends SceneTree
## Headless check: recent-edits ranking + Play Latest entry path still skips the map.
## Run: godot --headless --path . --script res://scripts/dev/play_latest_selftest.gd


func _init() -> void:
	var code: int = 0
	code = maxi(code, _check_recent_counts())
	code = maxi(code, _check_brick_speed_demon_top())
	code = maxi(code, _check_play_latest_source())
	quit(code)


func _check_recent_counts() -> int:
	var RECENT := load("res://scripts/recent_edits.gd")
	if RECENT == null:
		push_error("play_latest_selftest: missing recent_edits.gd")
		return 1
	if int(RECENT.MONSTER_COUNT) != 10 or int(RECENT.ITEM_COUNT) != 6:
		push_error(
			"play_latest_selftest: expected MONSTER_COUNT=10 ITEM_COUNT=6 got %s/%s"
			% [RECENT.MONSTER_COUNT, RECENT.ITEM_COUNT]
		)
		return 1
	print("play_latest_selftest: counts ok")
	return 0


func _check_brick_speed_demon_top() -> int:
	var RECENT := load("res://scripts/recent_edits.gd")
	var catalog: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if typeof(catalog) != TYPE_DICTIONARY:
		push_error("play_latest_selftest: catalog.json unreadable")
		return 1
	var monsters_by_id := {}
	var items_by_id := {}
	for row in (catalog as Dictionary).get("monsters", []):
		if typeof(row) == TYPE_DICTIONARY and str(row.get("id", "")) != "":
			monsters_by_id[str(row["id"])] = row
	for row2 in (catalog as Dictionary).get("items", []):
		if typeof(row2) == TYPE_DICTIONARY and str(row2.get("id", "")) != "":
			items_by_id[str(row2["id"])] = row2
	if not monsters_by_id.has("brick") or not monsters_by_id.has("speed_demon"):
		push_error("play_latest_selftest: brick/speed_demon missing from catalog")
		return 1
	var latest: PackedStringArray = RECENT.latest_ids("monster", monsters_by_id, items_by_id, 10)
	if latest.size() < 2:
		push_error("play_latest_selftest: expected at least 2 recent monsters, got %s" % latest.size())
		return 1
	if str(latest[0]) != "brick" or str(latest[1]) != "speed_demon":
		push_error(
			"play_latest_selftest: top two should be brick, speed_demon — got %s"
			% ", ".join(latest)
		)
		return 1
	if latest.size() > 10:
		push_error("play_latest_selftest: monster list longer than 10")
		return 1
	var items: PackedStringArray = RECENT.latest_ids("item", monsters_by_id, items_by_id, 6)
	if items.size() > 6:
		push_error("play_latest_selftest: item list longer than 6")
		return 1
	for mid in latest:
		if not monsters_by_id.has(str(mid)):
			push_error("play_latest_selftest: unknown monster id %s" % mid)
			return 1
	for iid in items:
		if not items_by_id.has(str(iid)):
			push_error("play_latest_selftest: unknown item id %s" % iid)
			return 1
	print("play_latest_selftest: brick/speed_demon top + catalog filter ok (%s mons, %s items)" % [latest.size(), items.size()])
	return 0


func _check_play_latest_source() -> int:
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find("await _begin_adventure()") >= 0 and src.find("func _play_latest()") >= 0:
		## Ensure _play_latest itself no longer routes through adventure/map.
		var start: int = src.find("func _play_latest()")
		var nxt: int = src.find("\nfunc ", start + 1)
		var body: String = src.substr(start, nxt - start)
		if body.find("_begin_adventure") >= 0:
			push_error("play_latest_selftest: _play_latest still calls _begin_adventure")
			return 1
		if body.find("_dev_enter") < 0 or body.find("_dev_fill_latest") < 0:
			push_error("play_latest_selftest: _play_latest must fill latest then _dev_enter")
			return 1
	print("play_latest_selftest: _play_latest source path ok")
	return 0
