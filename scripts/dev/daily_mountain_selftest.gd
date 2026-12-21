extends SceneTree
## Today's mountain: the first outing each day is dealt from the date. The same day
## gives the same deal, a different day a different one, it is offered once a day, and
## the outing's record remembers which day it was.
## Run: godot --headless --path . --script res://scripts/dev/daily_mountain_selftest.gd
## Expect DAILY_MOUNTAIN_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const DAILY := preload("res://scripts/daily_mountain.gd")
const RECORD := preload("res://scripts/run_record.gd")

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("FAIL ", what)


func _deal_text() -> String:
	return JSON.stringify(main._campaign.state.get("next_run", {}).get("deals", {}))


func _initialize() -> void:
	## Today's mountain is hidden from players for now (Nathan, 2026-12-20). These checks
	## switch it on to prove it still works, then switch it off at the end.
	DAILY.on = true
	## Pure rules first.
	if DAILY.seed_for("2026-12-15") != 1972466046:
		_fail("the seed for 15 December 2026 changed: %d" % DAILY.seed_for("2026-12-15"))
	if DAILY.seed_for("2026-12-15") == DAILY.seed_for("2026-12-16"):
		_fail("two days share a seed")
	if DAILY.label("2026-12-15") != "15 December":
		_fail("label reads '%s'" % DAILY.label("2026-12-15"))
	for bad in ["", "2026-13-01", "2026-1-1", "today", "2026-12-32"]:
		if DAILY.is_key(bad):
			_fail("'%s' was accepted as a day" % bad)
	OS.set_environment("SPIN_RUN_SEED", "")
	OS.set_environment("SPIN_DAILY_DATE", "2026-12-15")
	if DAILY.today_key() != "2026-12-15":
		_fail("the test date was not picked up")
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("DAILY_MOUNTAIN_FAIL")
		quit(1)
		return
	main = lib.main
	main._playtest_middle()
	for i in 90:
		await process_frame
	var cabin = main.home_cabin
	main.campaign_map.hide_map()
	main.in_delve = false
	cabin.daily_armed = ""
	cabin.daily_last = ""
	## Opening the map on a new day rolls that day's deal (no map slip anymore).
	main._open_campaign_map()
	for i in 20:
		await process_frame
	if cabin.daily_armed != "2026-12-15":
		_fail("opening the map did not set out today's mountain (armed '%s')" % cabin.daily_armed)
	var held_map = main.campaign_map.held_map()
	if held_map.daily_slip_text().strip_edges() != "":
		_fail("the map still shows a today's-mountain slip: '%s'" % held_map.daily_slip_text())
	if held_map.get_node_or_null("Sheet/DailySlip") != null:
		_fail("DailySlip node is still on the map sheet")
	var first: String = _deal_text()
	if first.length() < 8:
		_fail("no deal was rolled")
	## An ordinary re-roll replaces it; opening the map again brings the same deal back.
	main.campaign_map.hide_map()
	main._campaign_seed_next_run_if_needed(true)
	if cabin.daily_armed != "":
		_fail("an ordinary deal is still marked as today's mountain")
	var ordinary: String = _deal_text()
	main._open_campaign_map()
	for i in 20:
		await process_frame
	if _deal_text() != first:
		_fail("the same day dealt a different mountain the second time")
	if ordinary == first:
		print("note: the ordinary deal happened to match the day's deal")
	## Another day, another mountain.
	main.campaign_map.hide_map()
	OS.set_environment("SPIN_DAILY_DATE", "2026-12-16")
	main._open_campaign_map()
	for i in 20:
		await process_frame
	if cabin.daily_armed != "2026-12-16":
		_fail("a new day did not replace yesterday's waiting mountain")
	if _deal_text() == first:
		_fail("16 December dealt the same mountain as 15 December")
	## Setting out takes it: the outing remembers the day, and it is not offered again.
	main.campaign_map.hide_map()
	main._begin_campaign_delve(0, false, false)
	for i in 400:
		await process_frame
		if main.phase == "fight" or main.draft_action == "delve_begin":
			break
	if str(main._outing.get("daily", "")) != "2026-12-16":
		_fail("the outing does not remember its day: '%s'" % str(main._outing.get("daily", "")))
	if cabin.daily_last != "2026-12-16" or cabin.daily_armed != "":
		_fail("setting out did not use up the day (last '%s', armed '%s')" % [cabin.daily_last, cabin.daily_armed])
	if cabin.daily_wants_arming():
		_fail("today's mountain is offered a second time")
	if main._daily_arm_if_due():
		_fail("a deal was re-rolled in the middle of an outing")
	## The record and the postcard carry the day.
	var rec: Dictionary = RECORD.build({"outcome": "home", "area": "Verdant Hollow", "daily": "2026-12-16"})
	if str(rec.get("daily", "")) != "2026-12-16":
		_fail("the record dropped the day")
	var lines: Array[String] = RECORD.lines(rec)
	if lines.is_empty() or lines[0].find("16 December") < 0:
		_fail("the postcard's first line does not name the day")
	if RECORD.share_text(rec).find("16 December") < 0:
		_fail("the text to paste does not name the day")
	if str(RECORD.build({"daily": "nonsense"}).get("daily", "x")) != "":
		_fail("a bad day was kept in a record")
	if not RECORD.lines(RECORD.build({"outcome": "home"})).is_empty() and RECORD.lines(RECORD.build({"outcome": "home"}))[0].find("mountain of") >= 0:
		_fail("an ordinary outing was called a day's mountain")
	## Hidden: nothing is armed, a deal waiting from before is played as an ordinary one,
	## and no postcard or paste text names the day.
	DAILY.on = false
	cabin.daily_last = ""
	cabin.daily_armed = "2026-12-16"
	if cabin.daily_wants_arming():
		_fail("hidden: today's mountain still wants arming")
	if cabin.daily_take() != "" or cabin.daily_armed != "":
		_fail("hidden: setting out still took a day's mountain")
	var old_rec: Dictionary = RECORD.build({"outcome": "home", "area": "Verdant Hollow", "daily": "2026-12-16"})
	if "\n".join(PackedStringArray(RECORD.lines(old_rec))).find("16 December") >= 0:
		_fail("hidden: the postcard still names the day")
	if RECORD.share_text(old_rec).find("16 December") >= 0:
		_fail("hidden: the text to paste still names the day")
	print("DAILY_MOUNTAIN_OK" if fails.is_empty() else "DAILY_MOUNTAIN_FAIL %d" % fails.size())
	quit(1 if not fails.is_empty() else 0)
