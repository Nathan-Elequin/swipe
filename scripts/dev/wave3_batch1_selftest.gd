extends SceneTree
## Wave 3 Batch 1 (Nathan, 2026-12-26): combat HUD, tooltips and Pick-2.
##  1. No "Next Spin" strip on the fight screen.
##  2. No tinted highlight box behind any keyword; icons and pills stay.
##  3. "Cursed Scroll" is logged as a name, not as a curse; a real curse still is.
##  4. A long-hover keyword card is gone within a second of the pointer leaving.
##  5. The two picks fill the lane between the wheel and the right edge.
##  6. No tooltip covers the card it explains (mouse, and a number key on a pick).
##  7. A mouse-hover tooltip goes the moment the mouse leaves its card.
##  8. The gold blink plays only at the end of a long keyword hover, three times as fast.
## Run: godot --headless --path . --script res://scripts/dev/wave3_batch1_selftest.gd
## Expect: WAVE3_BATCH1_OK
const LIB := preload("res://scripts/dev/every_card_lib.gd")
const POINTER := preload("res://scripts/keys/key_pointer.gd")
const UX := preload("res://scripts/ux_style.gd")
const KEYWORD_TIP := preload("res://scripts/keyword_tip.gd")
const KEYWORD_STACK := preload("res://scripts/keyword_stack.gd")
const CLAMP := preload("res://scripts/ui/tooltip_clamp.gd")
const VIEW := Vector2(1680.0, 1040.0)
## Somewhere with nothing under it.
const NOWHERE := Vector2(1560.0, 640.0)

var lib
var main
var fails: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("WAVE3_BATCH1_FAIL")
		quit(1)
		return
	main = lib.main
	await _stage()
	await _check_next_spin()
	await _check_log()
	_check_paint()
	await _check_hand_tooltips()
	await _check_pick2()
	await _check_long_hover()
	_check_keep_off()
	if fails.is_empty():
		print("WAVE3_BATCH1_OK")
	else:
		print("WAVE3_BATCH1_FAIL %d: %s" % [fails.size(), " | ".join(fails)])
	## Skips the known slow crash on quit.
	OS.kill(OS.get_process_id())
	quit(0 if fails.is_empty() else 1)


func _check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok   ", what)
	else:
		fails.append(what + ((" (" + detail + ")") if detail != "" else ""))
		print("  FAIL ", what, ((" — " + detail) if detail != "" else ""))


func _stage() -> void:
	main._playtest_middle()
	await _frames(20)
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	if main.campaign_map != null:
		main.campaign_map.hide_map()
	main._playtest_boot = false
	paused = false
	await lib.stage(
		["berserker", "dire_wolf", "sandbag", "fairy", "bodyguard", "harpy"], "berserker",
		["marble", "marble", "medallion", "flying_saucer", "poison_flask", "cursed_scroll", "cursed_scroll", "victory_flask"])
	Engine.time_scale = 1.0
	main.in_delve = true
	main.hp = 3
	main.moves_left = 4
	if not main._log_open:
		main._toggle_log()
	main._refresh()
	await _frames(30)


## --- 1. No Next Spin strip ---

func _check_next_spin() -> void:
	## A Cursed Scroll in hand is exactly what used to raise the strip.
	main.player_poison = 2
	main._sync_next_spin()
	main._refresh()
	await _frames(20)
	_check("1 no Next Spin strip is made", main.next_spin_strip == null)
	_check("1 no Next Spin strip node on the fight screen", root.find_child("NextSpinStrip", true, false) == null)
	_check("1 the strip's script is gone", not ResourceLoader.exists("res://scripts/ui/next_spin_strip.gd"))
	var said: String = _visible_text_starting("next spin:")
	_check("1 nothing on screen reads 'Next Spin: ...'", said == "", said)
	main.player_poison = 0
	main._refresh()


func _visible_text_starting(lead: String) -> String:
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is Control) or not (n as Control).is_visible_in_tree():
			continue
		var t: String = ""
		if n is RichTextLabel:
			t = (n as RichTextLabel).get_parsed_text()
		elif n is Label or n is Button:
			t = str(n.get("text"))
		elif n.get("text") is String:
			t = str(n.get("text"))
		if t.strip_edges().to_lower().begins_with(lead):
			return "%s: %s" % [n.get_path(), t]
	return ""


## --- 3. Cursed Scroll in the log (and 2 for the log) ---

