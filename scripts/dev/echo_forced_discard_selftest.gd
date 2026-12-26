extends SceneTree
## Echo Bell shows the last Item Discarded, whoever made you Discard it (Nathan's note
## 2026-12-16: Hired Hand, Worm, and the like). The card face must change with no extra
## refresh from the test: the game's own redraw has to pick it up.
## Run: godot --headless --path . --script res://scripts/dev/echo_forced_discard_selftest.gd
## Expect: ECHO_FORCED_DISCARD_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib
var main: Node
var failed := false


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("ECHO_FORCED_DISCARD_FAIL")
		quit(1)
		return
	main = lib.main
	await _feed_case("hired_hand", "hired_bribe", func(uid: int) -> void: await main._pay_hired_hand(uid))
	await _feed_case("almighty_worm", "worm_hunger", func(uid: int) -> void: await main._feed_worm(uid))
	await _steal_case()
	## Gelatinous Cube no longer eats an Item on Spin (Boss Enter → Curse Item rework).
	if failed:
		print("ECHO_FORCED_DISCARD_FAIL")
		quit(1)
		return
	print("ECHO_FORCED_DISCARD_OK")
	quit(0)


## A monster asks for an Item and gets the Shield.
func _feed_case(face: String, kind: String, pay: Callable) -> void:
	if not _stage(face, ["echo_bell", "shield", "longbow"]):
		return
	await _shows(face + " before", "")
	var uid: int = lib.uid_of("shield")
	main.pending_feed = {"uids": [uid], "kind": kind}
	## Straight call: the test helper would answer the Worm's next ask and feed it more.
	await pay.call(uid)
	main.pending_feed = {}
	await _shows(face, "shield")


## Beggar steals an Item when he enters and holds it. That is not a Discard: Echo Bell
## must not copy it.
func _steal_case() -> void:
	if not _stage("beggar", ["echo_bell", "shield", "longbow"]):
		return
	main.set_meta("qa_beggar_uid", lib.uid_of("shield"))
	main._refresh()
	await lib.settle()
	if lib.uid_of("shield") >= 0:
		_bad("beggar", "Beggar should be holding the Shield")
		return
	await _shows("beggar steal is not a Discard", "")


func _stage(face: String, hand: Array) -> bool:
	main.last_discarded_item = {}
	main.last_item_copy = {}
	if not lib.stage([face, "golem", "wizard", "golem", "wizard", "golem"], face, hand):
		_bad(face, "could not stage")
		return false
	main._refresh()
	return true


func _shows(label: String, want: String) -> void:
	for i in 6:
		await process_frame
	var got: String = str(main.last_discarded_item.get("card_id", ""))
	if got != want:
		_bad(label, "Echo should copy '%s', copies '%s'" % [want, got])
		return
	var echo_uid: int = lib.uid_of("echo_bell")
	var card: Control = null
	for c in main._hotbar_all_cards():
		if int(c.uid) == echo_uid:
			card = c
	if card == null:
		_bad(label, "Echo Bell card is not in the hand")
		return
	var icon: String = ""
	if card._icon != null and card._icon.texture != null:
		icon = card._icon.texture.resource_path.get_file().get_basename()
	var want_icon: String = "echo_bell" if want == "" else want
	if icon != want_icon:
		_bad(label, "Echo Bell shows '%s', should show '%s'" % [icon, want_icon])
		return
	var can: bool = bool(main._item_view(main._find_item(echo_uid)).get("can_use", false))
	if can != (want != ""):
		_bad(label, "Echo Bell playable=%s" % can)
		return
	print("  ok  %s" % label)


func _bad(label: String, why: String) -> void:
	print("  FAIL %s: %s" % [label, why])
	failed = true
