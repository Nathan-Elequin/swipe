extends Control
## Locked Batch 1 + Batch 2 monster passive indicators (presentation only).
##
## Draws, without moving or resizing anything:
##  1. Dragon A        flame ring around Block while facing Dragon; Move-hover preview
##                     (ring + orange dotted link from Dragon to Block, Block number unchanged)
##  2. Magneton A      magnet badge + blue pull trail on the outer rim toward Magneton
##  3. Item-use badges round Harpy-A medallion, top-left of each eligible hotbar item, for
##                     every monster whose item-use reaction plays its slash portrait
##  4. Speed Demon A   green poison tube gauge + needle around the Moves badge
##  5. Bodyguard/Fairy A  wedge-edge ward frames + crest badges on protected neighbors
##  6. Bear Trap A+B   jaw badge + Move/Spin cue + hazard rim on the trap wedge
##  7. B.R.I.C.K.      padlock + chains on the dungeon deck, angry B.R.I.C.K. face on top
##
## Reads game state every frame; never writes gameplay state.

const PASSIVE_INDICATORS_B3 := preload("res://scripts/fx/passive_indicators_batch3.gd")
const DIR := "res://assets/ui/passive/"
const OUTLINE := Color("100e0c")
const FLAME := Color("f08a2a")
const MAGNET_BLUE := Color("6fb4ff")
const STEEL := Color("b0becf")
const STEEL_DK := Color("606e82")
const FAIRY := Color("cea0f0")
const FAIRY_GOLD := Color("f0ce78")
const HAZARD := Color("e8b048")
const WARN := Color("e2483c")
const LINK_RED := Color("e65050")
const CREAM := Color("f4e6cc")

## Monsters whose reaction to an item use plays their slash portrait.
## Bookworm is excluded on purpose (Paper Cut plays no slash portrait).
const ITEM_USE_FACING := ["harpy", "bushido", "amalgam", "scaredcrow"]
const ITEM_USE_ANY := ["goblin_queen"]
const QUIET_IDS := ["big_boulder", "recycler", "cursed_scroll", "pacemaker", "hex", "toll", "venom_veins", "croc_duster", "nebula", "ouroboros_band"]

var _main: Node = null
var _tex: Dictionary = {}
var _crest: Dictionary = {}
var _t: float = 0.0
## Last computed state, read by the self-test.
var state: Dictionary = {}
var _nitrous_hidden: bool = false
var batch3: Control = null


func setup(main: Node) -> void:
	_main = main
	name = "PassiveIndicators"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_as_relative = false
	z_index = 47
	texture_filter = TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_process(true)
	## Locked Batch 3 indicators ride in a companion overlay (same rules: read-only).
	var b3 := PASSIVE_INDICATORS_B3.new()
	add_child(b3)
	b3.setup(main)
	batch3 = b3


func _tex_of(file: String) -> Texture2D:
	if _tex.has(file):
		return _tex[file]
	var path := DIR + file
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	_tex[file] = t
	return t


func _process(delta: float) -> void:
	_t += delta
	var vp := get_viewport_rect().size
	if size != vp:
		size = vp
	position = Vector2.ZERO
	queue_redraw()


# ---------------------------------------------------------------- helpers

func _live() -> bool:
	if _main == null or not is_instance_valid(_main):
		return false
	var wv = _main.wheel_view
	if wv == null or not is_instance_valid(wv) or not wv.is_visible_in_tree():
		return false
	if bool(_main.get("_unlock_screen")):
		return false
	if _main.has_method("_cabin_up") and _main._cabin_up():
		return false
	var ph: String = str(_main.phase)
	return ph == "ready" or ph == "fighting" or ph == "spinning" or ph == "slaying"


func _wheel() -> Array:
	return _main.wheel if typeof(_main.wheel) == TYPE_ARRAY else []