func _check_log() -> void:
	var lg = main.log_label
	var scroll: String = str(lg._paint("Cursed Scroll"))
	_check("3 'Cursed Scroll' is logged as a plain name", scroll == "Cursed Scroll", scroll)
	var used: String = str(lg._paint("Used Cursed Scroll"))
	_check("3 no curse paint inside 'Used Cursed Scroll'", used.find("kw:curse") < 0 and used.find("kw_curse") < 0 and used.find("[img") < 0 and used.find("[color") < 0, used)
	var flask: String = str(lg._paint("Poison Flask"))
	_check("3 the same rule for any name ('Poison Flask' is not Poison)", flask == "Poison Flask", flask)
	## A real curse keeps its keyword paint: the word itself, and a curse that is a keyword.
	var plain_curse: String = str(lg._paint("You are Cursed"))
	_check("3 the word Cursed alone is still painted as the keyword", plain_curse != "You are Cursed" and plain_curse.find("[color") >= 0, plain_curse)
	var toll: String = str(lg._paint("Toll"))
	_check("3 a real curse (Toll) is still painted", toll != "Toll" and toll.find("[color") >= 0, toll)
	var poison: String = str(lg._paint("Poison 2"))
	_check("3 a real keyword (Poison) is still painted", poison.find("[color") >= 0, poison)
	_check("2 log keyword paint has no highlight box", (used + plain_curse + toll + poison).find("[bgcolor") < 0)
	_check("2 log keywords keep their icons", (plain_curse + toll + poison).find("[img=") >= 0, plain_curse + toll + poison)
	## The same through the shared card painter.
	var card_line: String = UX.paint("Discard a Cursed Scroll to Heal 2")
	_check("3 card text: no curse paint inside 'Cursed Scroll'", card_line.find("kw:curse") < 0 and card_line.find("kw_curse") < 0, card_line)
	_check("3 card text still shows the name", card_line.find("Cursed Scroll") >= 0, card_line)
	## Live: use a Marble with an unused Cursed Scroll in hand. The Scroll takes 1 HP and
	## the log names it.
	await lib.act(func() -> void: await main._use_item(lib.uid_of("marble")))
	Engine.time_scale = 1.0
	await _frames(20)
	var rows: Array = _rtls_under(lg)
	var named: int = 0
	var cursed: int = 0
	for r in rows:
		var rtl: RichTextLabel = r
		if rtl.get_parsed_text().find("Cursed Scroll") < 0:
			continue
		named += 1
		if rtl.text.find("kw:curse") >= 0 or rtl.text.find("kw_curse") >= 0:
			cursed += 1
	var log_plain: String = str(lg.dump_plain()) if lg.has_method("dump_plain") else ""
	_check("3 the fight log names the Cursed Scroll", named > 0 or log_plain.find("Cursed Scroll") >= 0, "rows=%d" % rows.size())
	_check("3 no live log row paints it as a curse", cursed == 0, "rows=%d" % cursed)
	_check("2 the log still has its pills", _count_panels(lg) > 0)
	_scan_no_boxes("2 no highlight box in any text on the fight screen")


func _rtls_under(n: Node) -> Array:
	var out: Array = []
	var stack: Array = [n]
	while not stack.is_empty():
		var x: Node = stack.pop_back()
		for c in x.get_children():
			stack.append(c)
		if x is RichTextLabel:
			out.append(x)
	return out


func _count_panels(n: Node) -> int:
	var count: int = 0
	var stack: Array = [n]
	while not stack.is_empty():
		var x: Node = stack.pop_back()
		for c in x.get_children():
			stack.append(c)
		if x is PanelContainer and x != n:
			count += 1
	return count


func _scan_no_boxes(what: String) -> void:
	var bad: String = ""
	var icons: int = 0
	for r in _rtls_under(root):
		var rtl: RichTextLabel = r
		if rtl.text.find("[bgcolor") >= 0:
			bad = "%s: %s" % [rtl.get_path(), rtl.text.substr(0, 120)]
		if rtl.is_visible_in_tree() and rtl.text.find("[img=") >= 0:
			icons += 1
	_check(what, bad == "", bad)


## --- 2. The shared painter ---

