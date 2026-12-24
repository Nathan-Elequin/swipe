extends SceneTree
## One click waits in line: a click on an item while the last one is still resolving is
## remembered and fires once the game is ready. Only one waits; a newer click replaces it;
## it is dropped when the fight moves on, on Undo, and when the game asks a question.
## Run: godot --headless --path . --script res://scripts/dev/click_queue_selftest.gd
## Expect CLICK_QUEUE_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib
var main: Node


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("CLICK_QUEUE_FAIL")
		quit(1)
		return
	main = lib.main
	await _waits_and_fires()
	await _idle_click_is_not_queued()
	await _newer_click_replaces()
	await _dropped_when_the_monster_is_beaten()
	await _dropped_on_undo()
	lib.summary("CLICK_QUEUE", 5)
	quit(1 if not lib.fails.is_empty() else 0)


func _has(card_id: String) -> bool:
	return lib.uid_of(card_id) >= 0


## Start a use without waiting for it, and say whether the game is now mid-resolve.
func _start(card_id: String) -> bool:
	## Real pacing here, so a use takes long enough to click during it.
	Engine.time_scale = 1.0
	main.wheel_view.set_meta("qa_instant", false)
	main._use_item(lib.uid_of(card_id))
	for i in 12:
		if bool(main._item_hold) or int(main._item_resolve_depth) > 0:
			if OS.get_environment("CLICK_QUEUE_TRACE") != "":
				print("busy after %d frames (%s)" % [i, card_id])
			return true
		await process_frame
	return false


func _waits_and_fires() -> void:
	await lib.stage(["golem", "wizard", "ogre"], "golem", ["double_axe", "helmet", "arrow_head"])
	lib.set_face(30, 1)
	var blk0: int = int(main.blk)
	if not await _start("double_axe"):
		lib.fail("waits", "the axe resolved at once; there was no busy moment to click in")
	var took: bool = main._try_queue_click(lib.uid_of("helmet"))
	if not took:
		lib.fail("waits", "a click during a resolve was not remembered")
	await lib.settle()
	var t0 := Time.get_ticks_msec()
	while took and _has("helmet") and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	await lib.settle()
	if _has("double_axe"):
		lib.fail("waits", "the first item was not used")
	if took and _has("helmet"):
		lib.fail("waits", "the waiting click never fired")
	if int(main._queued_click_uid) != -1:
		lib.fail("waits", "the waiting click was not cleared after it fired")
	if took and int(main.blk) <= blk0:
		lib.fail("waits", "Block did not go up")
	if not _has("arrow_head"):
		lib.fail("waits", "an item nobody clicked was used")


func _idle_click_is_not_queued() -> void:
	await lib.stage(["golem", "wizard", "ogre"], "golem", ["shield", "helmet"])
	lib.set_face(30, 1)
	if main._try_queue_click(lib.uid_of("helmet")):
		lib.fail("idle", "a click was put in line while nothing was resolving")
	if int(main._queued_click_uid) != -1:
		lib.fail("idle", "something is waiting in line in a quiet fight")


func _newer_click_replaces() -> void:
	await lib.stage(["golem", "wizard", "ogre"], "golem", ["double_axe", "helmet", "medallion"])
	lib.set_face(30, 1)
	if not await _start("double_axe"):
		lib.fail("replaces", "the axe resolved at once; there was no busy moment to click in")
		await lib.settle()
		return
	if not (main._try_queue_click(lib.uid_of("helmet")) and main._try_queue_click(lib.uid_of("medallion"))):
		lib.fail("replaces", "a click during a resolve was not remembered")
	await lib.settle()
	## Wave 2 slash banners can stay visible after settle; wait until the queued click fires.
	var t0 := Time.get_ticks_msec()
	while _has("medallion") and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	await lib.settle()
	if not _has("helmet"):
		lib.fail("replaces", "the older waiting click fired too")
	if _has("medallion"):
		lib.fail("replaces", "the newer waiting click did not fire")


func _dropped_when_the_monster_is_beaten() -> void:
	await lib.stage(["golem", "wizard", "ogre"], "golem", ["double_axe", "shield"])
	lib.set_face(1, 1)
	if not await _start("double_axe"):
		lib.fail("beaten", "the axe resolved at once; there was no busy moment to click in")
		await lib.settle()
		return
	if not main._try_queue_click(lib.uid_of("shield")):
		lib.fail("beaten", "a click during a resolve was not remembered")
	await lib.settle()
	for i in 30:
		await process_frame
	await lib.settle()
	if not _has("shield"):
		lib.fail("beaten", "a waiting click fired after its monster was beaten")
	if int(main._queued_click_uid) != -1:
		lib.fail("beaten", "the waiting click was kept after the fight moved on")


func _dropped_on_undo() -> void:
	await lib.stage(["golem", "wizard", "ogre"], "golem", ["double_axe", "helmet"])
	lib.set_face(30, 1)
	if not await _start("double_axe"):
		lib.fail("undo", "the axe resolved at once; there was no busy moment to click in")
		await lib.settle()
		return
	if not main._try_queue_click(lib.uid_of("helmet")):
		lib.fail("undo", "a click during a resolve was not remembered")
	main._undo_invalidate_inflight()
	if int(main._queued_click_uid) != -1:
		lib.fail("undo", "Undo left a click waiting in line")
	await lib.settle()
