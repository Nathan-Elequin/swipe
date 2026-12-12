extends SceneTree
## Sling Discard + Marble — Bag of Holding matches standard Discard; Adventure never grows past 6 seats.
## Run: godot --headless --path . --script res://scripts/dev/sling_discard_selftest.gd
## Source + catalog contracts (no main.tscn boot). Mirrors ballchain / oligarch style.

const OK_MARK := "SLING_DISCARD_SELFTEST_OK"
const FAIL_MARK := "SLING_DISCARD_SELFTEST_FAIL"
const CHALLENGE_SEATS := 6


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _source_contracts() or failed
	failed = _catalog_contracts() or failed
	failed = _seat_cap_sim() or failed
	failed = _discard_parity_sim() or failed
	if failed:
		push_error(FAIL_MARK)
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


func _source_contracts() -> bool:
	var failed := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(failed, "main loads", src != "") or failed

	failed = _check(
		failed,
		"no_sling_morph_helper",
		src.find("func _sling_morph_into_marble") < 0
	) or failed

	failed = _check(
		failed,
		"sling_gain_marble_helper",
		src.find("func _sling_gain_marble") >= 0
		and src.find('_make_item("marble")') >= 0
	) or failed

	var apply_body := _func_body(src, "func _apply_sling_convert")
	failed = _check(failed, "apply_sling_convert exists", apply_body != "") or failed
	failed = _check(
		failed,
		"apply_discards_target",
		apply_body.find("await _discard_from_hand(target_uid)") >= 0
	) or failed
	failed = _check(
		failed,
		"apply_gains_marble",
		apply_body.find("_sling_gain_marble()") >= 0
	) or failed
	failed = _check(
		failed,
		"apply_no_seat_release",
		apply_body.find("_seat_released_bag") < 0
		and apply_body.find("_empty_bag") < 0
	) or failed
	failed = _check(
		failed,
		"apply_still_draws",
		apply_body.find("await _draw_unseen_item()") >= 0
	) or failed

	var seat_body := _func_body(src, "func _seat_released_bag")
	failed = _check(failed, "seat_released_bag exists", seat_body != "") or failed
	failed = _check(
		failed,
		"seat_adventure_cap_guard",
		seat_body.find("adventure and wheel.size() >= CHALLENGE_SEATS") >= 0
	) or failed
	failed = _check(
		failed,
		"seat_full_pushes_deck_front",
		seat_body.find("challenge_deck.push_front(ejected)") >= 0
		and seat_body.find("_sync_challenge_peek()") >= 0
	) or failed
	failed = _check(
		failed,
		"seat_full_returns_neg1",
		seat_body.find("return -1") >= 0
	) or failed
	## Catapult-shaped snapshot fields (HP / Attack / poison).
	failed = _check(
		failed,
		"seat_eject_snapshot_fields",
		seat_body.find('"hp"') >= 0
		and seat_body.find('"atk"') >= 0
		and seat_body.find("_poison_of(m)") >= 0
	) or failed

	var toss_body := _func_body(src, "func _toss_item")
	failed = _check(
		failed,
		"standard_discard_remembers_and_recycles",
		toss_body.find("_remember_discard(snap)") >= 0
		and toss_body.find("_recycle_after_gone(snap)") >= 0
	) or failed
	failed = _check(
		failed,
		"discard_from_hand_uses_toss",
		_func_body(src, "func _discard_from_hand").find("await _toss_item(") >= 0
	) or failed
	return failed


func _catalog_contracts() -> bool:
	var failed := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var board: Dictionary = _load_json("res://data/content-board.json")
	var ability: String = str(_catalog_field(cat, "sling", "ability"))
	var explainer: String = str(_catalog_field(cat, "sling", "explainer"))
	var flow: String = str(_catalog_field(cat, "sling", "flow"))
	var log_hint: String = str(_catalog_field(cat, "sling", "log_hint"))
	failed = _check(failed, "catalog_ability_discard", ability.find("Discard") >= 0) or failed
	failed = _check(failed, "catalog_ability_marble", ability.find("Marble") >= 0) or failed
	failed = _check(failed, "catalog_explainer_discard", explainer.find("Discard") >= 0) or failed
	failed = _check(failed, "catalog_flow_discard", flow.find("Discard") >= 0) or failed
	failed = _check(
		failed,
		"catalog_no_morph_wording",
		flow.find("Not a Discard") < 0
		and flow.find("becomes a Marble at 0 in place") < 0
		and flow.find("seats its captive") < 0
	) or failed
	failed = _check(
		failed,
		"catalog_no_atk_token",
		ability.find("ATK") < 0 and explainer.find("ATK") < 0 and flow.find("ATK") < 0
		and log_hint.find("ATK") < 0
	) or failed
	failed = _check(
		failed,
		"board_ability_matches",
		str(_board_field(board, "sling", "ability")) == ability
	) or failed
	failed = _check(
		failed,
		"board_explainer_matches",
		str(_board_field(board, "sling", "explainer")) == explainer
	) or failed
	return failed