func _check_paint() -> void:
	var line: String = UX.paint("Gain 2 Block and give a neighbor 4 Poison. On Spin, Attack.")
	_check("2 card paint has no highlight box", line.find("[bgcolor") < 0, line)
	_check("2 card paint keeps keyword icons", line.find("[img=") >= 0, line)
	_check("2 card paint keeps keyword colour", line.find("[color=") >= 0 and line.find("[b]") >= 0, line)
	_check("2 card paint keeps the keyword hover", line.find("[url=kw:poison") >= 0, line)
	for id in ["attack", "block", "spin", "keep", "defeated", "poison", "hp"]:
		var one: String = UX.chip_bbcode(id.capitalize(), id, UX.ALWAYS)
		_check("2 chip '%s' has no highlight box" % id, one.find("[bgcolor") < 0, one)
	var paper: String = UX.chip_bbcode("Poison", "poison", UX.ALWAYS, true)
	_check("2 chip on paper has no highlight box", paper.find("[bgcolor") < 0, paper)
	## Painting twice changes nothing (the box used to be what guarded this).
	_check("2 painting twice is the same as once", UX.paint(line) == line)


## --- 6, 7, 8 in the hand ---

func _hand_card(id: String) -> Control:
	for c in main._hotbar_all_cards():
		if c is Control and str(c.get("card_id")) == id and (c as Control).is_visible_in_tree():
			return c
	return null


func _check_hand_tooltips() -> void:
	var tried: int = 0
	for id in ["poison_flask", "flying_saucer", "medallion", "victory_flask", "cursed_scroll"]:
		var card: Control = _hand_card(id)
		if card == null:
			continue
		tried += 1
		await _mouse(card.get_global_rect().get_center())
		_check("7 %s: resting the mouse opens its pop-up" % id, main.fly_tip.visible and main._fly_card == card)
		## Normal hover: watch the whole wait for a gold blink. There must be none.
		var blinked: bool = false
		var t0: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 1300:
			await process_frame
			if _halo_showing():
				blinked = true
		var stack = main.fly_tip._kw_stack
		var own: Rect2 = card.get_global_rect()
		var plate: Rect2 = main._fly_tip_rect()
		var defs: Rect2 = stack.stack_rect()
		_check("6 %s: pop-up does not cover its own card (mouse)" % id, CLAMP.cover_area(plate, [own]) <= 0.0, "%s vs %s" % [plate, own])
		_check("6 %s: keyword cards do not cover its own card (mouse)" % id, CLAMP.cover_area(defs, [own]) <= 0.0, "%s vs %s" % [defs, own])
		_check("6 %s: tooltips stay on screen" % id, _inside(plate) and (defs.size.x < 1.0 or _inside(defs)), "%s %s" % [plate, defs])
		_check("8 %s: no gold blink on a normal hover" % id, not blinked)
		for tip in stack.cards():
			_check("8 %s: keyword card opened with no blink" % id, int(tip.get("aura_plays")) == 0)
		_scan_no_boxes("2 %s: no highlight box with the tooltip up" % id)
		## Leave with the mouse: gone at once.
		await _mouse(NOWHERE, 2)
		_check("7 %s: pop-up gone the moment the mouse leaves" % id, not main.fly_tip.visible or main._fly_card == null, "visible=%s" % main.fly_tip.visible)
		_check("7 %s: keyword cards gone the moment the mouse leaves" % id, not stack.is_showing())
		await _frames(4)
	_check("6 hand cards were hovered", tried >= 3, "tried=%d" % tried)
	## Leaving onto the pop-up itself no longer keeps it (mouse only).
	var again: Control = _hand_card("poison_flask")
	if again != null:
		await _mouse(again.get_global_rect().get_center())
		await _sleep(1.0)
		var on_plate: Vector2 = main._fly_tip_rect().get_center()
		var on_def: Rect2 = main.fly_tip._kw_stack.stack_rect()
		if on_def.size.x > 1.0 and not again.get_global_rect().has_point(on_def.get_center()):
			on_plate = on_def.get_center()
		if not again.get_global_rect().has_point(on_plate):
			await _mouse(on_plate, 3)
			_check("7 moving the mouse onto the tooltip still takes it away", main._fly_card == null and not main.fly_tip._kw_stack.is_showing())
		await _mouse(NOWHERE, 3)


func _halo_showing() -> bool:
	for n in root.find_children("TeachHalo", "", true, false):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree() and (n as CanvasItem).modulate.a > 0.01:
			return true
	return false


func _inside(r: Rect2) -> bool:
	return r.position.x >= -0.5 and r.position.y >= -0.5 and r.end.x <= VIEW.x + 0.5 and r.end.y <= VIEW.y + 0.5


## --- 5, 6, 7 on the two picks ---

