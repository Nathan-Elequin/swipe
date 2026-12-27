extends "res://scripts/cabin/cabin_room.gd"
## Workshop: dummy, Brag-o-Meter, patents, ladder.
## Cabin slice 2: the door to Designed with Friends has a lit stone frame and a hanging
## sign with its name, and the small cabinet under the patents carries a brass label, so
## the way into the hall is easy to spot.

const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const DW_TITLE_KEY := "cabin.designed_with.title"
const DW_TITLE := "Designed with Friends"

var brag_gear: AnimatedSprite2D
var dw_sign: Control
var dw_frame: Control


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
		## The hanging sign: dark wood, bright brass edge, cream words.
		var sign_sz := Vector2(236, 48)
		dw_sign = Control.new()
		dw_sign.name = "DesignedWithSign"
		dw_sign.position = Vector2(roundf(at.x + door_sz.x * 0.5 - sign_sz.x * 0.5), at.y - 20.0 - sign_sz.y - 12.0)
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
	## Two short chains down to the lintel.
	for x in [28.0, w - 32.0]:
		dw_sign.draw_rect(Rect2(x, h, 4, 12), Color("8a7020"))
		dw_sign.draw_rect(Rect2(x, h + 4, 4, 4), Color("e0aa3e"))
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
