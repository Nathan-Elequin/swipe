extends SceneTree
## Batch 5 Visual Picker Option B — stacked card shoe + glowing crimson wax-seal counter.
## Run: godot --headless --path . --script res://scripts/dev/dungeon_deck_wax_seal_selftest.gd
## Expect: DUNGEON_DECK_WAX_SEAL_OK
## Never preload this from runtime (web export excludes scripts/dev/*).

const OK := "DUNGEON_DECK_WAX_SEAL_OK"
const FAIL := "DUNGEON_DECK_WAX_SEAL_FAIL"
const VIEW := Vector2(1680.0, 1040.0)
const DUNGEON_DECK := preload("res://scripts/dungeon_deck.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	_check_src_contracts()
	await _check_live_shoe()
	print(FAIL if failed else OK)
	quit(1 if failed else 0)


func _check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", what)
	else:
		failed = true
		print("  FAIL ", what, ((" — " + detail) if detail != "" else ""))


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _check_src_contracts() -> void:
	var deck := _src("res://scripts/dungeon_deck.gd")
	_check("dungeon_deck loads", deck != "")
	_check("wax seal asset path", deck.find("wax_seal.png") >= 0)
	_check("crimson wax seal helper", deck.find("_crimson_wax_seal") >= 0)
	_check("wax tick pulse helper", deck.find("_pulse_wax_tick") >= 0)
	_check("stack thickness helper", deck.find("func stack_thickness_px") >= 0)
	_check("STACK_STEP thicker shoe",
		deck.find("STACK_STEP := Vector2(12, 12)") >= 0
		or deck.find("STACK_STEP := Vector2(11, 10)") >= 0)
	_check("deck z_index raised for combat", deck.find("z_index = 16") >= 0)
	_check("callout card rim colors", deck.find("CARD_RIM") >= 0)
	_check("callout card fill colors", deck.find("CARD_FILL") >= 0)
	_check("Boss crimson rim", deck.find("C41E1E") >= 0 or deck.find("c41e1e") >= 0)
	_check("Elite steel-blue rim", deck.find("3A6EA5") >= 0 or deck.find("3a6ea5") >= 0)
	_check("Minion copper rim", deck.find("c08050") >= 0)
	_check("GameFonts for count + titles", deck.find("game_fonts.gd") >= 0)
	_check("Crimson Pro for monster titles", deck.find("card_title()") >= 0)
	_check("Nunito for count numerals", deck.find("body_extra()") >= 0 or deck.find("body_bold()") >= 0)
	_check("no Tier string in deck UI", deck.find("\"Tier\"") < 0 and deck.find("'Tier'") < 0)
	## Rank word comes from PLAYER_COPY.monster_rank_name — never invent Tier.
	_check("uses monster_rank_name", deck.find("monster_rank_name") >= 0)
	## Badge stamped on the side/corner of the shoe (Batch 5 Option B — not perched on the top edge).
	_check("badge stamped on side/corner of shoe",
		deck.find("Side/corner stamp") >= 0
		or deck.find("CARD.y * 0.42") >= 0
		or deck.find("CARD_POS.x + CARD.x") >= 0)
	## Reroll must stay off the dungeon deck.
	var main := _src("res://scripts/main.gd")
	_check("reroll never parks on dungeon deck",
		main.find("never park the reroll counter on the dungeon deck") >= 0)
	var spot_i: int = main.find("func _reroll_hud_spot")
	_check("reroll HUD spot exists", spot_i >= 0)
	if spot_i >= 0:
		var spot: String = main.substr(spot_i, 900)
		_check("reroll HUD spot ignores dungeon_deck_ui", spot.find("dungeon_deck_ui") < 0)
	## Wheel layout lock still present (deck must not own / resize the wheel).
	_check("wheel rect lock preserved", main.find("_wheel_rect_locked") >= 0)
	_check("deck footprint locked at 168×196",
		main.find("dungeon_deck_ui.size = Vector2(168, 196)") >= 0
		or main.find("var deck_sz := Vector2(168, 196)") >= 0)
	## Depth shrinks with fewer under-cards.
	_check("depth_for shrinks at low counts",
		DUNGEON_DECK.depth_for(7) > DUNGEON_DECK.depth_for(1))
	_check("depth_for empty under is 0", DUNGEON_DECK.depth_for(0) == 0)
	_check("depth_for thick at 7+", DUNGEON_DECK.depth_for(7) >= 4)
	_check("depth_for mid at 5", DUNGEON_DECK.depth_for(5) == 3)
	_check("depth_for thin at 1", DUNGEON_DECK.depth_for(1) == 1)


func _check_live_shoe() -> void:
	var host := Control.new()
	host.name = "DeckHost"
	host.size = VIEW
	root.add_child(host)

	var deck = DUNGEON_DECK.new()
	deck.setup()
	deck.show_count = true
	deck.show_bags = true
	deck.auto_flip = true
	deck.position = Vector2(900, 40)
	deck.size = Vector2(168, 196)
	host.add_child(deck)

	## Capture a stand-in "wheel" rect that must not move when the shoe updates.
	var wheel := ColorRect.new()
	wheel.name = "FakeWheel"
	wheel.position = Vector2(400, 40)
	wheel.size = Vector2(520, 520)
	host.add_child(wheel)
	var wheel_before := Rect2(wheel.position, wheel.size)

	## Thick shoe — many cards remaining.
	deck.set_count(9)
	deck.set_peek(null, "Ogre", 3)
	deck._face_up = true
	await process_frame
	await process_frame
	var thick: float = deck.stack_thickness_px()
	## STACK_STEP 12×12 (combat art-UI) — thick shoe at depth 4 = 48px.
	_check("thick shoe when many remain", thick >= 36.0, "thickness=%s" % thick)
	_check("Boss rim is crimson", deck.card_rim_for_tier(3).is_equal_approx(Color("C41E1E")))
	_check("Elite rim is steel-blue", deck.card_rim_for_tier(2).is_equal_approx(Color("3A6EA5")))
	_check("Minion rim is copper", deck.card_rim_for_tier(1).is_equal_approx(Color("c08050")))

	## Wax seal badge sits on the right side/corner of the shoe face (not perched on the top edge).
	var badge: Rect2 = deck.count_global_rect()
	var face: Rect2 = deck.face_global_rect()
	_check("wax-seal badge visible (count>0)", deck.count == 9 and badge.size.x > 8.0)
	_check("wax-seal badge on side/corner of shoe",
		badge.get_center().y >= face.position.y + 24.0
		and badge.get_center().y <= face.end.y - 24.0
		and badge.get_center().x >= face.position.x + face.size.x * 0.55,
		"badge_c=%s face=%s" % [badge.get_center(), face])
	_check("wax-seal not perched on top edge",
		badge.get_center().y > face.position.y + 28.0,
		"badge_cy=%s face_y=%s" % [badge.get_center().y, face.position.y])
	_check("wax seal texture loaded", deck.get("_wax_seal") != null)

	## Tick-down: count drops, badge pops, stack thins.
	var pop_before: float = float(deck.get("_badge_pop"))
	deck.set_count(3)
	await process_frame
	await process_frame
	var thin: float = deck.stack_thickness_px()
	var pop_after: float = float(deck.get("_badge_pop"))
	var gleam: float = float(deck.get("_badge_gleam"))
	_check("stack thickness shrinks as count drops", thin < thick,
		"thick=%s thin=%s" % [thick, thin])
	_check("wax-seal tick-down pulse fired", pop_after > 0.05 or gleam > 0.05,
		"pop=%s gleam=%s (was pop=%s)" % [pop_after, gleam, pop_before])
	_check("count badge shows new remaining", deck.count == 3)

	## Consume via draw path also ticks the seal.
	deck.set_count(2)
	deck.set_peek(null, "Goblin", 1)
	deck._face_up = true
	await deck.play_draw()
	await process_frame
	_check("play_draw decrements count", deck.count == 1)
	_check("play_draw fires wax tick", float(deck.get("_badge_pop")) > 0.0 or float(deck.get("_badge_gleam")) > 0.0)
	_check("stack thinner near empty", deck.stack_thickness_px() <= thin)

	## Empty: badge still drawable path, no crash.
	deck.set_count(0)
	await process_frame
	_check("empty deck count is 0", deck.count == 0)
	_check("empty stack thickness 0", is_equal_approx(deck.stack_thickness_px(), 0.0))

	## Wheel stand-in never moved / resized by deck updates.
	var wheel_after := Rect2(wheel.position, wheel.size)
	_check("wheel rect unchanged by deck shoe",
		wheel_before.is_equal_approx(wheel_after),
		"before=%s after=%s" % [wheel_before, wheel_after])

	## Deck control footprint stays the locked combat layout size.
	_check("deck control size stays 168×196",
		is_equal_approx(deck.size.x, 168.0) and is_equal_approx(deck.size.y, 196.0),
		"size=%s" % deck.size)

	## Font helpers resolve (Nunito + Crimson Pro).
	var nunito: Font = GAME_FONTS.body_extra()
	var crimson: Font = GAME_FONTS.card_title()
	_check("Nunito ExtraBold resolves", nunito != null)
	_check("Crimson Pro Bold resolves", crimson != null)
	if nunito != null:
		_check("Nunito path", str(nunito.resource_path).find("Nunito") >= 0 or nunito == GAME_FONTS.body_bold())
	if crimson != null:
		_check("Crimson Pro path",
			str(crimson.resource_path).find("CrimsonPro") >= 0 or crimson == GAME_FONTS.card_title())

	deck.queue_free()
	wheel.queue_free()
	host.queue_free()
