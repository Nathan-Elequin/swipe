extends "res://scripts/cabin/cabin_room.gd"
## Workshop: dummy, Brag-o-Meter, patents, ladder, Workbench Gazette, Feedback Box.
## Cabin slice 2: the door to Designed with Friends has a lit stone frame and a hanging
## sign with its name, and the small cabinet under the patents carries a brass label, so
## the way into the hall is easy to spot.

const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const DW_TITLE_KEY := "cabin.designed_with.title"
const DW_TITLE := "Designed with Friends"

## Cabin slice 3. The tool pegboard painted on the wall, in room px (dark edge included).
## The Designed with Friends sign hangs just under it and never touches it.
const PEGBOARD := Rect2(544, 228, 588, 260)
## The hanging lamp, lifted out of the room picture so it can sway
## (tools/art/make_cabin_slice3.py). Top-left of both pictures, in room px.
const LAMP_AT := Vector2(1216, 52)

var brag_gear: AnimatedSprite2D
var dw_sign: Control
var dw_frame: Control
var lamp: TextureRect
var gazette_ribbon: Control


func _build_special() -> void:
	## Room art is H-flipped (cabin left chain). Mirror native X for the gear pip.
	brag_gear = KIT.anim_sprite(
		["props/brag_gear_f0.png", "props/brag_gear_f1.png", "props/brag_gear_f2.png", "props/brag_gear_f3.png"],
		"g", 1000.0 / 120.0, true, Vector2(420.0 - 220.0 - 12.0, 116)
	)
	brag_gear.z_index = 4
	add_child(brag_gear)
	if brag_gear.sprite_frames:
		brag_gear.play("g")
	var brag = spots.get("BragOMeter", null)
	if brag is CabinHotspot and brag._hit:
		brag._hit.mouse_entered.connect(func() -> void:
			if brag_gear.sprite_frames:
				brag_gear.sprite_frames.set_animation_speed("g", 1000.0 / 60.0)
		)
		brag._hit.mouse_exited.connect(func() -> void:
			if brag_gear.sprite_frames:
				brag_gear.sprite_frames.set_animation_speed("g", 1000.0 / 120.0)
		)
	_build_designed_with_entry()
	_build_matchup_table()
	_build_gazette()
	## After cozy: lamp + Study door plaque exist so Feedback Box clearance can use them.
	_build_cozy()
	_build_feedback_box()


## Cabin slice 3: the lamp sways on its rod, sawdust hangs over the bench, the vise
## throws a spark now and then, and the ways out carry their names.
func _build_cozy() -> void:
	var lamp_tex: Texture2D = KIT.load_tex("props/workshop_lamp.png")
	var wall_tex: Texture2D = KIT.load_tex("props/workshop_lamp_wall.png")
	if lamp_tex != null and wall_tex != null:
		## Plain wall over the painted lamp (under the light overlay), then the lamp itself.
		var wall := TextureRect.new()
		wall.name = "LampWall"
		wall.texture = wall_tex
		wall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wall.position = LAMP_AT
		wall.size = wall_tex.get_size()
		wall.z_index = 0
		add_child(wall)
		move_child(wall, bg.get_index() + 1)
		lamp = TextureRect.new()
		lamp.name = "HangingLamp"
		lamp.texture = lamp_tex
		lamp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lamp.position = LAMP_AT
		lamp.size = lamp_tex.get_size()
		lamp.z_index = 2
		add_child(lamp)
		cozy["HangingLamp"] = lamp
		COZY.sway(lamp, Vector2(lamp.size.x * 0.5, 0.0), 2.0, 4.6, 0.6, cabin)
	_motes("Sawdust", {
		"spawn": Rect2(700, 548, 430, 84),
		"count": 9,
		"vel": Vector2(-4, 5),
		"vel_jitter": Vector2(3, 2),
		"sway_px": 6.0,
		"sway_hz": 0.18,
		"life": Vector2(4.0, 7.0),
		"color_from": Color(0.95, 0.8, 0.5),
		"color_to": Color(0.8, 0.62, 0.36),
		"alpha": Vector2(0.36, 0.6),
		"twinkle_hz": 0.15,
	}, 6)
	## A few sparks off the vise at the end of the bench, every few seconds.
	_motes("BenchSparks", {
		"spawn": Rect2(1092, 580, 12, 4),
		"count": 5,
		"vel": Vector2(0, -52),
		"vel_jitter": Vector2(34, 18),
		"gravity": Vector2(0, 150),
		"life": Vector2(0.45, 0.8),
		"color_from": Color(1.0, 0.92, 0.55),
		"color_to": Color(1.0, 0.45, 0.12),
		"alpha": Vector2(0.7, 0.95),
		"burst": Vector2i(2, 4),
		"burst_gap": Vector2(2.6, 5.2),
		"wrap": false,
		"still_show": false,
	}, 6)
	_sway_sign("SignLoft", "Ladder", 1.3)
	_add_plaque("Ladder", "cabin.hot.door_loft", 252.0, 540.0)
	_add_plaque("BackDoor", "cabin.hot.back_study", 1592.0, 468.0)
	if dw_sign != null:
		_tie_sign("CodesignerDoor", dw_sign)
		COZY.sway(dw_sign, Vector2(dw_sign.size.x * 0.5, 0.0), 0.9, 4.2, 2.4, cabin)


