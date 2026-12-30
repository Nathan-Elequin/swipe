extends SceneTree
## Wave 1, Batch 5a, held in place: the rest room's path, board and walk; the first three
## unlocks, the checkpoint track and the two-card flip; the unlock screen's reveal; the
## Video grid and its reset; the key wheel; Nib's long arrow; cabin wearables on the rock Sprout.
## Run: godot --headless --path . --script res://scripts/dev/wave1_b5a_selftest.gd
## Expect WAVE1_B5A_OK.

const COPY := preload("res://scripts/player_copy.gd")
const ROPE := preload("res://scripts/cabin/rope_exit.gd")
const STRIP := preload("res://scripts/ui/will_strip.gd")
const FLIP := preload("res://scripts/ui/will_flip.gd")
const CARD := preload("res://scripts/ui/will_reveal_card.gd")
const PANEL := preload("res://scripts/ui/settings_panel.gd")
const KEYS := preload("res://scripts/ui/key_wheel.gd")
const POINTER := preload("res://scripts/cabin/nib_pointer.gd")
const ROOM_MAIN := preload("res://scripts/cabin/room_main.gd")
const HOME := preload("res://scripts/home_cabin.gd")

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	COPY.reload()
	_words()
	await _rest_room()
	await _will()
	await _settings()
	await _pointer()
	_check("wearables are on for the rock Sprout", ROOM_MAIN.WEARABLES_ON)
	_check("rock wear deltas cover four frames", HOME.ROCK_WEAR_DELTA.size() == 4)
	_check("rock wear specs include helm goggles cat", HOME.ROCK_WEAR_SPEC.has("helm") and HOME.ROCK_WEAR_SPEC.has("goggles") and HOME.ROCK_WEAR_SPEC.has("cat"))
	print("WAVE1_B5A_FAIL" if failed else "WAVE1_B5A_OK")
	quit(1 if failed else 0)


func _words() -> void:
	for gone in ["extract.banner", "extract.haul", "extract.next_carry", "soup.vitals", "soup.done", "soup.pick.item"]:
		_check("retired words are gone: " + gone, COPY.text(gone, "") == "")
	var shut: String = COPY.text("nib.portal.cold", "")
	_check("a locked arch names the Will and the way home", shut.contains("Grandpa's Will") and shut.contains("home"))
	var tag: String = COPY.text("rope.shut.sub", "")
	_check("so does its tag", tag.contains("Grandpa's Will") and tag.to_lower().contains("home"))
	_check("the pot's note is whole", COPY.text("nib.lesson.soup_pot", "").contains("NOT a cauldron"))


