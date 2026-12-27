extends "res://scripts/cabin/cabin_room.gd"
## Study: journal, will, left-hand drawer.

var drawer_glint: AnimatedSprite2D


func _build_special() -> void:
	## Room art is H-flipped (cabin left chain). Mirror native X: 420 - x - w.
	var flames: Array = extra.get("anchors", {}).get("study", {}).get("flame", [])
	for f in flames:
		if f is Array and f.size() >= 2:
			_candle(Vector2(420.0 - float(f[0]) - 6.0, float(f[1])))
	drawer_glint = KIT.anim_sprite(
		["fx/drawer_glint_f0.png", "fx/drawer_glint_f1.png", "fx/drawer_glint_f2.png", "fx/drawer_glint_f3.png", "fx/drawer_glint_f4.png"],
		"g", 1000.0 / 70.0, false, Vector2(420.0 - 211.0 - 12.0, 163)
	)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	drawer_glint.material = mat
	drawer_glint.z_index = 4
	add_child(drawer_glint)
	drawer_glint.visible = false
	drawer_glint.animation_finished.connect(_glint_wait)
	## Portrait sits above the desk glow. Lift it so the top of the frame
	## reads after the room flip; the sentence on the plate is unchanged.
	var portrait = spots.get("PortraitBig", null)
	if portrait is CanvasItem:
		(portrait as CanvasItem).modulate = Color(1.55, 1.38, 1.12)
	var drawer = spots.get("Drawer", null)
	if drawer is CanvasItem:
		(drawer as CanvasItem).modulate = Color(1.28, 1.18, 1.05)
	## Cabin slice 3: the Workshop sign sways, and both ways out carry their names.
	_sway_sign("SignWorkshop", "SideDoor", 0.8)
	_add_plaque("SideDoor", "cabin.hot.door_workshop", 104.0, 500.0)
	_add_plaque("BackDoor", "cabin.hot.back_main", 1592.0, 468.0)


func _glint_wait() -> void:
	if not drawer_glint.visible:
		return
	var t := get_tree().create_timer(randf_range(2.5, 4.0), true, true, true)
	t.timeout.connect(func() -> void:
		if drawer_glint.visible and drawer_glint.sprite_frames:
			drawer_glint.play("g")
	, CONNECT_ONE_SHOT)


func _refresh_doors() -> void:
	var shop_open: bool = cabin != null and cabin.is_room_unlocked("workshop")
	## After cabin flip: SideDoor is on the LEFT (further into the study chain).
	var side = spots.get("SideDoor", null)
	if side is CabinHotspot:
		side.tag_key = "cabin.hot.door_workshop" if shop_open else "cabin.hot.door_locked"
		side.set_locked(not shop_open, KIT.load_tex("doors/side_door_locked.png"))
		side.flip_h = true
		if shop_open:
			side.locked_tex = null
			side.hover_tex = KIT.load_tex("doors/side_door_hover.png")
			var closed: Texture2D = KIT.load_tex("doors/side_door_closed.png")
			if side.hover_tex == null:
				side.hover_tex = closed
			side.set_idle_tex(closed)
	_plaque_text("SideDoor", "cabin.hot.door_workshop", shop_open)
	var back = spots.get("BackDoor", null)
	if back is CabinHotspot:
		back.tag_key = "cabin.hot.back_main"
	var dr = spots.get("Drawer", null)
	if dr is CabinHotspot and cabin:
		if not cabin.ending_seen:
			dr.tag_key = "cabin.hot.drawer"
			dr.set_idle_tex(KIT.load_tex("props/desk_drawer.png"))
			dr.set_hover_tex(KIT.load_tex("props/desk_drawer_hover.png"))
			drawer_glint.visible = false
		elif not cabin.drawer_opened:
			dr.tag_key = "cabin.hot.drawer_ajar"
			dr.set_idle_tex(KIT.load_tex("props/desk_drawer_ajar.png"))
			var ajar_h: Texture2D = KIT.load_tex("props/desk_drawer_ajar_hover.png")
			dr.set_hover_tex(ajar_h if ajar_h else KIT.load_tex("props/desk_drawer_hover.png"))
			drawer_glint.visible = true
			if drawer_glint.sprite_frames and not drawer_glint.is_playing():
				drawer_glint.play("g")
		else:
			dr.tag_key = "cabin.hot.drawer_open"
			dr.set_idle_tex(KIT.load_tex("props/desk_drawer.png"))
			dr.set_hover_tex(KIT.load_tex("props/desk_drawer_hover.png"))
			drawer_glint.visible = false
	var j = spots.get("Journal", null)
	if j is CabinHotspot and cabin and cabin.has_method("journal_has_unread"):
		if cabin.journal_has_unread():
			j.set_idle_tex(KIT.load_tex("props/journal_new.png"))
			var jh: Texture2D = KIT.load_tex("props/journal_new_hover.png")
			j.set_hover_tex(jh if jh else KIT.load_tex("props/journal_hover.png"))
		else:
			j.set_idle_tex(KIT.load_tex("props/journal.png"))
			j.set_hover_tex(KIT.load_tex("props/journal_hover.png"))