func _dw_title() -> String:
	var t: String = KIT.copy_text(DW_TITLE_KEY)
	return t if t != "" else DW_TITLE


## The sign's words, for selftests.
func designed_with_sign_text() -> String:
	var lab: Label = dw_sign.get_node_or_null("Words") as Label if dw_sign != null else null
	return lab.text if lab != null else ""


func _sign_label(text: String, px: int, box: Vector2) -> Label:
	var lab := Label.new()
	lab.name = "Words"
	lab.text = text
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.position = Vector2.ZERO
	lab.size = box
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_body(lab, px, true)
	lab.add_theme_color_override("font_color", Color("fff3d6"))
	lab.add_theme_color_override("font_outline_color", Color("1a100a"))
	lab.add_theme_constant_override("outline_size", 5)
	return lab


## Sturdy little card table on the workshop floor — opens Matchup Mode.
## Drawn from existing wood colors + real item sprites (no new PNG).
func _build_matchup_table() -> void:
	var hs = spots.get("MatchupTable", null)
	if not (hs is CabinHotspot):
		return
	var table: CabinHotspot = hs as CabinHotspot
	table.tag_key = "cabin.hot.matchup"
	table.texture = null
	var wood := Control.new()
	wood.name = "CardTable"
	wood.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wood.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wood.z_index = 0
	wood.draw.connect(func() -> void: _draw_matchup_card_table(wood))
	table.add_child(wood)
	## Face-up cards with real item art (boot + potion — Pool 1 staples).
	var left_tex: Texture2D = _matchup_item_tex("da_boot")
	var right_tex: Texture2D = _matchup_item_tex("healing_potion")
	if left_tex == null:
		left_tex = KIT.load_tex("items/boot.png")
	if right_tex == null:
		right_tex = KIT.load_tex("items/healing_potion.png")
	## Sit the faces on the drawn tabletop (top ~ y = size.y − legs − top + 4).
	var top_y: float = table.size.y - 36.0 - 22.0 + 4.0
	var card_h := 72.0
	var card_y: float = top_y - card_h + 18.0
	_add_matchup_face_card(table, "CardLeft", left_tex, Vector2(28, card_y), -5.0, 1, Vector2(64, card_h))
	_add_matchup_face_card(table, "CardRight", right_tex, Vector2(112, card_y + 2.0), 7.0, 2, Vector2(64, card_h))
	if table._hit != null:
		table.move_child(table._hit, table.get_child_count() - 1)
	_add_plaque("MatchupTable", "cabin.hot.matchup", table.position.x + table.size.x * 0.5, table.position.y - 20.0)