func _pick_cards() -> Array:
	var out: Array = []
	for c in main.delve_draft_ui.draft_cards():
		if c is Control and "uid" in c:
			out.append(c)
	return out


func _check_pick2() -> void:
	var a: Dictionary = main._make_item("signpost")
	var b: Dictionary = main._make_item("da_boot")
	main._dismiss_inspect_for_pick2()
	main.delve_draft_ui.present("Loot", "", main._delve_draft_card(a), main._delve_draft_card(b), a, b)
	main.delve_draft_ui.set_reroll(true, "Reroll (1 left)", 1)
	main._layout_play_field()
	await _sleep(0.6)
	main._layout_play_field()
	await _frames(6)
	var cards: Array = _pick_cards()
	_check("5 two picks are on screen", cards.size() == 2)
	if cards.size() != 2:
		return
	var wheel: Rect2 = main.wheel_view.get_global_rect()
	var panel: Rect2 = main.delve_draft_ui.get_global_rect()
	var hand_top: float = main.hotbar_box.get_global_rect().position.y
	var deck_bottom: float = wheel.position.y
	if main.dungeon_deck_ui != null and main.dungeon_deck_ui.visible:
		deck_bottom = main.dungeon_deck_ui.get_global_rect().end.y
	var lane := Rect2(wheel.end.x, deck_bottom, VIEW.x - wheel.end.x, hand_top - deck_bottom)
	print("  lane ", lane, " panel ", panel, " scale ", main.delve_draft_ui.scale)
	_check("5 picks sit right of the wheel's right edge", panel.position.x >= wheel.end.x - 0.5, "%s vs %s" % [panel, wheel])
	_check("5 picks do not overlap the wheel", not panel.intersects(wheel))
	_check("5 picks are not clipped by the screen", _inside(panel), str(panel))
	_check("5 picks stay above the hand", panel.end.y <= hand_top + 0.5, "%s vs %s" % [panel.end.y, hand_top])
	## Filling the lane: one of the two directions is used up, the other mostly.
	var fill_w: float = panel.size.x / maxf(1.0, lane.size.x)
	var fill_h: float = panel.size.y / maxf(1.0, lane.size.y)
	_check("5 picks fill the lane between the wheel and the right edge", maxf(fill_w, fill_h) >= 0.90 and minf(fill_w, fill_h) >= 0.85, "w=%.2f h=%.2f" % [fill_w, fill_h])
	_check("5 picks are drawn larger than the old small ones", main.delve_draft_ui.scale.x >= 0.9, str(main.delve_draft_ui.scale))
	for c in cards:
		var card: Control = c
		var r: Rect2 = card.get_global_rect()
		_check("5 a pick is big enough to read", r.size.x >= 195.0 and r.size.y >= 330.0, str(r.size))
		_check("5 a pick is inside the lane", r.position.x >= wheel.end.x - 0.5 and _inside(r) and not r.intersects(wheel), str(r))
		var xf: Transform2D = card.get_global_transform()
		_check("5 a pick is the right way up", xf.x.x > 0.0 and xf.y.y > 0.0 and absf(xf.get_rotation()) < 0.2, str(xf))
	_scan_no_boxes("2 no highlight box on the picks")
	## Mouse on each pick, then away.
	for i in cards.size():
		var card2: Control = cards[i]
		await _mouse(card2.get_global_rect().get_center())
		await _sleep(1.1)
		var stack = main._draft_kw_stack
		var up: bool = stack != null and stack.is_showing()
		_check("6 pick %d: keyword cards open on a mouse hover" % (i + 1), up)
		if up:
			var own: Rect2 = card2.get_global_rect()
			var defs: Rect2 = stack.stack_rect()
			_check("6 pick %d: tooltip does not cover its own card (mouse)" % (i + 1), CLAMP.cover_area(defs, [own]) <= 0.0, "%s vs %s" % [defs, own])
			_check("6 pick %d: tooltip stays on screen" % (i + 1), _inside(defs), str(defs))
			_check("8 pick %d: no gold blink on a normal hover" % (i + 1), not _halo_showing())
			_scan_no_boxes("2 pick %d: no highlight box in the tooltip" % (i + 1))
		## Leaving onto the wheel used to keep the tooltip up for good.
		await _mouse(wheel.get_center() + Vector2(0, 40), 2)
		_check("7 pick %d: tooltip gone the moment the mouse leaves" % (i + 1), stack == null or not stack.is_showing())
		await _mouse(NOWHERE, 3)
	## Keyboard: a number reads that pick and stays on it.
	for i in cards.size():
		var card3: Control = cards[i]
		await _key(KEY_1 + i)
		await _sleep(1.1)
		var stack2 = main._draft_kw_stack
		var up2: bool = stack2 != null and stack2.is_showing()
		_check("6 pick %d: keyword cards open on key %d" % [i + 1, i + 1], up2 and POINTER.active())
		if up2:
			var own2: Rect2 = card3.get_global_rect()
			var defs2: Rect2 = stack2.stack_rect()
			_check("6 pick %d: tooltip does not cover its own card (key %d)" % [i + 1, i + 1], CLAMP.cover_area(defs2, [own2]) <= 0.0, "%s vs %s" % [defs2, own2])
			_check("6 pick %d: tooltip stays on screen (key)" % (i + 1), _inside(defs2), str(defs2))
			## Reading by key: it stays while the key's pointer stays (its usual rule).
			await _sleep(0.5)
			_check("7 pick %d: a key-read tooltip stays while it is being read" % (i + 1), stack2.is_showing())
	main.key_play._drop_cursor()
	await _frames(4)
	main.delve_draft_ui.hide_draft()
	main._hide_draft_keywords()
	await _frames(4)


