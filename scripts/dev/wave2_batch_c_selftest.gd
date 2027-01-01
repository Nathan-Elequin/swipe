extends SceneTree
## Wave 2 Batch C regression checks (data + source contracts).
## Run: godot --headless --path . --script res://scripts/dev/wave2_batch_c_selftest.gd
## Prints WAVE2_BATCH_C_OK or WAVE2_BATCH_C_FAIL.

const CAT_PATH := "res://data/catalog.json"
const MAIN_PATH := "res://scripts/main.gd"


func _init() -> void:
	var failed := false
	var cat: Dictionary = _load_json(CAT_PATH)
	var main_src: String = _load_text(MAIN_PATH)

	failed = _check(failed, "flare_gun_in_catalog", not _item(cat, "flare_gun").is_empty()) or failed
	failed = _check(failed, "ball_and_chain_removed", _item(cat, "ball_and_chain").is_empty()) or failed
	var fg: Dictionary = _item(cat, "flare_gun")
	if not fg.is_empty():
		failed = _check(failed, "flare_gun_tier_2", int(fg.get("tier", 0)) == 2) or failed
		failed = _check(failed, "flare_gun_ability_any", str(fg.get("ability", "")).find("any monster") >= 0 or str(fg.get("ability", "")).find("Any monster") >= 0 or str(fg.get("ability", "")).to_lower().find("any monster") >= 0) or failed
		failed = _check(failed, "flare_gun_draw_text", str(fg.get("ability", "")).find("Draw") >= 0) or failed
	failed = _check(failed, "main_ops_flare_gun", main_src.find('"flare_gun": {"kind": "chain_flee"}') >= 0) or failed
	failed = _check(failed, "main_no_ball_and_chain_ops", main_src.find('"ball_and_chain": {"kind": "chain_flee"}') < 0) or failed

	var pot: Dictionary = _item(cat, "healing_potion")
	failed = _check(failed, "revival_heal_4_ability", str(pot.get("ability", "")).find("Heal 4") >= 0) or failed
	failed = _check(failed, "potion_hp_const_4", _load_text("res://scripts/next_spin.gd").find("POTION_HP := 4") >= 0) or failed

	var sm: Dictionary = _item(cat, "scary_mask")
	failed = _check(failed, "scary_mask_ability", str(sm.get("ability", "")).find("Flee, Lose 1 HP, and Keep.") >= 0) or failed
	failed = _check(failed, "scary_mask_lethal_gate", main_src.find("not _scary_mask_lethal()") >= 0) or failed

	var bf: Dictionary = _item(cat, "blight_flight")
	failed = _check(failed, "blight_6", str(bf.get("ability", "")).find("6 Poison") >= 0 or str(bf.get("ability", "")).find("Apply 6") >= 0) or failed
	failed = _check(failed, "blight_ops_n6", main_src.find('"blight_flight": {"kind": "blight_flight", "n": 6}') >= 0) or failed
	failed = _check(failed, "blight_decrement_2", main_src.find("blight_n - 2") >= 0) or failed

	var cs: Dictionary = _item(cat, "cursed_scroll")
	failed = _check(failed, "cursed_on_item_use_text", str(cs.get("ability", "")).to_lower().find("use an item") >= 0 or str(cs.get("ability", "")).find("each time you use") >= 0) or failed
	failed = _check(failed, "cursed_hook_commit", main_src.find("_apply_cursed_scrolls_on_item_use") >= 0) or failed
	failed = _check(failed, "cursed_snap_use_start", main_src.find("func _snapshot_cursed_scrolls_for_use") >= 0) or failed
	failed = _check(failed, "cursed_not_on_spin_call", main_src.find("await _apply_cursed_scrolls()") < 0) or failed

	var cod: Dictionary = _monster(cat, "cloud_of_daggers")
	var cod_hp: int = _hp_base(cod)
	failed = _check(failed, "cloud_of_daggers_hp_9", cod_hp == 9) or failed

	var sp: Dictionary = _monster(cat, "shadow_puppet")
	failed = _check(failed, "shadow_puppet_pool_5", int(sp.get("pool", -1)) == 5) or failed

	var mouse: Dictionary = _monster(cat, "mouse")
	failed = _check(failed, "mouse_atk_1", _atk_base(mouse) == 1) or failed
	failed = _check(failed, "mouse_hp_1", _hp_base(mouse) == 1) or failed
	failed = _check(failed, "mouse_scurry_name", str(mouse.get("call_name", "")) == "Scurry") or failed
	failed = _check(failed, "mouse_scurry_attack_text", str(mouse.get("ability", "")).to_lower().find("attack you") >= 0) or failed
	failed = _check(failed, "mouse_scurry_uses_player_take", main_src.find("_player_take_atk(mouse_atk") >= 0) or failed

	var boot: Dictionary = _item(cat, "da_boot")
	failed = _check(failed, "boot_brevity", str(boot.get("ability", "")).find("not equal") < 0) or failed

	var bola: Dictionary = _item(cat, "bola")
	failed = _check(failed, "bola_atk_color", str(bola.get("card_color", "")) == "atk") or failed

	var mute: Dictionary = _item(cat, "mute_stone")
	failed = _check(failed, "chaos_stone_tier_1", int(mute.get("tier", 0)) == 1) or failed

	## Boulder now waits until every other On Spin has finished, not only Poison + Hex.
	failed = _check(failed, "boulder_after_hex", main_src.find("The Boulder waits until") >= 0) or failed
	failed = _check(failed, "boulder_defer_flag", main_src.find("boulder_defer") >= 0) or failed
	failed = _check(failed, "damsel_includes_self_atk", main_src.find("Damsel's own Attack + left neighbor") >= 0) or failed
	failed = _check(failed, "tabled_backlog", FileAccess.file_exists("res://playtest/TABLED_BACKLOG.md")) or failed

	## Forced-discard contract: hand limit helpers still present.
	failed = _check(failed, "cap_discard_helper", main_src.find("func _cap_discard_open") >= 0) or failed
	failed = _check(failed, "hand_limit_10", main_src.find("Always 10") >= 0 or main_src.find("HAND_LIMIT") >= 0) or failed

	if failed:
		print("WAVE2_BATCH_C_FAIL")
		quit(1)
	else:
		print("WAVE2_BATCH_C_OK")
		quit(0)


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", label)
		return failed
	print("  FAIL ", label)
	return true


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var data: Variant = JSON.parse_string(f.get_as_text())
	return data if typeof(data) == TYPE_DICTIONARY else {}


func _load_text(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text()


func _item(cat: Dictionary, id: String) -> Dictionary:
	for c in cat.get("items", []):
		if typeof(c) == TYPE_DICTIONARY and str(c.get("id", "")) == id:
			return c
	return {}


func _monster(cat: Dictionary, id: String) -> Dictionary:
	for c in cat.get("monsters", []):
		if typeof(c) == TYPE_DICTIONARY and str(c.get("id", "")) == id:
			return c
	return {}


func _hp_base(card: Dictionary) -> int:
	if card.get("hp_base") != null and str(card.get("hp_base", "")).strip_edges() != "":
		return int(card.get("hp_base", 0))
	var h: Variant = card.get("hp", {})
	if typeof(h) == TYPE_DICTIONARY and (h as Dictionary).has("base"):
		return int((h as Dictionary)["base"])
	return 0


func _atk_base(card: Dictionary) -> int:
	if card.get("atk_base") != null and str(card.get("atk_base", "")).strip_edges() != "":
		return int(card.get("atk_base", 0))
	var a: Variant = card.get("atk", {})
	if typeof(a) == TYPE_DICTIONARY and (a as Dictionary).has("base"):
		return int((a as Dictionary)["base"])
	return 0