func _alive(m) -> bool:
	if typeof(m) != TYPE_DICTIONARY:
		return false
	if str(m.get("kind", "monster")) != "monster":
		return false
	if int(m.get("hp", 0)) <= 0:
		return false
	if _main.has_method("_is_silenced") and _main._is_silenced(m):
		return false
	return true


func _seats_of(id: String) -> Array:
	var out: Array = []
	var w := _wheel()
	for i in w.size():
		if typeof(w[i]) == TYPE_DICTIONARY and str(w[i].get("card_id", "")) == id and _alive(w[i]):
			out.append(i)
	return out


func _facing_id() -> String:
	var f: int = int(_main.facing_index)
	var w := _wheel()
	if f < 0 or f >= w.size() or typeof(w[f]) != TYPE_DICTIONARY:
		return ""
	if not _alive(w[f]):
		return ""
	return str(w[f].get("card_id", ""))


func _mouse() -> Vector2:
	return get_global_mouse_position()


func _wheel_center() -> Vector2:
	return _main.wheel_view.hub_center_global()


func _wheel_radius() -> float:
	var wv = _main.wheel_view
	var s: float = wv.get_global_transform().get_scale().x
	return minf(wv.size.x, wv.size.y) * 0.5 * s


func _wedge_angles(i: int) -> Vector2:
	## (start, end) angles of seat i in global screen radians.
	var wv = _main.wheel_view
	var starts: PackedFloat32Array = wv._starts()
	if i < 0 or i >= starts.size():
		return Vector2.ZERO
	var a0: float = starts[i]
	return Vector2(a0, a0 + wv._span(i))


func _portrait(i: int) -> Vector2:
	return _main.wheel_view.slice_portrait_global(i)


func _draw_tex_center(tex: Texture2D, c: Vector2, scale_px: float = 1.0, tint: Color = Color.WHITE) -> Rect2:
	if tex == null:
		return Rect2(c, Vector2.ZERO)
	var sz: Vector2 = tex.get_size() * scale_px
	var r := Rect2((c - sz * 0.5).round(), sz)
	draw_texture_rect(tex, r, false, tint)
	return r


func _dotted(p0: Vector2, p1: Vector2, col: Color, step: float = 11.0, r: float = 2.0) -> void:
	var L := p0.distance_to(p1)
	var n: int = maxi(1, int(L / step))
	for i in n + 1:
		var p := p0.lerp(p1, float(i) / float(n))
		draw_rect(Rect2(p - Vector2(r + 1, r + 1), Vector2(2 * r + 2, 2 * r + 2)), OUTLINE)
	for i in n + 1:
		var p := p0.lerp(p1, float(i) / float(n))
		draw_rect(Rect2(p - Vector2(r, r), Vector2(2 * r, 2 * r)), col)


func _dotted_curve(pts: PackedVector2Array, col: Color, step: float = 12.0, r: float = 2.5) -> void:
	if pts.size() < 2:
		return
	var samples := PackedVector2Array()
	var carry := 0.0
	samples.append(pts[0])
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var seg := a.distance_to(b)
		var d := step - carry
		while d <= seg:
			samples.append(a.lerp(b, d / seg))
			d += step
		carry = seg - (d - step)
	for p in samples:
		draw_rect(Rect2(p - Vector2(r + 1, r + 1), Vector2(2 * r + 2, 2 * r + 2)), OUTLINE)
	for p in samples:
		draw_rect(Rect2(p - Vector2(r, r), Vector2(2 * r, 2 * r)), col)


func _arc_band(c: Vector2, r_in: float, r_out: float, a0: float, a1: float, col: Color, outline: bool = true) -> void:
	## Filled ring sector. Angles in radians, screen space.
	var span := a1 - a0
	if span <= 0.0:
		return
	var steps: int = maxi(4, int(ceil(span / 0.06)))
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for k in steps + 1:
		var a := a0 + span * float(k) / float(steps)
		var d := Vector2.from_angle(a)
		outer.append(c + d * r_out)
		inner.append(c + d * r_in)
	var poly := PackedVector2Array()
	poly.append_array(outer)
	for k in range(inner.size() - 1, -1, -1):
		poly.append(inner[k])
	if outline:
		var ol := PackedVector2Array()
		ol.append_array(poly)
		ol.append(poly[0])
		draw_polyline(ol, OUTLINE, 3.0)
	draw_colored_polygon(poly, col)