func _matchup_item_tex(id: String) -> Texture2D:
	if cabin != null and "tex_by_item" in cabin:
		var t: Variant = cabin.tex_by_item.get(id, null)
		if t is Texture2D:
			return t as Texture2D
	if cabin != null and "art" in cabin and cabin.art != null and cabin.art.has_method("item_tex"):
		var a: Variant = cabin.art.item_tex(id)
		if a is Texture2D:
			return a as Texture2D
	var path := "res://assets/dungeon/items/%s.png" % id.replace("da_", "")
	if id == "da_boot":
		path = "res://assets/dungeon/items/boot.png"
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _add_matchup_face_card(host: Control, node_name: String, art: Texture2D, at: Vector2, tilt: float, z: int, plate_sz: Vector2 = Vector2(64, 72)) -> void:
	var plate := Control.new()
	plate.name = node_name
	plate.position = at
	plate.size = plate_sz
	plate.pivot_offset = plate.size * 0.5
	plate.rotation_degrees = tilt
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.z_index = z
	plate.draw.connect(func() -> void:
		## Cream face, dark ink edge — reads as a face-up card on the table.
		plate.draw_rect(Rect2(Vector2.ZERO, plate.size), Color("1a100a"))
		plate.draw_rect(Rect2(2, 2, plate.size.x - 4.0, plate.size.y - 4.0), Color("f0e6d8"))
		plate.draw_rect(Rect2(2, 2, plate.size.x - 4.0, 4.0), Color("c4a574"))
	)
	host.add_child(plate)
	if art != null:
		var spr := TextureRect.new()
		spr.name = "Art"
		spr.texture = art
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spr.position = Vector2(8, 10)
		spr.size = Vector2(plate_sz.x - 16.0, plate_sz.y - 18.0)
		plate.add_child(spr)


func _draw_matchup_card_table(node: Control) -> void:
	var w: float = node.size.x
	var h: float = node.size.y
	## Four stout legs on the floor, then a thick top — pixel wood like the bench.
	var leg_w := 10.0
	var leg_h := 36.0
	var top_h := 22.0
	var top_y: float = h - leg_h - top_h + 4.0
	var legs: Array = [
		Vector2(8, h - leg_h),
		Vector2(w - 18.0, h - leg_h),
		Vector2(22, h - leg_h + 4.0),
		Vector2(w - 32.0, h - leg_h + 4.0),
	]
	for p in legs:
		node.draw_rect(Rect2(p, Vector2(leg_w, leg_h)), Color("2a1810"))
		node.draw_rect(Rect2(p.x + 2.0, p.y, 4.0, leg_h), Color("3a2418"))
	## Shadow under the top.
	node.draw_rect(Rect2(4, top_y + top_h - 2.0, w - 8.0, 8.0), Color(0.05, 0.03, 0.02, 0.45))
	## Tabletop: dark rim, warm wood, light strip on the near edge.
	node.draw_rect(Rect2(2, top_y, w - 4.0, top_h), Color("1a100a"))
	node.draw_rect(Rect2(6, top_y + 4.0, w - 12.0, top_h - 6.0), Color("5a3a24"))
	node.draw_rect(Rect2(6, top_y + 4.0, w - 12.0, 4.0), Color("7a5234"))
	node.draw_rect(Rect2(6, top_y + top_h - 6.0, w - 12.0, 4.0), Color("3a2418"))
	## Brass corner studs.
	for c in [Vector2(10, top_y + 8.0), Vector2(w - 16.0, top_y + 8.0)]:
		node.draw_rect(Rect2(c, Vector2(4, 4)), Color("c4a574"))