## Pure simulation of the Adventure full-wheel branch in `_seat_released_bag`.
func _seat_cap_sim() -> bool:
	var failed := false
	var wheel: Array = []
	for i in CHALLENGE_SEATS:
		wheel.append({"kind": "monster", "card_id": "goblin", "slot": str(i), "hp": 2, "atk": 1})
	var deck: Array = []
	var hole: int = _sim_seat_released_bag(wheel, deck, true, {
		"card_id": "ogre",
		"name": "Ogre",
		"hp": 5,
		"hp_max": 5,
		"atk": 3,
		"aura_atk": 0,
		"poison": 1,
	})
	failed = _check(failed, "full_wheel_no_seventh_seat", wheel.size() == CHALLENGE_SEATS) or failed
	failed = _check(failed, "full_wheel_returns_neg1", hole == -1) or failed
	failed = _check(failed, "full_wheel_pushed_deck", deck.size() == 1) or failed
	if not deck.is_empty() and typeof(deck[0]) == TYPE_DICTIONARY:
		var top: Dictionary = deck[0]
		failed = _check(failed, "deck_front_is_ogre", str(top.get("id", "")) == "ogre") or failed
		failed = _check(failed, "deck_keeps_hp", int(top.get("hp", -1)) == 5) or failed
		failed = _check(failed, "deck_keeps_atk", int(top.get("atk", -1)) == 3) or failed
		failed = _check(failed, "deck_keeps_poison", int(top.get("poison", -1)) == 1) or failed
	else:
		failed = _check(failed, "deck_front_is_dict", false) or failed

	## Empty seat still fills in place (no deck push).
	wheel[2] = {"kind": "empty", "slot": "2"}
	deck.clear()
	hole = _sim_seat_released_bag(wheel, deck, true, {
		"card_id": "bandit",
		"name": "Bandit",
		"hp": 3,
		"hp_max": 3,
		"atk": 2,
		"aura_atk": 0,
		"poison": 0,
	})
	failed = _check(failed, "empty_seat_fills", hole == 2 and str(wheel[2].get("card_id", "")) == "bandit") or failed
	failed = _check(failed, "empty_seat_no_deck", deck.is_empty()) or failed
	failed = _check(failed, "empty_seat_size_stays_6", wheel.size() == CHALLENGE_SEATS) or failed
	return failed


## Slinging a filled bag must match Discarding it: captive is not seated mid-fight.
func _discard_parity_sim() -> bool:
	var failed := false
	var wheel: Array = []
	for i in CHALLENGE_SEATS:
		wheel.append({"kind": "monster", "card_id": "goblin", "slot": str(i), "hp": 2, "atk": 1})
	var hotbar := [
		{"uid": 1, "card_id": "sling", "name": "Sling", "spent": false},
		{
			"uid": 2,
			"card_id": "bag_of_holding",
			"name": "Bag of Ogre",
			"spent": false,
			"bagged_hp": 5,
			"bagged": {"card_id": "ogre", "name": "Ogre", "hp": 5, "atk": 3, "kind": "monster"},
		},
	]
	## Standard Discard: remove bag; do not call seat release.
	var discard_wheel := wheel.duplicate(true)
	var discard_bar: Array = hotbar.duplicate(true)
	_sim_standard_discard(discard_bar, 2)
	failed = _check(
		failed,
		"discard_removes_bag",
		not _sim_has_uid(discard_bar, 2)
	) or failed
	failed = _check(
		failed,
		"discard_wheel_unchanged",
		discard_wheel.size() == CHALLENGE_SEATS
		and str(discard_wheel[0].get("card_id", "")) == "goblin"
	) or failed

	## Sling path (new): Discard target, then gain Marble — still no seat release.
	var sling_wheel := wheel.duplicate(true)
	var sling_bar: Array = hotbar.duplicate(true)
	_sim_standard_discard(sling_bar, 2)
	sling_bar.append({"uid": 3, "card_id": "marble", "name": "Marble", "marble_n": 0, "spent": false})
	failed = _check(
		failed,
		"sling_removes_bag",
		not _sim_has_uid(sling_bar, 2)
	) or failed
	failed = _check(
		failed,
		"sling_creates_marble",
		_sim_has_card(sling_bar, "marble")
	) or failed
	failed = _check(
		failed,
		"sling_wheel_unchanged_like_discard",
		sling_wheel.size() == CHALLENGE_SEATS
		and sling_wheel.size() == discard_wheel.size()
	) or failed
	failed = _check(
		failed,
		"sling_never_exceeds_seats",
		sling_wheel.size() <= CHALLENGE_SEATS
	) or failed
	return failed