func _radial_edge(c: Vector2, ang: float, r0: float, r1: float, thick: float, col: Color) -> void:
	var d := Vector2.from_angle(ang)
	draw_line(c + d * r0, c + d * r1, OUTLINE, thick + 2.0)
	draw_line(c + d * r0, c + d * r1, col, thick)


func _crest_badge(kind: String) -> Texture2D:
	if _crest.has(kind):
		return _crest[kind]
	var icon := _tex_of("bodyguard_crest_shield.png" if kind == "bg" else "fairy_crest_wings.png")
	var d := 28
	var S := d + 2
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rim := Color("bec8d6") if kind == "bg" else FAIRY_GOLD
	var fill := Color("282e3a") if kind == "bg" else Color("3a2448")
	var c := float(S - 1) * 0.5
	var r := float(d) * 0.5
	for y in S:
		for x in S:
			var dist := Vector2(float(x) - c, float(y) - c).length()
			if dist <= r:
				img.set_pixel(x, y, OUTLINE)
			if dist <= r - 1.2:
				img.set_pixel(x, y, rim)
			if dist <= r - 3.0:
				img.set_pixel(x, y, fill)
	var badge := ImageTexture.create_from_image(img)
	if icon != null:
		var ii := icon.get_image()
		if ii != null:
			ii = ii.duplicate()
			if ii.is_compressed():
				ii.decompress()
			ii.convert(Image.FORMAT_RGBA8)
			var used := ii.get_used_rect()
			if used.size.x > 0:
				ii = ii.get_region(used)
			var want := float(d - 9)
			var s := want / float(maxi(ii.get_width(), ii.get_height()))
			ii.resize(maxi(1, int(round(ii.get_width() * s))), maxi(1, int(round(ii.get_height() * s))), Image.INTERPOLATE_NEAREST)
			img.blend_rect(ii, Rect2i(Vector2i.ZERO, ii.get_size()), Vector2i(int(round(c - ii.get_width() * 0.5)), int(round(c - ii.get_height() * 0.5))))
			badge = ImageTexture.create_from_image(img)
	_crest[kind] = badge
	return badge


# ---------------------------------------------------------------- state

func _move_hover_dir() -> int:
	for pair in [[_main.btn_move_left, 1], [_main.btn_move_right, -1]]:
		var b = pair[0]
		if b != null and is_instance_valid(b) and b.has_method("pointer_over") and b.pointer_over():
			return int(pair[1])
	return 0


func _spin_hovered() -> bool:
	var b = _main.btn_spin
	if b == null or not is_instance_valid(b) or not b.is_visible_in_tree():
		return false
	return b.get_global_rect().has_point(_mouse())


func _neighbor(dir: int) -> int:
	if _main.has_method("_live_neighbor_seat"):
		return int(_main._live_neighbor_seat(int(_main.facing_index), dir))
	return -1


func _cards() -> Array:
	var out: Array = []
	var hb = _main.hotbar_box
	if hb == null:
		return out
	for node in hb.get_children():
		if node is Control and node.visible and "uid" in node and node.has_method("set_decay_warn"):
			out.append(node)
	return out


func _item_by_uid(uid: int) -> Dictionary:
	for it in _main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and int(it.get("uid", -1)) == uid:
			return it
	return {}


func _stoned(it: Dictionary) -> bool:
	return bool(it.get("petrified", false)) or int(it.get("petrify_n", 0)) > 0 or bool(it.get("basilisk_stone", false))


func _counts_as_use(it: Dictionary) -> bool:
	if _main.has_method("_clicked_item_counts_as_use"):
		return _main._clicked_item_counts_as_use(it)
	return true