## Folded newspaper on the workbench (placeholder drawn shape; Pixel does final art).
## On the bench top in the door–Brag gap (post-flip solid frame ends 174; Brag left
## 186). Taller paper so it reads at a glance without covering either. Always-on
## plaque sits BELOW the paper on the bench front edge — never over Brag's dials,
## the door, its plaque, or its glow.
func _build_gazette() -> void:
	var hs = spots.get("Gazette", null)
	if not (hs is CabinHotspot):
		return
	var paper: CabinHotspot = hs as CabinHotspot
	paper.tag_key = "cabin.hot.gazette"
	paper.texture = null
	var art := Control.new()
	art.name = "Newspaper"
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.z_index = 0
	art.draw.connect(func() -> void: _draw_gazette_paper(art))
	paper.add_child(art)
	## Unread ribbon on the paper's top-right corner (inside the paper bounds).
	## Never on/above the plaque text.
	gazette_ribbon = Control.new()
	gazette_ribbon.name = "UnreadRibbon"
	gazette_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gazette_ribbon.z_index = 1
	var ribbon_sz := Vector2(10, 12)
	gazette_ribbon.size = ribbon_sz
	gazette_ribbon.position = Vector2(
		maxi(2.0, paper.size.x - ribbon_sz.x - 2.0),
		2.0
	)
	gazette_ribbon.draw.connect(func() -> void: _draw_unread_ribbon(gazette_ribbon))
	paper.add_child(gazette_ribbon)
	if paper._hit != null:
		paper.move_child(paper._hit, paper.get_child_count() - 1)
	## Smaller always-on plaque, directly under the paper on the bench front.
	var plaque_gap: float = 4.0
	var plaque: Control = _add_plaque(
		"Gazette",
		"cabin.hot.gazette",
		paper.position.x + paper.size.x * 0.5,
		paper.position.y + paper.size.y + plaque_gap,
		Vector2.ZERO,
		12
	)
	if plaque != null:
		## Pin under the paper (bench front edge), centered on the paper.
		plaque.position.y = paper.position.y + paper.size.y + plaque_gap
		plaque.position.x = paper.position.x + paper.size.x * 0.5 - plaque.size.x * 0.5
		## Clear the door solid frame + soft glow (~183 native) and the hanging sign.
		var door_clear_x: float = 184.0 * PX
		if plaque.position.x < door_clear_x:
			plaque.position.x = door_clear_x
		if dw_sign != null:
			var sign_right: float = dw_sign.position.x + dw_sign.size.x
			if plaque.position.x < sign_right + 4.0:
				plaque.position.x = sign_right + 4.0
		## Never cover Brag — keep entirely below Brag's body, and prefer left of it.
		var brag = spots.get("BragOMeter", null)
		if brag != null:
			var brag_left: float = brag.position.x
			var brag_bottom: float = brag.position.y + brag.size.y
			## Bench-front Y wins over squeezing into the narrow door–Brag X gap.
			if plaque.position.y < brag_bottom + 2.0:
				plaque.position.y = brag_bottom + 2.0
			if plaque.position.x + plaque.size.x > brag_left - 2.0:
				plaque.position.x = maxf(door_clear_x, brag_left - plaque.size.x - 2.0)
			## If still wider than the gap, stay below Brag and clear of the door glow.
			if plaque.position.x + plaque.size.x > brag_left:
				plaque.position.x = door_clear_x
				if plaque.position.y < brag_bottom + 2.0:
					plaque.position.y = brag_bottom + 2.0
	refresh_gazette_ribbon()


func _draw_gazette_paper(node: Control) -> void:
	var w: float = node.size.x
	var h: float = node.size.y
	## Soft shadow on the bench top.
	node.draw_rect(Rect2(4, h - 5.0, w - 5.0, 5.0), Color(0.05, 0.03, 0.02, 0.4))
	## Folded stack: cream pages, dark oak edge. Masthead is dark oak (not red).
	node.draw_rect(Rect2(2, 3, w - 4.0, h - 6.0), Color("1a100a"))
	node.draw_rect(Rect2(4, 5, w - 8.0, h - 10.0), Color("e8dcc4"))
	node.draw_rect(Rect2(4, 5, w - 8.0, 7.0), Color("5a3a24"))
	## Fold crease.
	node.draw_rect(Rect2(w * 0.5 - 1.0, 8.0, 2.0, h - 16.0), Color("c4b49a"))
	## Ink lines so it reads as print at a glance.
	for i in 3:
		var y: float = 18.0 + float(i) * 10.0
		if y + 3.0 >= h - 8.0:
			break
		node.draw_rect(Rect2(8, y, w * 0.34, 3.0), Color(0.23, 0.14, 0.08, 0.55))
		node.draw_rect(Rect2(w * 0.55, y, w * 0.3, 3.0), Color(0.23, 0.14, 0.08, 0.45))
	## Brass corner pin (bottom-left — top-right is reserved for the unread ribbon).
	node.draw_rect(Rect2(8, h - 14.0, 4, 4), Color("c4a574"))