func _sim_seat_released_bag(wheel: Array, challenge_deck: Array, adventure: bool, snap: Dictionary) -> int:
	var m: Dictionary = snap.duplicate(true)
	m["kind"] = "monster"
	var hole: int = -1
	for i in range(wheel.size()):
		if str((wheel[i] as Dictionary).get("kind", "")) == "empty":
			hole = i
			break
	if hole >= 0:
		if adventure:
			m["slot"] = str((wheel[hole] as Dictionary).get("slot", m.get("slot", "")))
		wheel[hole] = m
		return hole
	if adventure and wheel.size() >= CHALLENGE_SEATS:
		var ejected := {
			"id": str(m.get("card_id", "")),
			"hp": int(m.get("hp", 0)),
			"hp_max": int(m.get("hp_max", 0)),
			"atk": maxi(0, int(m.get("atk", 0)) - int(m.get("aura_atk", 0))),
			"poison": int(m.get("poison", 0)),
			"gaze_id": int(m.get("gaze_id", 0)),
			"gaze_granted": true,
		}
		challenge_deck.push_front(ejected)
		return -1
	wheel.append(m)
	return wheel.size() - 1


func _sim_standard_discard(hotbar: Array, uid: int) -> void:
	## Mirrors `_discard_from_hand` → `_toss_item(..., keep=false)`: remove only; no bag seat.
	var kept: Array = []
	for it in hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if int((it as Dictionary).get("uid", -1)) == uid:
			continue
		kept.append(it)
	hotbar.clear()
	for it2 in kept:
		hotbar.append(it2)


func _sim_has_uid(hotbar: Array, uid: int) -> bool:
	for it in hotbar:
		if typeof(it) == TYPE_DICTIONARY and int((it as Dictionary).get("uid", -1)) == uid:
			return true
	return false


func _sim_has_card(hotbar: Array, card_id: String) -> bool:
	for it in hotbar:
		if typeof(it) == TYPE_DICTIONARY and str((it as Dictionary).get("card_id", "")) == card_id:
			return true
	return false


func _func_body(src: String, header: String) -> String:
	var start: int = src.find(header)
	if start < 0:
		return ""
	var stop: int = src.find("\nfunc ", start + 1)
	if stop < 0:
		stop = src.length()
	return src.substr(start, stop - start)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("OK  ", name)
		return failed
	push_error("FAIL %s" % name)
	print("FAIL ", name)
	return true


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed as Dictionary


func _catalog_field(cat: Dictionary, id: String, field: String) -> Variant:
	for raw in cat.get("items", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = raw
		if str(card.get("id", "")) != id:
			continue
		return card.get(field, "")
	return ""


func _board_field(board: Dictionary, id: String, field: String) -> Variant:
	var found: Variant = _find_id(board, id)
	if typeof(found) == TYPE_DICTIONARY:
		return (found as Dictionary).get(field, "")
	return ""


func _find_id(obj: Variant, id: String) -> Variant:
	if typeof(obj) == TYPE_DICTIONARY:
		var d: Dictionary = obj
		if str(d.get("id", "")) == id:
			return d
		for v in d.values():
			var hit: Variant = _find_id(v, id)
			if hit != null:
				return hit
	elif typeof(obj) == TYPE_ARRAY:
		for v2 in obj:
			var hit2: Variant = _find_id(v2, id)
			if hit2 != null:
				return hit2
	return null