func _kind_of(it: Dictionary) -> String:
	if _main.has_method("_ops_of"):
		return str(_main._ops_of(it).get("kind", ""))
	return ""


## Which monsters would answer using this item: [{id, seat}].
func item_use_triggers(it: Dictionary) -> Array:
	var out: Array = []
	if it.is_empty() or bool(it.get("spent", false)):
		return out
	var w := _wheel()
	if _stoned(it):
		## Crystal Warden: a Frozen item can be clicked into a Medium Shard.
		if _main.has_method("_crystal_warden_aura_active") and _main._crystal_warden_aura_active():
			var seats := _seats_of("crystal_warden")
			if not seats.is_empty():
				out.append({"id": "crystal_warden", "seat": int(seats[0])})
		return out
	if _main.has_method("_oligarch_locks_item") and _main._oligarch_locks_item(it):
		var os := _seats_of("oligarch")
		if not os.is_empty():
			out.append({"id": "oligarch", "seat": int(os[0])})
	var cid := str(it.get("card_id", ""))
	var counts := _counts_as_use(it)
	var loud := counts and not QUIET_IDS.has(cid)
	var spent_or_magnet := true  # the badge is a reminder; the click itself decides later
	var f: int = int(_main.facing_index)
	var fid := _facing_id()
	if counts and ITEM_USE_FACING.has(fid) and spent_or_magnet:
		out.append({"id": fid, "seat": f})
	if loud:
		for qi in _seats_of("goblin_queen"):
			out.append({"id": "goblin_queen", "seat": int(qi)})
	## Basilisk Stone Gaze: using a Gazed item Freezes the other Gazed items (slash portrait).
	var gaze: Array = it.get("gaze_ids", []) if typeof(it.get("gaze_ids", [])) == TYPE_ARRAY else []
	if counts and not gaze.is_empty():
		var others := false
		for o in _main.hotbar:
			if typeof(o) != TYPE_DICTIONARY or int(o.get("uid", -1)) == int(it.get("uid", -2)):
				continue
			var og: Array = o.get("gaze_ids", []) if typeof(o.get("gaze_ids", [])) == TYPE_ARRAY else []
			if not og.is_empty() and not bool(o.get("basilisk_stone", false)):
				others = true
		var bs := _seats_of("basilisk")
		if others and not bs.is_empty():
			out.append({"id": "basilisk", "seat": int(bs[0])})
	return out


func compute_state() -> Dictionary:
	var st := {
		"live": _live(),
		"dragon_ring": false,
		"dragon_preview": false,
		"magneton": [],
		"speed_demon": false,
		"speed_fill": 0,
		"wards": [],
		"bear_traps": [],
		"bear_trap_hot": false,
		"brick": false,
		"item_badges": {},
	}
	if not st.live:
		return st
	var w := _wheel()
	var f: int = int(_main.facing_index)
	var spinning: bool = str(_main.phase) == "spinning"
	# Dragon
	var dragons := _seats_of("dragon")
	if not dragons.is_empty() and not spinning:
		if _facing_id() == "dragon":
			st.dragon_ring = true
		var md := _move_hover_dir()
		if md != 0:
			var dest := _neighbor(md)
			if dest >= 0 and dragons.has(dest) and dest != f:
				st.dragon_preview = true
				st.dragon_preview_seat = dest
	# Magneton
	if _main.has_method("_magneton_active_seats"):
		st.magneton = Array(_main._magneton_active_seats())
	else:
		st.magneton = _seats_of("magneton")
	# Speed Demon
	st.speed_demon = _main.has_method("_speed_demon_living") and _main._speed_demon_living()
	st.speed_fill = maxi(0, int(_main.moves_left))
	# Bodyguard / Fairy protected neighbors
	var n := w.size()
	for i in n:
		if typeof(w[i]) != TYPE_DICTIONARY:
			continue
		var cid := str(w[i].get("card_id", ""))
		if (cid != "bodyguard" and cid != "fairy") or not _alive(w[i]):
			continue
		for off in [-1, 1]:
			var j: int = (i + off + n) % n
			if typeof(w[j]) != TYPE_DICTIONARY or str(w[j].get("kind", "")) != "monster" or int(w[j].get("hp", 0)) <= 0:
				continue
			st.wards.append({"seat": j, "kind": "bg" if cid == "bodyguard" else "fy", "from": i})
	# Bear Trap
	for i in n:
		if typeof(w[i]) == TYPE_DICTIONARY and str(w[i].get("card_id", "")) == "bear_trap" and str(w[i].get("kind", "")) == "monster" and int(w[i].get("hp", 0)) > 0:
			st.bear_traps.append(i)
	if not st.bear_traps.is_empty():
		var md2 := _move_hover_dir()
		if _spin_hovered():
			st.bear_trap_hot = true
		elif md2 != 0:
			st.bear_trap_hot = true
	# B.R.I.C.K.
	st.brick = _main.has_method("_brick_blocks_entry") and _main._brick_blocks_entry()
	# Item-use badges
	if str(_main.phase) == "fighting":
		for card in _cards():
			var it := _item_by_uid(int(card.uid))
			var trig := item_use_triggers(it)
			if not trig.is_empty():
				st.item_badges[int(card.uid)] = trig
	return st