func _rest_room() -> void:
	var cabin: Node = load("res://scripts/home_cabin.gd").new()
	cabin.set("_persist_writes", false)
	cabin.set_process(false)
	root.add_child(cabin)
	cabin.call("_apply_defaults")
	var rope = ROPE.new()
	root.add_child(rope)
	rope.setup(cabin, {})
	var loot: Array = []
	## ≤5 keeps Wave 1 double-size icons; >5 shrink is covered by rest_area_polish_selftest.
	for i in 5:
		loot.append({"id": "i%d" % i, "name": "Item", "tex": null, "is_new": i == 0, "tier": 1, "uid": i})
	rope.open_exit(1, loot)
	var chain := []
	for row in [["Verdant Hollow", "done"], ["Crystal Cavern", "here"], ["Ashen Crypt", "open"], ["Cinder Forge", "shut"], ["Shadow Abyss", "shut"]]:
		chain.append({"name": row[0], "state": row[1]})
	rope.apply_exit_mode(true, true, false, {"biome": "Crystal Cavern", "next_id": "b3", "portal_alive": true, "chain": chain})
	await process_frame
	_check("five stops, Sprout on the second", rope._chain.visible and rope._chain.stops.size() == 5 and rope._chain.here() == 1 and rope._chain._sprout.visible)
	_check("the path replaces the headline", not rope._headline.visible and not rope._sub.visible and not rope._title_band.visible)
	_check("HP, Moves and Rerolls are up without pointing at anything", rope.soup._vitals.visible and rope.soup._vitals_sign.visible)
	rope.soup.set_rerolls(2)
	_check("Rerolls are counted", rope.soup._reroll.visible and rope.soup._reroll_count.text.contains("2"))
	var board := Rect2(rope.soup._vitals_sign.position, rope.soup._vitals_sign.size)
	## Wave 2 Batch D: vitals hang on top of the soup pot (not the top-right strip).
	_check("the board sits over the soup pot", not board.intersects(Rect2(rope._chain.position, rope._chain.size)) and board.position.x < 500.0 and board.position.y < 280.0)
	_check("no floor Nib sprite in the Rest Area", rope.get_node_or_null("RoomNib") == null)
	var cell: Control = rope._loot_grid.get_child(0)
	_check("items lie at half size", (cell.get_node("Icon") as Control).size == Vector2(64, 64))
	for c in rope._loot_grid.get_children():
		_check("every item is on screen", Rect2(0, 0, 1680, 1040).encloses(Rect2(c.position, c.size)))
	## Nib's bar (top-left only — no duplicate floor sprite).
	rope.say_lesson(["nib.lesson.soup_pot.3"])
	await process_frame
	var bar: Rect2 = rope._dialog.talk_bar_rect()
	_check("Nib talks top left, above the pot", bar == ROPE.TALK and bar.end.y < rope.soup.POT.position.y and bar.end.x < 721.0)
	_check("talk bar still has the Nib bust", rope._dialog._bust != null and rope._dialog.visible)
	_check("a gold arrow shows what the line means", rope._haul_pointers.visible)
	rope._dialog.dismiss()
	for i in 40:
		await process_frame
	_check("the arrow goes when Nib is done", not rope._haul_pointers.visible)
	## The portal's tag.
	rope._set_delve_hot(true, rope._gate_hit)
	await process_frame
	var tag := Rect2(rope._hover_tip.position, rope._hover_tip.size)
	_check("the portal's tag is small, see-through and inside the arch", rope._hover_tip.self_modulate.a < 0.9 and ROPE.GATE_APERTURE.encloses(tag))
	rope._set_climb_hot(true, rope._hatch_hit)
	_check("the other tags are not see-through", rope._hover_tip.self_modulate.a == 1.0)
	rope._hide_exit_tip()
	## The walk ends inside the opening, not under it.
	var out: Array = [Vector2.ZERO, false]
	rope.deeper.connect(func() -> void: out[1] = true)
	rope._do_deeper()
	while not out[1] and is_instance_valid(rope):
		if rope.visible:
			out[0] = rope._hero.position + Vector2(32, 32) * rope._hero.scale
		await process_frame
	## Wave 2 Batch D: run right, then fade on a slight right-diagonal back (not shrink into the hole).
	_check("Sprout fades on a right-diagonal near the portal (%s)" % out[0], out[0].x > 900.0 and out[0].y > 600.0)
	rope.queue_free()
	cabin.queue_free()