func _draw_unread_ribbon(node: Control) -> void:
	var w: float = node.size.x
	var h: float = node.size.y
	## Small red marker tucked on the paper's corner — never drawn on the plaque.
	node.draw_rect(Rect2(1, 1, w - 2.0, h - 2.0), Color("a01818"))
	node.draw_rect(Rect2(1, 1, w - 2.0, 3.0), Color("d04040"))
	node.draw_rect(Rect2(w - 4.0, 1, 3.0, h - 2.0), Color("7a1010"))


func refresh_gazette_ribbon() -> void:
	if gazette_ribbon == null:
		return
	var unread := false
	if cabin != null and cabin.has_method("gazette_has_unread"):
		unread = bool(cabin.gazette_has_unread())
	gazette_ribbon.visible = unread


## Small wooden feedback box on the upper-right wall (post-flip), near the hanging lamp.
## Placeholder drawn shape; Pixel does final art. Always-on plaque sits under the box —
## clear of the lamp, Study door, Dummy, Matchup table, and Gazette.
func _build_feedback_box() -> void:
	var hs = spots.get("FeedbackBox", null)
	if not (hs is CabinHotspot):
		return
	var box: CabinHotspot = hs as CabinHotspot
	box.tag_key = "cabin.hot.feedback_box"
	box.texture = null
	var art := Control.new()
	art.name = "WoodBox"
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.z_index = 0
	art.draw.connect(func() -> void: _draw_feedback_box(art))
	box.add_child(art)
	if box._hit != null:
		box.move_child(box._hit, box.get_child_count() - 1)
	## Always-on plaque under the box. Keep clear of the lamp body and Study door plaque.
	var plaque_gap: float = 6.0
	var plaque: Control = _add_plaque(
		"FeedbackBox",
		"cabin.hot.feedback_box",
		box.position.x + box.size.x * 0.5,
		box.position.y + box.size.y + plaque_gap,
		Vector2.ZERO,
		12
	)
	if plaque != null:
		plaque.position.y = box.position.y + box.size.y + plaque_gap
		plaque.position.x = box.position.x + box.size.x * 0.5 - plaque.size.x * 0.5
		## Never cover the hanging lamp (room px).
		if lamp != null:
			var lamp_r := Rect2(lamp.position, lamp.size)
			var plaque_r := Rect2(plaque.position, plaque.size)
			if plaque_r.intersects(lamp_r):
				plaque.position.y = lamp.position.y + lamp.size.y + 4.0
		## Stay left of the Study door hit and its name plaque.
		var door = spots.get("BackDoor", null)
		if door != null:
			var door_left: float = door.position.x
			if door._hit != null:
				door_left = door.position.x + door._hit.position.x
			if plaque.position.x + plaque.size.x > door_left - 4.0:
				plaque.position.x = door_left - plaque.size.x - 4.0
		var door_plaque: Control = cozy.get("PlaqueBackDoor", null) as Control
		if door_plaque != null:
			var dp_r := Rect2(door_plaque.position, door_plaque.size)
			var pr := Rect2(plaque.position, plaque.size)
			if pr.intersects(dp_r):
				plaque.position.y = minf(plaque.position.y, door_plaque.position.y - plaque.size.y - 4.0)