# ---------------------------------------------------------------- draw

func _draw() -> void:
	state = compute_state()
	_sync_nitrous()
	if not bool(state.live):
		return
	_draw_wards()
	_draw_bear_traps()
	_draw_magneton()
	_draw_dragon()
	_draw_speed_demon()
	_draw_brick()
	_draw_item_badges()


func _sync_nitrous() -> void:
	## The gauge replaces the resting poison droplet. Keep the droplet's own logic
	## (self-tests read it) but hide its resting picture; its resolve flight still shows.
	var nd = _main.nitrous_drop if _main != null and "nitrous_drop" in _main else null
	if nd == null or not is_instance_valid(nd):
		return
	var hide: bool = bool(state.get("live", false)) and bool(state.get("speed_demon", false)) and not bool(nd.get("_resolving"))
	if hide:
		nd.modulate.a = 0.0
		_nitrous_hidden = true
	elif _nitrous_hidden:
		if nd.has_method("is_active") and nd.is_active():
			nd.modulate.a = 1.0
		_nitrous_hidden = false


func _draw_dragon() -> void:
	if not (bool(state.dragon_ring) or bool(state.dragon_preview)):
		return
	var ta = _main.take_arc
	if ta == null or not ta.has_method("block_pip_global"):
		return
	var c: Vector2 = ta.block_pip_global()
	var ring := _tex_of("dragon_flame_ring.png")
	var pulse := 1.0 + 0.04 * sin(_t * 5.0)
	_draw_tex_center(ring, c + Vector2(0, -12), 1.9 * pulse, Color(1, 1, 1, 0.85 if bool(state.dragon_preview) and not bool(state.dragon_ring) else 1.0))
	if bool(state.dragon_preview):
		var seat: int = int(state.get("dragon_preview_seat", -1))
		if seat >= 0:
			var from := _portrait(seat)
			var dist := from.distance_to(c)
			var dir := (c - from).normalized()
			var start_off := minf(44.0, dist * 0.3)
			var end_off := minf(50.0, dist * 0.35)
			if dist > start_off + end_off + 6.0:
				_dotted(from + dir * start_off, c - dir * end_off, FLAME, 12.0, 2.5)
			else:
				## Dragon sits right above Block: short dotted link beside the flame ring.
				var side := Vector2(-dir.y, dir.x) * 58.0
				_dotted(from + side * 0.8 + dir * 30.0, c + side, FLAME, 11.0, 2.5)


