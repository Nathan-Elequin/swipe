extends SceneTree
## Over-10 gains must pause for a discard before the player can keep going.
## Ballistic Knife Vest's Fan Knives is a legal throw-away.
## Run: godot --headless --path . --script res://scripts/dev/hand_gain_cap_selftest.gd
const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "HAND_GAIN_CAP_OK"
const FAIL_MARK := "HAND_GAIN_CAP_FAIL"
const TEN := [
	"ballistic_knife_vest",
	"cleaver",
	"grimoire",
	"spiked_shield",
	"bola",
	"sai",
	"longbow",
	"tesla_coil",
	"polymorph",
	"net",
]

var lib
var bad := false


func _hand_ids() -> Array:
	var out: Array = []
	for it in lib.main.hotbar:
		out.append(str(it.get("card_id", "")))
	return out


func _expect(tag: String, ok: bool, extra: String = "") -> void:
	print("  ok   " if ok else "  FAIL ", tag, ("  " + extra) if extra != "" else "")
	if not ok:
		bad = true


func _campaign() -> void:
	lib.main._campaign_on = true
	lib.main.in_delve = true
	lib.main.in_tutorial = false


func _wait_feed(secs: float = 8.0) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) / 1000.0 < secs:
		await process_frame
		if not lib.main.pending_feed.is_empty():
			return lib.main.pending_feed.duplicate(true)
	return {}


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print(FAIL_MARK)
		quit(1)
		return
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_expect(
		"vest awaits token gain",
		src.find("await _gain_token_item(\"ballistic_knives\")") >= 0
	)
	var token_body := _func_body(src, "func _gain_token_item")
	_expect(
		"token gain waits for over-10 discard",
		token_body.find("await _enforce_hand_cap()") >= 0
	)
	_expect(
		"mill draw waits for over-10 discard",
		_func_body(src, "func _draw_unseen_item").find("await _enforce_hand_cap()") >= 0
	)
	await _case_vest_asks_and_knives_are_legal()
	await _case_draw_unseen_asks()
	await _case_try_gain_still_asks()
	print(FAIL_MARK if bad else OK_MARK)
	quit(1 if bad else 0)


func _func_body(src: String, header: String) -> String:
	var i: int = src.find(header)
	if i < 0:
		return ""
	var j: int = src.find("\nfunc ", i + header.length())
	if j < 0:
		return src.substr(i)
	return src.substr(i, j - i)


func _case_vest_asks_and_knives_are_legal() -> void:
	if not lib.stage(["goblin", "golem", "wizard", "golem", "wizard", "golem"], "goblin", TEN):
		_expect("vest stage", false)
		return
	_campaign()
	lib.main.phase = "fighting"
	var done := {"v": false}
	var run := func() -> void:
		await lib.main._apply_ballistic_vest_on_spin()
		done["v"] = true
	run.call()
	var feed: Dictionary = await _wait_feed()
	_expect("vest gain opens a discard", str(feed.get("kind", "")) == "forced_gain", str(feed))
	_expect("hand is 11 until they throw one", lib.main.hotbar.size() == 11, str(_hand_ids()))
	var knife_uid: int = -1
	for it in lib.main.hotbar:
		if str(it.get("card_id", "")) == "ballistic_knives":
			knife_uid = int(it.get("uid", -1))
			break
	var uids: Array = feed.get("uids", [])
	var knives_ok := false
	for u in uids:
		if int(u) == knife_uid:
			knives_ok = true
			break
	_expect("Fan Knives is one of the throw-aways", knives_ok and knife_uid >= 0, "uid=%s uids=%s" % [knife_uid, str(uids)])
	if knife_uid >= 0:
		await lib.main._use_item(knife_uid)
	var waited: int = 0
	while not done["v"] and waited < 240:
		waited += 1
		await process_frame
	_expect("clicking Fan Knives discards it, it does not pick 3", lib.main.pending_choice.is_empty() and lib.main.pending_mark.is_empty())
	_expect("hand is back at 10", lib.main.hotbar.size() == 10, str(_hand_ids()))
	_expect("Fan Knives left", not _hand_ids().has("ballistic_knives"), str(_hand_ids()))


func _case_draw_unseen_asks() -> void:
	if not lib.stage(["goblin", "golem", "wizard", "golem", "wizard", "golem"], "goblin", TEN):
		_expect("draw stage", false)
		return
	_campaign()
	## Catalog id is da_boot (Boot was renamed); plain "boot" is gone from items_by_id.
	lib.main.item_pool = ["hex", "da_boot", "shield"]
	var done := {"v": false}
	var run := func() -> void:
		await lib.main._draw_unseen_item()
		done["v"] = true
	run.call()
	var feed: Dictionary = await _wait_feed()
	_expect("a mill draw over 10 opens a discard", str(feed.get("kind", "")) == "forced_gain", str(feed))
	if not feed.is_empty():
		var uids: Array = feed.get("uids", [])
		if not uids.is_empty():
			lib.main._feed_bell_overlay(int(uids[0]))
	var waited: int = 0
	while not done["v"] and waited < 240:
		waited += 1
		await process_frame
	_expect("after the mill-draw discard the hand is 10", lib.main.hotbar.size() == 10, str(_hand_ids()))


func _case_try_gain_still_asks() -> void:
	if not lib.stage(["goblin", "golem", "wizard", "golem", "wizard", "golem"], "goblin", TEN):
		_expect("gain stage", false)
		return
	_campaign()
	var done := {"v": false}
	var run := func() -> void:
		await lib.main._try_gain_item("hex")
		done["v"] = true
	run.call()
	var feed: Dictionary = await _wait_feed()
	_expect("a normal gain over 10 still opens a discard", str(feed.get("kind", "")) == "forced_gain", str(feed))
	if not feed.is_empty():
		var uids: Array = feed.get("uids", [])
		if not uids.is_empty():
			lib.main._feed_bell_overlay(int(uids[0]))
	var waited: int = 0
	while not done["v"] and waited < 240:
		waited += 1
		await process_frame
	_expect("after a normal gain discard the hand is 10", lib.main.hotbar.size() == 10, str(_hand_ids()))
