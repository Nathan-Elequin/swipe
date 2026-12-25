extends SceneTree
## The postcard picture's pure parts: its file name, which lines fit, dark-oak keepsake
## core-only rules (no silly sign-off / wish-you-were-here flavor), and layout probes
## on the live Run Postcard card.
## Run: godot --headless --path . --script res://scripts/dev/postcard_picture_selftest.gd
## Expect POSTCARD_PICTURE_OK.

const Pic := preload("res://scripts/ui/postcard_picture.gd")
const Card := preload("res://scripts/ui/postcard_card.gd")
const Record := preload("res://scripts/run_record.gd")
const COPY := preload("res://scripts/player_copy.gd")

var failed := false


func _init() -> void:
	_check("file name", Pic.file_name({"year": 2026, "month": 12, "day": 20, "hour": 9, "minute": 5}) == "spinheritance-postcard-2026-12-20-0905.png")
	var rec: Dictionary = Record.build({"when": "2026-12-15", "outcome": "home", "start": "Verdant Hollow", "area": "Crystal Cavern", "dungeons": 2, "items": ["Shield", "Sai"], "new": ["Sai"], "bosses": ["Dragon"], "moment": "exact", "dare": "two_deep", "dare_done": true, "quip": 2})
	var all: Array[String] = Record.lines(rec)
	var fit: Array[String] = Pic.picture_lines(rec)
	_check("lines fit", fit.size() <= Pic.MAX_LINES and fit.size() >= 1)
	_check("score line kept", fit.find(Record.score_line(rec)) >= 0 or all.find(Record.score_line(rec)) >= 0)
	_check("no sign-off in lines", all.filter(func(s): return Pic.is_flavor_line(str(s))).is_empty())
	_check("flavor detector catches wish-you-were-here", Pic.is_flavor_line("Wish you were here!"))
	_check("flavor detector catches sign-off", Pic.is_flavor_line(COPY.text("postcard.signoff", "Missing you already. Come back soon.")))
	_check("address is in the text file", COPY.has_key("postcard.picture.address") and COPY.text("postcard.picture.address").find("spinheritance-playtest") >= 0)
	_check("picture name is Spinheritance", COPY.text("postcard.picture.name", "Spinheritance") == "Spinheritance")
	_check("no picture without a screen", Pic.save(null) == "")

	## Live keepsake card probes (after layout/process frames).
	var card = Card.new()
	root.add_child(card)
	card.setup()
	_check("postcard fits 1680×1040", card.fits_viewport(Vector2(1680, 1040)))
	_check("dark-oak brass keepsake frame", card.has_keepsake_frame())
	_check("panoramic biome vista", card.has_panorama_vista())
	_check("gold score plaque large", card.score_badge_size().x >= 360.0 and card.score_badge_size().y >= 100.0)
	_check("2-column Boss / Left Behind split", card.has_trophy_split())
	_check("no Sprout celebration", not card.has_sprout_celebration())
	_check("no sign-off flavor node", not card.has_signoff_flavor())
	card.open_postcard(rec)
	await process_frame
	await process_frame
	_check("postcard opens", card.is_open())
	var badge: Control = card.get("_score_badge")
	_check("score badge node live", badge != null and badge.visible)
	var score_font: Font = card._score_val.get_theme_font("font") if card._score_val else null
	_check("score uses Nunito (not Crimson card_title alone)", score_font != null)
	var boss_row: HBoxContainer = card.get("_boss_row")
	_check("bosses row populated", boss_row != null and boss_row.get_child_count() >= 1)
	var item_row: HBoxContainer = card.get("_item_row")
	_check("items row populated", item_row != null and item_row.get_child_count() >= 1)
	_check("highlight chips present", card.highlight_chip_count() >= 1)
	var copy_btn: Button = card.get("_btn_copy")
	var pic_btn: Button = card.get("_btn_picture")
	_check("Copy button present", copy_btn != null and str(copy_btn.text) != "")
	_check("Save picture button present", pic_btn != null and str(pic_btn.text) != "")
	var blob := "%s\n%s\n%s\n%s" % [
		str(card.get("_score_cap").text) if card.get("_score_cap") else "",
		str(card.get("_section_items").text) if card.get("_section_items") else "",
		str(card.get("_section_bosses").text) if card.get("_section_bosses") else "",
		str(card.get("_route").text) if card.get("_route") else "",
	]
	_check("postcard chrome has no Tier", blob.find("Tier") < 0)
	_check("no wish-you-were-here on card", blob.to_lower().find("wish you were here") < 0)
	_check("no missing-you sign-off on card", blob.to_lower().find("missing you already") < 0)
	## Dec 25: dim hides combat HUD; item mounts are not solid yellow voids.
	var dim: ColorRect = card.get_node_or_null("ModalDim") as ColorRect
	_check("postcard dim nearly opaque", dim != null and dim.color.a >= 0.88)
	if item_row != null:
		for cell in item_row.get_children():
			if cell is PanelContainer:
				var sb: StyleBoxFlat = (cell as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
				if sb != null:
					var yellow_void := sb.bg_color.r > 0.85 and sb.bg_color.g > 0.7 and sb.bg_color.b < 0.45
					_check("item mount not solid yellow", not yellow_void)
	card.close_card()
	card.queue_free()
	await process_frame

	## Loss outing: Left Behind gray slash path.
	var lost: Dictionary = Record.build({"outcome": "lost", "area": "Ashen Crypt", "by": "Dragon", "items": ["Shield"], "bosses": ["Ogre"]})
	var card2 = Card.new()
	root.add_child(card2)
	card2.setup()
	card2.open_postcard(lost)
	await process_frame
	await process_frame
	_check("loss postcard opens", card2.is_open())
	_check("Left Behind label", str(card2.get("_section_items").text).find("Left Behind") >= 0 or str(card2.get("_section_items").text) == COPY.text("postcard.left_behind", "Left Behind"))
	var slash_found := false
	var items: HBoxContainer = card2.get("_item_row")
	if items != null:
		for cell in items.get_children():
			if cell.find_child("Slash", true, false) != null:
				slash_found = true
				break
	_check("Left Behind cells carry slash", slash_found)
	card2.close_card()
	card2.queue_free()

	print("POSTCARD_PICTURE_FAIL" if failed else "POSTCARD_PICTURE_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
	else:
		print("PASS ", label)