func _magnet_pull_dirs(seat: int) -> Array:
	## Directions (in seat steps) along which the wheel is pulled toward Magneton.
	var f: int = int(_main.facing_index)
	var n := _wheel().size()
	if n <= 0 or f < 0:
		return []
	if seat == f:
		return []
	var cw: int = (seat - f + n) % n
	var ccw: int = (f - seat + n) % n
	var out: Array = []
	if cw <= ccw:
		out.append(1)
	if ccw <= cw:
		out.append(-1)
	return out


func _draw_magneton() -> void:
	var seats: Array = state.magneton
	if seats.is_empty():
		return
	var c := _wheel_center()
	var R := _wheel_radius()
	var badge := _tex_of("magneton_magnet_badge.png")
	var f: int = int(_main.facing_index)
	for s_v in seats:
		var s: int = int(s_v)
		var ang := _wedge_angles(s)
		var mid := (ang.x + ang.y) * 0.5
		var bp := c + Vector2.from_angle(mid) * (R + 24.0)
		_draw_tex_center(badge, bp, 1.35)
		if s == f or f < 0:
			continue
		## Trail runs along the outside of the rim from the facing side (bottom)
		## toward Magneton, growing as it nears the magnet, ending in an arrow head.
		var face_ang := PI * 0.5
		var delta_ang := wrapf(mid - face_ang, -PI, PI)
		if absf(delta_ang) < 0.05:
			continue
		var dir_sign := signf(delta_ang)
		var a_from := face_ang + dir_sign * 0.62
		var a_to := mid - dir_sign * 0.24
		if (a_to - a_from) * dir_sign <= 0.05:
			a_from = a_to - dir_sign * 0.3
		var span := absf(a_to - a_from)
		var cnt: int = maxi(3, int(span / 0.13))
		var pts := PackedVector2Array()
		for k in cnt + 1:
			var a2 := lerpf(a_from, a_to, float(k) / float(cnt))
			pts.append(c + Vector2.from_angle(a2) * (R + 24.0))
		for k in pts.size():
			var p := pts[k]
			var sz := 2.5 + 2.5 * float(k) / float(maxi(1, pts.size() - 1))
			draw_rect(Rect2((p - Vector2(sz + 1, sz + 1)).round(), Vector2(2 * sz + 2, 2 * sz + 2)), OUTLINE)
		for k in pts.size():
			var p := pts[k]
			var sz := 2.5 + 2.5 * float(k) / float(maxi(1, pts.size() - 1))
			draw_rect(Rect2((p - Vector2(sz, sz)).round(), Vector2(2 * sz, 2 * sz)), MAGNET_BLUE)
		## Arrow head pointing along the rim toward the magnet badge.
		var tip_ang := mid - dir_sign * 0.15
		var tip := c + Vector2.from_angle(tip_ang) * (R + 24.0)
		var tang := Vector2.from_angle(tip_ang) * dir_sign
		tang = Vector2(-sin(tip_ang), cos(tip_ang)) * dir_sign
		var nrm := Vector2.from_angle(tip_ang)
		var head := PackedVector2Array([tip + tang * 10.0, tip - tang * 4.0 + nrm * 8.0, tip - tang * 4.0 - nrm * 8.0])
		var hl := PackedVector2Array(head)
		hl.append(head[0])
		draw_polyline(hl, OUTLINE, 4.0)
		draw_colored_polygon(head, MAGNET_BLUE)