func _draw_feedback_box(node: Control) -> void:
	var w: float = node.size.x
	var h: float = node.size.y
	## Soft wall shadow.
	node.draw_rect(Rect2(3, 4, w - 4.0, h - 4.0), Color(0.05, 0.03, 0.02, 0.4))
	## Outer oak frame + warm wood face (same cabin palette as Matchup / Gazette).
	node.draw_rect(Rect2(0, 0, w, h), Color("1a100a"))
	node.draw_rect(Rect2(3, 3, w - 6.0, h - 6.0), Color("5a3a24"))
	node.draw_rect(Rect2(3, 3, w - 6.0, 5.0), Color("7a5234"))
	node.draw_rect(Rect2(3, h - 8.0, w - 6.0, 5.0), Color("3a2418"))
	## Mail slot (dark oak slit) so it reads as a feedback drop-box.
	var slot_w: float = maxf(18.0, w * 0.55)
	var slot_x: float = (w - slot_w) * 0.5
	var slot_y: float = h * 0.38
	node.draw_rect(Rect2(slot_x - 2.0, slot_y - 2.0, slot_w + 4.0, 10.0), Color("1a100a"))
	node.draw_rect(Rect2(slot_x, slot_y, slot_w, 6.0), Color("2a1810"))
	node.draw_rect(Rect2(slot_x, slot_y, slot_w, 2.0), Color("c4a574"))
	## Brass corner studs + a tiny hinged latch hint on the right.
	for c in [
		Vector2(8, 8),
		Vector2(w - 12.0, 8),
		Vector2(8, h - 12.0),
		Vector2(w - 12.0, h - 12.0),
	]:
		node.draw_rect(Rect2(c, Vector2(4, 4)), Color("c4a574"))
	node.draw_rect(Rect2(w - 14.0, h * 0.55, 6.0, 10.0), Color("c4a574"))
	node.draw_rect(Rect2(w - 12.0, h * 0.55 + 3.0, 2.0, 4.0), Color("1a100a"))


func _build_designed_with_entry() -> void:
	var door = spots.get("CodesignerDoor", null)
	if door is CabinHotspot:
		var at: Vector2 = (door as CabinHotspot).origin_native * PX
		var door_sz: Vector2 = (door as CabinHotspot).size_native * PX
		## A stone frame with candle-warm light around the door, drawn behind it.
		dw_frame = Control.new()
		dw_frame.name = "DesignedWithFrame"
		dw_frame.position = at - Vector2(16, 20)
		dw_frame.size = door_sz + Vector2(32, 20)
		dw_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dw_frame.z_index = 2
		dw_frame.draw.connect(_draw_dw_frame)
		add_child(dw_frame)
		## The hanging sign: dark wood, bright brass edge, cream words. Cabin slice 3: it
		## hangs from two short chains just under the pegboard, clear of it, over the door.
		var sign_sz := Vector2(236, 44)
		dw_sign = Control.new()
		dw_sign.name = "DesignedWithSign"
		dw_sign.position = Vector2(roundf(at.x + door_sz.x * 0.5 - sign_sz.x * 0.5), PEGBOARD.end.y + 4.0)
		dw_sign.size = sign_sz
		dw_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dw_sign.z_index = 5
		dw_sign.draw.connect(_draw_dw_sign)
		add_child(dw_sign)
		dw_sign.add_child(_sign_label(_dw_title(), 20, sign_sz))


func _draw_dw_frame() -> void:
	var w: float = dw_frame.size.x
	var h: float = dw_frame.size.y
	## Warm light around the frame and across the floor in front of it.
	for i in 3:
		var g: float = 12.0 + float(2 - i) * 12.0
		dw_frame.draw_rect(Rect2(-g, -g, w + g * 2.0, h + g), Color(1.0, 0.78, 0.40, 0.07 + 0.03 * float(i)))
	for i in 3:
		dw_frame.draw_rect(Rect2(-8.0 + i * 12.0, h + i * 8.0, w + 16.0 - i * 24.0, 8), Color(1.0, 0.78, 0.40, 0.16 - 0.04 * float(i)))
	## Stone posts and lintel with a brass inner edge.
	dw_frame.draw_rect(Rect2(0, 0, w, h), Color("2e2a26"))
	dw_frame.draw_rect(Rect2(4, 4, w - 8, h - 4), Color("7a746a"))
	dw_frame.draw_rect(Rect2(4, 4, w - 8, 4), Color("a39c90"))
	dw_frame.draw_rect(Rect2(4, 4, 4, h - 4), Color("a39c90"))
	for y in [56.0, 120.0, 184.0, 244.0]:
		dw_frame.draw_rect(Rect2(4, y, 8, 4), Color("4e4942"))
		dw_frame.draw_rect(Rect2(w - 12, y + 28.0, 8, 4), Color("4e4942"))
	dw_frame.draw_rect(Rect2(12, 16, w - 24, h - 16), Color("e0aa3e"))
	dw_frame.draw_rect(Rect2(16, 20, w - 32, h - 20), Color("2a1608"))