## --- 4 and 8: a long hover over a keyword ---

func _check_long_hover() -> void:
	_check("8 the blink is three times as fast", is_equal_approx(KEYWORD_TIP.TEACH_PULSE, 0.45 / 3.0), str(KEYWORD_TIP.TEACH_PULSE))
	_check("8 three blinks take under half a second", KEYWORD_TIP.AURA_TOTAL <= 0.46 and KEYWORD_TIP.TEACH_PULSES == 3)
	_check("4 the fade-out is well under a second", KEYWORD_TIP.HOVER_FADE_OUT > 0.0 and KEYWORD_TIP.HOVER_FADE_OUT <= 1.0)
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.z_index = 300
	main.add_child(host)
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.position = Vector2(120, 760)
	rtl.size = Vector2(360, 40)
	rtl.text = UX.paint("Give a neighbor 4 Poison")
	host.add_child(rtl)
	var tip = KEYWORD_TIP.new()
	host.add_child(tip)
	tip.setup()
	UX.wire_def_hover(rtl, tip, rtl)
	await _frames(4)
	## A quick pass over the keyword: no blink, no card.
	rtl.meta_hover_started.emit("kw:poison")
	await _sleep(0.2)
	_check("8 a quick pass over a keyword shows no blink", not tip.aura_showing() and int(tip.aura_plays) == 0)
	rtl.meta_hover_ended.emit("kw:poison")
	await _frames(3)
	_check("8 a quick pass opens nothing", not tip.visible and not _halo_showing())
	## A long hover: blink, then the card.
	rtl.meta_hover_started.emit("kw:poison")
	var t0: int = Time.get_ticks_msec()
	var aura_from: int = -1
	var aura_to: int = -1
	var open_at: int = -1
	var early_aura: bool = false
	while Time.get_ticks_msec() - t0 < 1600 and open_at < 0:
		await process_frame
		var now: int = Time.get_ticks_msec() - t0
		if tip.aura_showing():
			if aura_from < 0:
				aura_from = now
			aura_to = now
			if now < 250:
				early_aura = true
		if tip.visible:
			open_at = now
	_check("8 a long hover over a keyword plays the gold blink", aura_from >= 0 and int(tip.aura_plays) == 1, "plays=%s" % tip.aura_plays)
	_check("8 the blink waits for a long hover", not early_aura and aura_from >= 250, "from=%d" % aura_from)
	_check("8 the blink is over in under 0.6 s", aura_from >= 0 and aura_to - aura_from <= 600, "ms=%d" % (aura_to - aura_from))
	_check("4 the long hover opens the keyword card", open_at >= 0 and tip.visible, "at=%d" % open_at)
	await _sleep(0.3)
	_check("8 the blink is off once the card is open", not tip.aura_showing())
	var card_r: Rect2 = tip.get_global_rect()
	_check("6 a keyword card does not cover its own keyword's text", CLAMP.cover_area(card_r, [rtl.get_global_rect()]) <= 0.0, "%s vs %s" % [card_r, rtl.get_global_rect()])
	_scan_no_boxes("2 no highlight box in the keyword card")
	## Another card's first-sighting must not keep this one up (the flag is shared;
	## that is what left cards on screen for many seconds).
	KEYWORD_TIP._teach_dismiss_pending = true
	KEYWORD_TIP._teach_id = "some_other_keyword"
	rtl.meta_hover_ended.emit("kw:poison")
	var left_at: int = Time.get_ticks_msec()
	var gone_ms: int = -1
	var faded: bool = false
	while Time.get_ticks_msec() - left_at < 1500 and gone_ms < 0:
		await process_frame
		if tip.visible and tip.modulate.a < 0.95:
			faded = true
		if not tip.visible:
			gone_ms = Time.get_ticks_msec() - left_at
	KEYWORD_TIP._teach_dismiss_pending = false
	KEYWORD_TIP._teach_id = ""
	_check("4 the keyword card is gone within 1 s of the pointer leaving", gone_ms >= 0 and gone_ms <= 1000, "ms=%d" % gone_ms)
	_check("4 it fades out rather than lingering", faded or gone_ms <= 1000)
	print("  long-hover card gone after %d ms" % gone_ms)
	## A first sighting opened by anything else (a hovered card, a wheel pip): no blink.
	var tip2 = KEYWORD_TIP.new()
	host.add_child(tip2)
	tip2.setup()
	tip2._teach_busy = false
	tip2._first_sight = true
	tip2._reveal("Test.", "poison", true)
	tip2._pulse_then_open_star()
	var blink2: bool = false
	var t2: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t2 < 700:
		await process_frame
		if tip2.aura_showing() or _halo_showing():
			blink2 = true
	_check("8 a first sighting from a normal hover opens with no blink", not blink2 and tip2.visible)
	tip2._first_sight = false
	tip2.hide_def()
	## Keyword cards a log line opened fade out within a second too.
	var stack = KEYWORD_STACK.new()
	host.add_child(stack)
	stack.setup()
	stack.show_ids(["poison"], rtl, "log", 0.0)
	await _frames(3)
	_check("4 a log line's keyword cards open", stack.is_showing())
	var held: Array = stack.cards()
	stack.hide_stack(0.2)
	var t3: int = Time.get_ticks_msec()
	var freed_ms: int = -1
	while Time.get_ticks_msec() - t3 < 1500 and freed_ms < 0:
		await process_frame
		var live: int = 0
		for c in held:
			if is_instance_valid(c) and (c as CanvasItem).visible and (c as CanvasItem).modulate.a > 0.01:
				live += 1
		if live == 0:
			freed_ms = Time.get_ticks_msec() - t3
	_check("4 a log line's keyword cards are gone within 1 s", freed_ms >= 0 and freed_ms <= 1000, "ms=%d" % freed_ms)
	host.queue_free()
	await _frames(3)