func _draw_speed_demon() -> void:
	if not bool(state.speed_demon):
		return
	if not _main.has_method("_moves_count_pos"):
		return
	var c: Vector2 = _main._moves_count_pos()
	if c == Vector2.ZERO:
		return
	var mv: int = int(state.speed_fill)
	var tex := _tex_of("speed_demon_gauge_fill_%d.png" % clampi(mv, 0, 4))
	var k := 1.6
	_draw_tex_center(tex, c, k)
	## Needle at the end of the fill. Angles: 0 = 12 o'clock, clockwise; start 215, sweep 290.
	var frac := clampf(float(mv) / 4.0, 0.0, 1.0)
	var a_deg := 215.0 + 290.0 * frac
	var th := deg_to_rad(a_deg)
	var dir := Vector2(sin(th), -cos(th))
	var r0 := 45.0
	var r1 := 60.0
	draw_line(c + dir * r0, c + dir * r1, OUTLINE, 5.0)
	draw_line(c + dir * r0, c + dir * r1, CREAM, 3.0)
	var tip := c + dir * r1
	draw_rect(Rect2(tip - Vector2(3, 3), Vector2(6, 6)), OUTLINE)
	draw_rect(Rect2(tip - Vector2(2, 2), Vector2(4, 4)), WARN)


func _draw_wards() -> void:
	var wards: Array = state.wards
	if wards.is_empty():
		return
	var c := _wheel_center()
	var R := _wheel_radius()
	var drawn: Dictionary = {}
	for w_v in wards:
		var w: Dictionary = w_v
		var seat: int = int(w.seat)
		var kind: String = str(w.kind)
		var key := "%d:%s" % [seat, kind]
		if drawn.has(key):
			continue
		drawn[key] = true
		var ang := _wedge_angles(seat)
		var inset := 0.05
		var col := STEEL if kind == "bg" else FAIRY
		var accent := STEEL_DK if kind == "bg" else FAIRY_GOLD
		var thick := 7.0
		## If both protect the same seat, stack Fairy just inside Bodyguard.
		var r_out := R - 4.0
		if kind == "fy" and drawn.has("%d:bg" % seat):
			r_out -= thick + 2.0
		_arc_band(c, r_out - thick, r_out, ang.x + inset, ang.y - inset, col)
		_arc_band(c, r_out - thick, r_out - thick + 2.0, ang.x + inset, ang.y - inset, accent, false)
		for e in [ang.x, ang.y]:
			_radial_edge(c, float(e), R - 40.0, R - 4.0, 4.0 if kind == "bg" else 3.0, accent)
		var p := _portrait(seat)
		var off := Vector2(44, -40) if kind == "bg" else Vector2(44, -40)
		if drawn.has("%d:%s" % [seat, "bg" if kind == "fy" else "fy"]):
			off = Vector2(-46, -40)
		_draw_tex_center(_crest_badge(kind), p + off)


func _draw_bear_traps() -> void:
	var traps: Array = state.bear_traps
	if traps.is_empty():
		return
	var hot: bool = bool(state.bear_trap_hot)
	var c := _wheel_center()
	var R := _wheel_radius()
	for t_v in traps:
		var i: int = int(t_v)
		var ang := _wedge_angles(i)
		_arc_band(c, R - 11.0, R - 4.0, ang.x + 0.05, ang.y - 0.05, WARN if hot else HAZARD)
		var p := _portrait(i)
		var jaw := _tex_of("bear_trap_jaw_shut.png" if hot else "bear_trap_jaw_open.png")
		_draw_tex_center(jaw, p + Vector2(56, -38), 1.25 if hot else 1.1)
		## Move + Spin cue, tucked under the jaw badge (clear of the name plate).
		var cue := p + Vector2(56, -6)
		var s := 6.0
		var ax := cue.x - 30.0
		var tri := PackedVector2Array([Vector2(ax - s, cue.y - s), Vector2(ax + s, cue.y), Vector2(ax - s, cue.y + s)])
		var tri2 := PackedVector2Array([Vector2(ax + s + 2, cue.y - s), Vector2(ax - s + 2, cue.y), Vector2(ax + s + 2, cue.y + s)])
		for t in [tri, tri2]:
			var tl := PackedVector2Array(t)
			tl.append(t[0])
			draw_polyline(tl, OUTLINE, 3.0)
		draw_colored_polygon(tri, CREAM)
		draw_colored_polygon(tri2, CREAM)
		var sc := cue + Vector2(26, 0)
		draw_arc(sc, 8.0, 0.0, TAU, 20, OUTLINE, 5.0)
		draw_arc(sc, 8.0, 0.0, TAU, 20, CREAM, 2.5)
		var ah := PackedVector2Array([sc + Vector2(6, -4), sc + Vector2(13, 0), sc + Vector2(6, 3)])
		draw_colored_polygon(ah, CREAM)
		if hot:
			draw_arc(p, 58.0, 0.0, TAU, 40, OUTLINE, 6.0)
			draw_arc(p, 58.0, 0.0, TAU, 40, WARN, 3.0)