func _will() -> void:
	var order: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/will-order.json"))
	_check("unlock line starts with Goblin and Throwing Knife", str((order.packets[0] as Dictionary).get("item", "")) == "throwing_knife" and str((order.packets[0] as Dictionary).get("monster", "")) == "goblin")
	_check("tutorial packets are numbered together", int(order.get("starter_count", 0)) >= 6)
	_check("four checkpoints", STRIP.LEGS == 4 and STRIP.legs_done(0.24) == 0 and STRIP.legs_done(0.25) == 1 and STRIP.legs_done(0.99) == 3 and STRIP.legs_done(1.0) == 4)
	var flip = FLIP.new()
	root.add_child(flip)
	var cues: Array = []
	var icon := load("res://assets/dungeon/anim/player/sprout_idle_f0.png")
	flip.play({"name": "Helmet", "tex": icon, "rank": 1}, {"name": "Skeleton", "tex": icon, "rank": 1}, func(n: String) -> void: cues.append(n))
	await _sec(0.4)
	_check("the item comes first, alone", flip.playing() and flip.get_child_count() == 1)
	await _sec(0.9)
	_check("then the monster after it", flip.get_child_count() >= 1 and cues.size() >= 2)
	await _until(func() -> bool: return not flip.playing())
	_check("both are gone at the end", not flip.playing() and flip.get_child_count() == 0)
	flip.queue_free()
	var card = CARD.new()
	root.add_child(card)
	card.setup()
	card.play([
		{"kind": "item", "name": "Helmet", "rank": 1, "tex": icon},
		{"kind": "monster", "name": "Skeleton", "rank": 1, "tex": icon, "atk": 1, "hp": 2, "line": "Rises again."},
	], {}, "cabin", func(_n: String) -> void: pass)
	await process_frame
	## Wave 3 batch 3: one page, item and monster side by side, both face down; a click
	## turns the next one (item first). Face-up cards print Ability; no fight inspect plate.
	_check("the cards start face down, item beside monster", card.revealing() and card.page_kind() == "unlocks" and card._slots.size() == 2 and card._slots[0].kind == "item" and card._slots[1].kind == "monster" and card.flipped_count() == 0)
	card.skip_to(1)
	_check("then the item is open", card.flipped_count() == 1 and card._slots[0].flipped and not card._slots[1].flipped)
	## Unlock reveal title is Jam/Nathan copy (`will.reveal.title`), not the old
	## adventure.scarier line.
	_check("its header", card.title_text().contains("Grandpa's Will") or card.title_text().contains("heirlooms"))
	card.skip_to(2)
	_check("then the monster", card.flipped_count() == 2 and card._slots[1].flipped and not card.revealing())
	var hovered: Array = []
	card.card_hovered.connect(func(_k: String, id: String, _sl: Control) -> void: hovered.append(id))
	card._slots[0].pointed.emit(card._slots[0], true)
	card._slots[1].pointed.emit(card._slots[1], true)
	_check("hovering a face-up unlock card does not ask for the fight pop-up", hovered.is_empty())
	card.close_card()
	card.queue_free()


func _settings() -> void:
	var p = PANEL.new()
	root.add_child(p)
	p.setup(null)
	p.show_page("video")
	await process_frame
	await process_frame
	var seats: Array = []
	for b in p._video_page.get_children():
		if b is Button:
			var r := Rect2(b.position, b.size)
			_check("%s is on the Video page" % b.text, Rect2(Vector2.ZERO, p._video_page.size).grow(1).encloses(r))
			for o in seats:
				_check("%s overlaps nothing" % b.text, not (o as Rect2).intersects(r))
			seats.append(r)
	## Eight Words/Screen + five Preferences (Help Level; lethal-confirm gone) + Reset = 14.
	_check("thirteen switches and the reset", seats.size() == 14)
	_check("the Video page fits the screen", p._video_page.size.y < 800.0)
	p._btn_sparkles.mouse_entered.emit()
	_check("pointing at a switch shows its picture", p.preview_node().visible)
	p.reduce_motion = true
	p.invert_scroll = true
	p._on_video_reset()
	_check("Reset puts the switches back", not p.reduce_motion and not p.invert_scroll and p.sparkles_on)
	_check("Reset puts Fullscreen back to off", str(p._btn_fullscreen.text).to_lower().find("off") >= 0)
	p.queue_free()
	var w = KEYS.new()
	root.add_child(w)
	await process_frame
	## Option C: first draw seats left/right caps on the upward curved arrows.
	w.queue_redraw()
	await process_frame
	var caps: Array = []
	for a in KEYS.CAP_AT:
		var r: Rect2 = w.cap_rect(a)
		_check("the wheel answers a click on " + a, w.action_at(r.get_center()) == a)
		caps.append(r)
	_check("the key wheel has its caps", caps.size() >= 3)
	_check("live preview can demo a bind", w.has_method("demo"))
	w.queue_free()


func _pointer() -> void:
	var n = POINTER.new()
	root.add_child(n)
	_check("no long arrow until asked", not n.long_arrow_showing())
	n.queue_free()
	await process_frame


func _sec(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _until(ok: Callable) -> void:
	var end: int = Time.get_ticks_msec() + 12000
	while not ok.call() and Time.get_ticks_msec() < end:
		await process_frame


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", what)