## --- 6: the shared placement rule ---

func _check_keep_off() -> void:
	var own := Rect2(1160, 230, 230, 400)
	## A tooltip sitting on its card moves off it; one already clear stays put.
	var moved: Vector2 = CLAMP.keep_off(VIEW, Vector2(1200, 300), Vector2(296, 140), [own])
	_check("6 rule: a tooltip on its card is moved off it", CLAMP.cover_area(Rect2(moved, Vector2(296, 140)), [own]) <= 0.0, str(moved))
	_check("6 rule: and stays on screen", _inside(Rect2(moved, Vector2(296, 140))), str(moved))
	var clear := Vector2(700, 300)
	_check("6 rule: a clear tooltip is left alone", CLAMP.keep_off(VIEW, clear, Vector2(296, 140), [own]) == clear)
	## A card in the corner: still a clear seat.
	var corner := Rect2(1440, 20, 230, 400)
	var moved2: Vector2 = CLAMP.keep_off(VIEW, Vector2(1400, 40), Vector2(296, 434), [corner])
	_check("6 rule: a card in the corner still gets a clear tooltip", CLAMP.cover_area(Rect2(moved2, Vector2(296, 434)), [corner]) <= 0.0 and _inside(Rect2(moved2, Vector2(296, 434))), str(moved2))


## --- helpers ---

func _mouse(at: Vector2, frames: int = 3) -> void:
	POINTER.at = POINTER.NONE
	Input.warp_mouse(at)
	var ev := InputEventMouseMotion.new()
	## Events are in window pixels. A run with no screen has a tiny window, so the point
	## on the 1680x1040 game screen has to be turned into the window's own pixels.
	ev.position = root.get_final_transform() * at
	ev.global_position = ev.position
	Input.parse_input_event(ev)
	await _frames(frames)


func _key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)
	await _frames(6)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _sleep(secs: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await process_frame