func _draw_brick() -> void:
	if not bool(state.brick):
		return
	var deck = _main.dungeon_deck_ui
	if deck == null or not is_instance_valid(deck) or not deck.is_visible_in_tree():
		return
	var face: Rect2 = deck.face_global_rect() if deck.has_method("face_global_rect") else deck.get_global_rect()
	var chain := _tex_of("brick_chain.png")
	var lock := _tex_of("brick_padlock.png")
	var angry := _tex_of("brick_angry_face.png")
	var x0 := face.position.x
	var y0 := face.position.y
	var x1 := face.end.x
	var y1 := face.end.y
	for diag in [[Vector2(x0 - 6, y0 + 30), Vector2(x1 + 8, y1 - 36)], [Vector2(x0 - 6, y1 - 30), Vector2(x1 + 8, y0 + 40)]]:
		var a: Vector2 = diag[0]
		var b: Vector2 = diag[1]
		for k in 5:
			var t := (float(k) + 0.5) / 5.0
			_draw_tex_center(chain, a.lerp(b, t), 26.0 / 24.0)
	_draw_tex_center(lock, face.get_center() + Vector2(0, 6), 46.0 / 28.0)
	## Angry B.R.I.C.K. looming over the top of the deck.
	if angry != null:
		var sz := angry.get_size()
		var top := Vector2(face.get_center().x, y0 + 10.0)
		var r := Rect2(Vector2(top.x - sz.x * 0.5, top.y - sz.y + 8.0).round(), sz)
		draw_texture_rect(angry, r, false)


func _draw_item_badges() -> void:
	var badges: Dictionary = state.item_badges
	if badges.is_empty():
		return
	var m := _mouse()
	for card in _cards():
		var uid: int = int(card.uid)
		if not badges.has(uid):
			continue
		var trig: Array = badges[uid]
		var rect: Rect2 = card.get_global_rect()
		var hov: bool = rect.has_point(m)
		var bs := 40.0
		if hov:
			bs = 50.0
		for k in trig.size():
			var t: Dictionary = trig[k]
			var tex := _tex_of("item_use_badge_%s.png" % str(t.id))
			if tex == null and str(t.id) == "oligarch":
				var extra: String = "res://assets/dungeon/extra/oligarch.png"
				if ResourceLoader.exists(extra):
					tex = load(extra)
			if tex == null:
				continue
			## Slightly up and to the left of the card, Harpy A placement.
			var pos := Vector2(rect.position.x + 8.0 - (bs - 40.0) * 0.5, rect.position.y + 30.0 - bs * 0.25) + Vector2(float(k) * (bs * 0.7), 0)
			draw_texture_rect(tex, Rect2(pos.round(), Vector2(bs, bs)), false)
			if hov:
				var seat: int = int(t.seat)
				var from := pos + Vector2(bs * 0.5, 0)
				var to := _portrait(seat)
				var mid := Vector2((from.x + to.x) * 0.5, minf(from.y, to.y) - 30.0)
				var pts := PackedVector2Array()
				for q in 17:
					var u := float(q) / 16.0
					pts.append(from.lerp(mid, u).lerp(mid.lerp(to, u), u))
				_dotted_curve(pts, LINK_RED, 13.0, 2.5)
				draw_arc(to, 54.0, 0.0, TAU, 40, OUTLINE, 6.0)
				draw_arc(to, 54.0, 0.0, TAU, 40, LINK_RED, 3.0)
