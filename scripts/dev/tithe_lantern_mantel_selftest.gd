extends SceneTree
## SPI-14 PR2: mantel lantern presentation + unlock beat wiring.
## Run: godot --headless --path . --script res://scripts/dev/tithe_lantern_mantel_selftest.gd
## Expect: TITHE_LANTERN_MANTEL_OK

const OK_MARK := "TITHE_LANTERN_MANTEL_OK"
const FAIL_MARK := "TITHE_LANTERN_MANTEL_FAIL"
const SHELL := preload("res://scripts/campaign_shell.gd")
const MANTEL_SCRIPT := preload("res://scripts/cabin/tithe_mantel.gd")
const PEG_SCRIPT := preload("res://scripts/cabin/tithe_pegboard.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _mantel_always_present_and_sized() or failed
	failed = _lantern_appears_when_owned() or failed
	failed = _mantel_click_toggles_lit() or failed
	failed = _ceremony_pan_point_copy() or failed
	failed = _grant_rules_still_verdant_six() or failed
	failed = _tip_smoke_wired() or failed
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _mantel_always_present_and_sized() -> bool:
	var failed := false
	var host := _FakeCabin.new()
	root.add_child(host)
	var mantel = MANTEL_SCRIPT.new()
	mantel.setup(host)
	host.add_child(mantel)
	failed = _check(failed, "mantel.node.name", str(mantel.name) == "TitheMantel") or failed
	failed = _check(failed, "mantel.visible.empty", mantel.visible) or failed
	var shelf = mantel.get_node_or_null("MantelShelf")
	failed = _check(failed, "mantel.shelf.always", shelf != null and shelf.visible) or failed
	failed = _check(failed, "mantel.larger.than.pegs", mantel.is_larger_than_peg_icons()) or failed
	failed = _check(
		failed,
		"mantel.native.gt.2x18",
		mantel.lantern_native_size() > mantel.peg_icon_native_size() * 2.0
	) or failed
	## Pegboard still exists as hooks, but does not show the lantern icon.
	var peg = PEG_SCRIPT.new()
	peg.setup(host)
	host.add_child(peg)
	peg.refresh()
	var peg0 = peg.get_node_or_null("PegSlot_0/Item")
	failed = _check(failed, "pegboard.no.lantern.icon", peg0 == null or not peg0.visible) or failed
	failed = _check(
		failed,
		"mantel.png",
		ResourceLoader.exists("res://assets/ui/cabin/tithe_lantern_mantel.png")
	) or failed
	failed = _check(
		failed,
		"mantel.flicker.png",
		ResourceLoader.exists("res://assets/ui/cabin/tithe_lantern_mantel_flicker.png")
	) or failed
	var mantel_src := FileAccess.get_file_as_string("res://scripts/cabin/tithe_mantel.gd")
	failed = _check(failed, "mantel.uses.final.art", mantel_src.find("tithe_lantern_mantel.png") >= 0) or failed
	failed = _check(failed, "mantel.no.placeholder.path", mantel_src.find("tithe_lantern_mantel_placeholder.png") < 0) or failed
	mantel.queue_free()
	peg.queue_free()
	host.queue_free()
	return failed


func _lantern_appears_when_owned() -> bool:
	var failed := false
	var host := _FakeCabin.new()
	root.add_child(host)
	SHELL.complete_tithe_ceremony(host.state)
	var mantel = MANTEL_SCRIPT.new()
	mantel.setup(host)
	host.add_child(mantel)
	mantel.refresh()
	failed = _check(failed, "owned.lantern.visible", mantel.lantern_visible_now()) or failed
	var hit: Control = mantel.lantern_hit()
	failed = _check(failed, "owned.lantern.hit", hit != null) or failed
	if hit != null:
		failed = _check(
			failed,
			"owned.lantern.clickable.size",
			hit.size.x >= mantel.lantern_native_size() * 4.0 * 0.9
		) or failed
	## Unowned again → shelf remains, lantern hides.
	host.state["tithe_lantern_owned"] = false
	mantel.refresh()
	failed = _check(failed, "unowned.lantern.hidden", not mantel.lantern_visible_now()) or failed
	failed = _check(failed, "unowned.shelf.still", mantel.visible) or failed
	mantel.queue_free()
	host.queue_free()
	return failed


func _ceremony_pan_point_copy() -> bool:
	var failed := false
	var home := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	failed = _check(failed, "cabin.ensure.mantel", home.find("_ensure_tithe_mantel") >= 0) or failed
	failed = _check(failed, "cabin.refresh.mantel", home.find("_refresh_tithe_mantel") >= 0) or failed
	failed = _check(failed, "ceremony.pan.main", home.find('await pan_to("main")') >= 0) or failed
	failed = _check(failed, "ceremony.pointer", home.find("show_nib_pointer_at") >= 0 and home.find("_tithe_mantel_hit") >= 0) or failed
	failed = _check(failed, "ceremony.complete.before.talk", home.find("complete_tithe_ceremony") >= 0) or failed
	## Keys 1–3 are the live unlock beat; key 4 kept in copy.
	failed = _check(failed, "ceremony.key1", home.find('"nib.cabin.tithe.1"') >= 0) or failed
	failed = _check(failed, "ceremony.key2", home.find('"nib.cabin.tithe.2"') >= 0) or failed
	failed = _check(failed, "ceremony.key3", home.find('"nib.cabin.tithe.3"') >= 0) or failed
	failed = _check(failed, "ceremony.key4", home.find('"nib.cabin.tithe.4"') >= 0) or failed
	failed = _check(failed, "ceremony.splash.hook", home.find("TITHE_CEREMONY_SPLASH") >= 0) or failed
	failed = _check(failed, "cabin.mantel.signal", home.find("mantel_activated") >= 0) or failed
	failed = _check(failed, "cabin.mantel.write", home.find("_on_tithe_mantel_activated") >= 0) or failed
	var copy: Dictionary = SHELL.read_json("res://data/player-copy.json")
	var found := {}
	_collect_copy_keys(copy, found)
	for k in [
		"nib.cabin.tithe.1",
		"nib.cabin.tithe.2",
		"nib.cabin.tithe.3",
		"nib.cabin.tithe.4",
		"cabin.tithe.mantel",
	]:
		failed = _check(failed, "copy.%s" % k, found.has(k)) or failed
	## Nathan's wording (light polish ok) — spot-check anchors.
	var t1 := _copy_text(copy, "nib.cabin.tithe.1")
	## Line 2 is told in six short lines (2, 2b to 2f); the anchors may sit in any of them.
	var t2 := ""
	for k2 in ["nib.cabin.tithe.2", "nib.cabin.tithe.2b", "nib.cabin.tithe.2c", "nib.cabin.tithe.2d", "nib.cabin.tithe.2e", "nib.cabin.tithe.2f"]:
		failed = _check(failed, "copy.%s" % k2, found.has(k2)) or failed
		failed = _check(failed, "ceremony.says.%s" % k2, home.find('"%s"' % k2) >= 0) or failed
		t2 += " " + _copy_text(copy, k2)
	var t3 := _copy_text(copy, "nib.cabin.tithe.3")
	failed = _check(failed, "copy.1.hey", t1.find("Hey, I found something for you") >= 0) or failed
	failed = _check(failed, "copy.2.luck", t2.find("source of his luck") >= 0) or failed
	failed = _check(failed, "copy.2.lantern.not.torch", t2.find("torch") < 0 and t2.find("lantern") >= 0) or failed
	failed = _check(failed, "copy.2.grumble", t2.find("Grumble") >= 0) or failed
	failed = _check(failed, "copy.2.bartleby", t2.find("Bartleby") >= 0) or failed
	failed = _check(failed, "copy.3.already.lit", t3.find("already lit the lantern") >= 0) or failed
	## No peg-toggle unlock language in the live ceremony fallbacks.
	var cer_fn: int = home.find("func _maybe_play_tithe_ceremony")
	var cer_chunk: String = home.substr(cer_fn, 3500) if cer_fn >= 0 else ""
	failed = _check(failed, "ceremony.no.pegs.line", cer_chunk.find("Take it from the pegs") < 0) or failed
	failed = _check(failed, "ceremony.mantel.script", ResourceLoader.exists("res://scripts/cabin/tithe_mantel.gd")) or failed
	return failed


func _mantel_click_toggles_lit() -> bool:
	var failed := false
	var host := _FakeCabin.new()
	root.add_child(host)
	SHELL.complete_tithe_ceremony(host.state)
	failed = _check(failed, "toggle.starts.lit", SHELL.tithe_loadout_lit(host.state)) or failed
	var mantel = MANTEL_SCRIPT.new()
	mantel.setup(host)
	host.add_child(mantel)
	mantel.refresh()
	var lantern: TextureRect = mantel.get_node_or_null("MantelShelf/MantelLantern") as TextureRect
	failed = _check(failed, "toggle.lit.white", lantern != null and lantern.modulate.is_equal_approx(Color.WHITE)) or failed
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	mantel._on_lantern_input(click)
	failed = _check(failed, "toggle.click.dims", not SHELL.tithe_loadout_lit(host.state)) or failed
	failed = _check(failed, "toggle.dim.modulate", lantern != null and lantern.modulate.r < 0.9) or failed
	mantel._on_lantern_input(click)
	failed = _check(failed, "toggle.click.relit", SHELL.tithe_loadout_lit(host.state)) or failed
	var mantel_src := FileAccess.get_file_as_string("res://scripts/cabin/tithe_mantel.gd")
	failed = _check(failed, "toggle.uses.shell", mantel_src.find("set_tithe_loadout_lit") >= 0) or failed
	failed = _check(failed, "hover.on.key", mantel_src.find("cabin.tithe.mantel.on") >= 0) or failed
	failed = _check(failed, "hover.off.key", mantel_src.find("cabin.tithe.mantel.off") >= 0) or failed
	mantel.queue_free()
	host.queue_free()
	return failed


func _grant_rules_still_verdant_six() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	var st: Dictionary = SHELL.fresh_state()
	SHELL.complete_tithe_ceremony(st)
	SHELL.begin_run(st, 0, false, false)
	failed = _check(failed, "grant.verdant", SHELL.should_grant_tithe_lantern_on_start(st)) or failed
	SHELL.begin_run(st, 1, false, false)
	failed = _check(failed, "grant.crystal.false", not SHELL.should_grant_tithe_lantern_on_start(st)) or failed
	failed = _check(failed, "hand.six.with", SHELL.planned_opening_hand_size(rules, true) == 6) or failed
	failed = _check(failed, "hand.six.without", SHELL.planned_opening_hand_size(rules, false) == 6) or failed
	failed = _check(failed, "random.five.with.lantern", SHELL.opening_random_starter_count(rules, true) == 5) or failed
	## Pegboard system file still present (not rewritten away).
	var peg := FileAccess.get_file_as_string("res://scripts/cabin/tithe_pegboard.gd")
	failed = _check(failed, "pegboard.kept", peg.find("TithePegboard") >= 0 and peg.find("SLOT_N := 6") >= 0) or failed
	failed = _check(failed, "pegboard.toggle.helper", peg.find("set_tithe_loadout_lit") >= 0) or failed
	return failed


func _tip_smoke_wired() -> bool:
	var failed := false
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check(
		failed,
		"tip_smoke.mantel",
		smoke.find("tithe_lantern_mantel_selftest.gd") >= 0
		and smoke.find("TITHE_LANTERN_MANTEL") >= 0
	) or failed
	## Prior tokens stay wired.
	failed = _check(failed, "tip_smoke.grant", smoke.find("tithe_lantern_grant_selftest.gd") >= 0) or failed
	failed = _check(failed, "tip_smoke.lantern", smoke.find("tithe_lantern_selftest.gd") >= 0) or failed
	failed = _check(failed, "tip_smoke.ceremony", smoke.find("tithe_ceremony_selftest.gd") >= 0) or failed
	return failed


func _copy_text(copy: Dictionary, key: String) -> String:
	for row in copy.get("rows", []):
		if str(row.get("key", "")) == key:
			return str(row.get("text", ""))
	return ""


func _collect_copy_keys(node: Variant, out: Dictionary) -> void:
	if typeof(node) == TYPE_DICTIONARY:
		var d: Dictionary = node
		if d.has("key") and typeof(d.get("text", null)) != TYPE_NIL:
			out[str(d.get("key", ""))] = true
		for k in d.keys():
			_collect_copy_keys(d[k], out)
	elif typeof(node) == TYPE_ARRAY:
		for item in node:
			_collect_copy_keys(item, out)


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("TITHE_LANTERN_MANTEL_PASS %s" % label)
		return failed
	push_error("TITHE_LANTERN_MANTEL_FAIL %s" % label)
	print("TITHE_LANTERN_MANTEL_FAIL %s" % label)
	return true


class _FakeCabin extends Node:
	var state: Dictionary = SHELL.fresh_state()
	var tex_by_item: Dictionary = {}
	var _campaign_shell = null

	func _campaign_shell_live_state() -> Dictionary:
		return state

	func show_hover_tag(_key: String, _hit: Control, _vars: Dictionary = {}, _fallback: String = "") -> void:
		pass

	func hide_hover_tag() -> void:
		pass