func _draw_dw_sign() -> void:
	var w: float = dw_sign.size.x
	var h: float = dw_sign.size.y
	## Two short chain links up to the wall under the pegboard.
	for x in [28.0, w - 32.0]:
		dw_sign.draw_rect(Rect2(x, -4, 4, 4), Color("e0aa3e"))
	dw_sign.draw_rect(Rect2(0, 4, w, h - 8), Color("1a100a"))
	dw_sign.draw_rect(Rect2(4, 0, w - 8, h), Color("1a100a"))
	dw_sign.draw_rect(Rect2(4, 4, w - 8, h - 8), Color("f0c84a"))
	dw_sign.draw_rect(Rect2(8, 8, w - 16, h - 16), Color("4a2c16"))
	dw_sign.draw_rect(Rect2(8, 8, w - 16, 4), Color("6b4226"))
	for c in [Vector2(12, 12), Vector2(w - 16, 12), Vector2(12, h - 16), Vector2(w - 16, h - 16)]:
		dw_sign.draw_rect(Rect2(c, Vector2(4, 4)), Color("f0c84a"))


func _refresh_doors() -> void:
	var loft_open: bool = cabin != null and cabin.is_room_unlocked("loft")
	## Ladder sits on the LEFT after the cabin flip.
	var lad = spots.get("Ladder", null)
	if lad is CabinHotspot:
		lad.tag_key = "cabin.hot.door_loft" if loft_open else "cabin.hot.door_locked"
		_plaque_text("Ladder", "cabin.hot.door_loft", loft_open)
		lad.set_locked(not loft_open, KIT.load_tex("doors/ladder_locked.png"))
		lad.flip_h = true
		if loft_open:
			lad.locked_tex = null
			lad.hover_tex = KIT.load_tex("doors/ladder_hover.png")
			var opened: Texture2D = KIT.load_tex("doors/ladder_open.png")
			if lad.hover_tex == null:
				lad.hover_tex = opened
			lad.set_idle_tex(opened)
	var back = spots.get("BackDoor", null)
	if back is CabinHotspot:
		back.tag_key = "cabin.hot.back_study"
	var sign = spots.get("SignLoft", null)
	if sign is CanvasItem:
		sign.visible = true
		sign.z_index = 5
	## Co-Designer Credits doorway — always open once the workshop is reachable.
	var cd = spots.get("CodesignerDoor", null)
	if cd is CabinHotspot:
		cd.tag_key = "cabin.hot.designed_with"
		cd.locked_tex = null
		cd.set_locked(false, null)
		var closed_cd: Texture2D = KIT.load_tex("doors/side_door_closed.png")
		cd.hover_tex = KIT.load_tex("doors/side_door_hover.png")
		if cd.hover_tex == null:
			cd.hover_tex = closed_cd
		cd.set_idle_tex(closed_cd)
	var dw = spots.get("DesignedWith", null)
	if dw is CabinHotspot:
		dw.tag_key = "cabin.hot.designed_with"
	var mt = spots.get("MatchupTable", null)
	if mt is CabinHotspot:
		mt.tag_key = "cabin.hot.matchup"
	var gz = spots.get("Gazette", null)
	if gz is CabinHotspot:
		gz.tag_key = "cabin.hot.gazette"
	var fb = spots.get("FeedbackBox", null)
	if fb is CabinHotspot:
		fb.tag_key = "cabin.hot.feedback_box"
	refresh_gazette_ribbon()
