extends CanvasLayer
## Play the whole game from the keyboard (Nathan, 2026-12-16).
##
## In a fight the keys are fixed (scripts/keys/key_fight.gd): 1-5 use the top row of items,
## Shift+1-5 the bottom row, arrows Move, Space Spins and then takes the hit, Z / Y undo
## and redo.
## On every other screen, pressing a key that does nothing puts a small label on everything
## that can be pressed (scripts/keys/key_scan.gd finds them); pressing a label's key presses
## that thing. Tab steps through everything, showing what hovering would show; Enter picks.
##
## A key the current screen already understands (Space, Esc, arrows in the cabin) is left
## alone. Moving the mouse puts everything away.

const SCAN := preload("res://scripts/keys/key_scan.gd")
const FIGHT := preload("res://scripts/keys/key_fight.gd")
const POINTER := preload("res://scripts/keys/key_pointer.gd")
const COPY := preload("res://scripts/player_copy.gd")
const FONT := preload("res://assets/ui/fonts/open_sans/OpenSans-SemiBold.ttf")

const SHOW_MS := 4000
const FADE_MS := 450
## A choice that has just appeared ignores keys for this long, so a quick "2" meant for an
## item cannot grab loot.
const SETTLE_MS := 280
## Space just changed from Spin to Take (or back): a tapped-twice Space must not take a hit
## the player has not seen yet.
const SPACE_SETTLE_MS := 450
const RESCAN_MS := 200
const MOUSE_WAKE := 8.0
const LIFT := 10.0
const LETTERS := "QWFGHJKLCVBNTUIOPXRSAD"
const PLATE := Color("14100cee")
const GOLD := Color("e8c36a")
const CREAM := Color("f6ecd9")

## True while this script is sending its own click, so nobody mistakes it for the mouse.
static var sending: bool = false

var main
var fight
var keys_on: bool = false

var _scan = SCAN.new()
var _ink: Control
var _targets: Array = []
var _board: bool = false
var _shown_until: int = 0
var _shown_for: Dictionary = {}
var _scan_at: int = 0
var _keys: Dictionary = {}
var _seen: Dictionary = {}
var _question: String = ""
var _question_at: int = 0
var _space_node = null
var _space_at: int = 0
var _cursor: Dictionary = {}
var _cursor_at: Vector2 = Vector2.INF
var _mouse_travel: float = 0.0
var _row: float = 0.0
var _lifted: Array = []


func setup(p_main) -> void:
	main = p_main
	name = "KeyPlay"
	layer = 215
	process_mode = Node.PROCESS_MODE_ALWAYS
	fight = FIGHT.new(main)
	_ink = Control.new()
	_ink.name = "KeyInk"
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ink.draw.connect(_draw_ink)
	add_child(_ink)


func _exit_tree() -> void:
	POINTER.at = POINTER.NONE


func showing() -> bool:
	return Time.get_ticks_msec() < _shown_until


## --- keys in ---

func _input(event: InputEvent) -> void:
	if sending or main == null:
		return
	if event is InputEventMouseMotion:
		_mouse_travel += (event as InputEventMouseMotion).relative.length()
		if _mouse_travel > MOUSE_WAKE:
			put_away()
		return
	if event is InputEventMouseButton:
		if event.pressed:
			put_away()
		return
	if not (event is InputEventKey) or not event.pressed:
		return
	var key := key_name(event as InputEventKey)
	if key == "" or _desk_open():
		return
	if _typing():
		## Tab steps out of a text box; everything else is writing.
		if key != "TAB":
			return
		get_viewport().gui_get_focus_owner().release_focus()
	if event.echo:
		## Holding a key must not fire twice, but a screen may want the repeat (sliders).
		if key.length() <= 2 and _find(key).size() > 0:
			_eat()
		return
	if _press(key, (event as InputEventKey).shift_pressed):
		_eat()


func _eat() -> void:
	get_viewport().set_input_as_handled()


## "" for keys that are never ours: modifiers, F-keys, and anything with Ctrl / Alt / Cmd
## (except Ctrl+Z and Ctrl+Y, which everyone's fingers know).
static func key_name(e: InputEventKey) -> String:
	var code: int = e.keycode if e.keycode != KEY_NONE else e.physical_keycode
	if e.ctrl_pressed or e.meta_pressed or e.alt_pressed:
		if (e.ctrl_pressed or e.meta_pressed) and not e.alt_pressed and code in [KEY_Z, KEY_Y]:
			return "Y" if code == KEY_Y or e.shift_pressed else "Z"
		return ""
	## Digits go by where the key sits, so Shift and other keyboard layouts do not matter.
	var pos: int = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
	if pos >= KEY_0 and pos <= KEY_9:
		return str(pos - KEY_0)
	if code >= KEY_KP_0 and code <= KEY_KP_9:
		return str(code - KEY_KP_0)
	if code >= KEY_A and code <= KEY_Z:
		return String.chr(code)
	match code:
		KEY_SPACE: return "SPACE"
		KEY_ENTER, KEY_KP_ENTER: return "ENTER"
		KEY_ESCAPE: return "ESC"
		KEY_TAB, KEY_BACKTAB: return "TAB"
		KEY_LEFT: return "LEFT"
		KEY_RIGHT: return "RIGHT"
		KEY_UP: return "UP"
		KEY_DOWN: return "DOWN"
		KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK, KEY_NUMLOCK, KEY_SCROLLLOCK, KEY_PRINT, KEY_PAUSE, KEY_INSERT, KEY_MENU, KEY_UNKNOWN, KEY_NONE: return ""
		KEY_HOME, KEY_END, KEY_PAGEUP, KEY_PAGEDOWN: return "PAGE"
	if code >= KEY_F1 and code <= KEY_F35 or code >= KEY_VOLUMEDOWN and code <= KEY_LAUNCHF:
		return ""
	return "OTHER"


## Returns true when the key was used here and no other screen should see it.
func _press(key: String, shift: bool) -> bool:
	_mouse_travel = 0.0
	keys_on = true
	refresh_targets()
	if key == "TAB":
		return _step(-1 if shift else 1)
	if key == "ENTER" and not _cursor.is_empty():
		_use_cursor()
		return true
	if key == "ESC":
		_drop_cursor()
		_shown_until = 0
		return false
	if _board:
		return _press_board(key, shift)
	if key in ["SPACE", "ENTER", "LEFT", "RIGHT", "UP", "DOWN", "PAGE"]:
		return false
	var t := _find(key)
	if not t.is_empty() and (showing() or bool(t.get("direct", false))):
		if not _settling(t):
			_fire(t)
		return true
	if _screen_owns(key) and not showing():
		return false
	return _reveal()


func _press_board(key: String, shift: bool) -> bool:
	## Nib already answers Space: it goes on with the lesson, whatever the lesson wants.
	if key in ["SPACE", "ENTER"] and main.in_tutorial and main.tut != null and main.tut.visible:
		return false
	var want := key
	if shift and key == "Z":
		want = "Y"
	elif shift and key.is_valid_int() and fight.question() not in ["draft", "mode", "pending_mark"]:
		want = "S" + key
	elif key == "ENTER":
		want = "SPACE"
	if want in ["UP", "DOWN"]:
		return _jump_group(1 if want == "UP" else -1)
	var t := _find(want)
	if t.is_empty() and want in ["A", "D"]:
		t = _find("LEFT" if want == "A" else "RIGHT")
	if not t.is_empty() and (not bool(t.get("auto", false)) or showing()):
		if not _settling(t):
			_fire(t)
		return true
	## A command key with nothing to do right now is not a lost player: no labels.
	if want in ["SPACE", "LEFT", "RIGHT", "A", "D", "Z", "Y", "ENTER"] or want.trim_prefix("S").is_valid_int():
		if main.sfx and want != "SPACE":
			main.sfx.play("error", -18.0, 1.2)
		return true
	if key == "M" and main._can_peek_campaign_map():
		return false
	return _reveal()


func _settling(t: Dictionary) -> bool:
	var now := Time.get_ticks_msec()
	if str(t.key) == "SPACE":
		_note_space()
		if now - _space_at < SPACE_SETTLE_MS:
			return true
	if bool(t.get("fight", false)):
		return _question != "" and now - _question_at < SETTLE_MS
	return now - int(_seen.get(t.node.get_instance_id(), 0)) < SETTLE_MS


func _note_space() -> void:
	var n = fight.space_node()
	if n != null and n != _space_node:
		_space_node = n
		_space_at = Time.get_ticks_msec()


## Screens with their own meaning for a letter or digit.
func _screen_owns(key: String) -> bool:
	if key == "M":
		return main._can_peek_campaign_map() or (main.campaign_map != null and main.campaign_map.visible)
	var hc = main.home_cabin
	return key in ["1", "2", "3", "4", "5"] and _in_trophy_hall(hc)


func _in_trophy_hall(hc) -> bool:
	return hc != null and hc.visible and str(hc._current_room) == "hall" and hc._int_root.visible and not hc._busy()


func _reveal() -> bool:
	if _targets.is_empty():
		return false
	_shown_until = Time.get_ticks_msec() + SHOW_MS
	_shown_for.clear()
	for t in _targets:
		_shown_for[t.node.get_instance_id()] = true
	return true


func put_away() -> void:
	_mouse_travel = 0.0
	keys_on = false
	_shown_until = 0
	_drop_cursor(false)


func _typing() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit


func _desk_open() -> bool:
	for n in get_tree().get_nodes_in_group("authoring_overlay"):
		if n is CanvasItem and n.is_visible_in_tree():
			return true
	return false


## --- what can be pressed ---

func _find(key: String) -> Dictionary:
	for t in _targets:
		if t.key == key:
			return t
	return {}


func refresh_targets() -> void:
	_scan_at = Time.get_ticks_msec()
	var screen: Rect2 = get_viewport().get_visible_rect()
	var all: Array = _scan.run(get_tree().root, screen, self)
	_board = false
	if fight.on_board():
		_board = fight.owns(_scan.top_at(main.wheel_view.hub_center_global())) \
				and fight.owns(_scan.top_at(main.hotbar_wrap.get_global_rect().get_center()))
	var out: Array = []
	var taken: Array = []
	if _board:
		for t in fight.targets():
			t["fight"] = true
			t["at"] = fight.point(t)
			out.append(t)
			if not t.has("seat"):
				taken.append(t.node)
	## The hand and the wheel answer to the fight's keys only, so once a fight is over they
	## get no labels of their own.
	taken.append_array(fight._cards(main.hotbar_box) + fight._cards(main.hotbar_overflow))
	taken.append_array([main.wheel_view, main.take_arc, main.btn_move_left, main.btn_move_right, main.btn_undo, main.btn_redo, main.btn_spin, main.dungeon_deck_ui])
	var live_ids := {}
	var loose: Array = []
	for t in all:
		var c: Control = t.node
		var claimed := false
		for n in taken:
			if n != null and (n == c or (n != main.wheel_view and n.is_ancestor_of(c))):
				claimed = true
				break
		if claimed:
			continue
		live_ids[c.get_instance_id()] = true
		t["auto"] = true
		t["direct"] = bool(c.get_meta("key_direct", false))
		t["act"] = Callable()
		t["live"] = true
		t["tag"] = "auto"
		t["key"] = ""
		loose.append(t)
	for id in _keys.keys():
		if not live_ids.has(id):
			_keys.erase(id)
			_seen.erase(id)
	_hand_out_keys(loose)
	_targets = out + loose
	## Labels belong to the screen they were shown on.
	if showing() and not _targets.any(func(t: Dictionary) -> bool: return _shown_for.has(t.node.get_instance_id())):
		_shown_until = 0


## Numbers first, then letters. A thing keeps its key for as long as it is on screen.
func _hand_out_keys(loose: Array) -> void:
	var pool: Array = []
	if not _board and not _in_trophy_hall(main.home_cabin):
		for d in "123456789":
			pool.append(d)
	for l in LETTERS:
		if not (_board and l in ["A", "D", "R"]):
			pool.append(l)
	for v in _keys.values():
		pool.erase(v)
	for t in loose:
		var id: int = t.node.get_instance_id()
		if not _seen.has(id):
			_seen[id] = Time.get_ticks_msec()
		if bool(t.minor):
			continue
		if t.node.has_meta("key_is"):
			t["key"] = str(t.node.get_meta("key_is"))
			continue
		if not _keys.has(id) and not pool.is_empty():
			_keys[id] = pool.pop_front()
		t["key"] = str(_keys.get(id, ""))


## --- pressing things ---

func _fire(t: Dictionary) -> void:
	_shown_until = 0
	if (t.act as Callable).is_valid():
		(t.act as Callable).call_deferred()
	elif is_instance_valid(t.node):
		_click.call_deferred(t.node, t.get("at", Vector2.INF))


func _click(c: Control, at: Vector2) -> void:
	if not is_instance_valid(c) or not c.is_visible_in_tree():
		return
	if c is LineEdit or c is TextEdit or c.has_method("linear_value"):
		c.grab_focus()
		return
	## Things move (hover lifts, slides). Aim again if the old point no longer lands.
	if not at.is_finite() or not SCAN.rect_of(c).has_point(at):
		at = c.get_global_transform_with_canvas() * (c.size * 0.5)
	var held: Vector2 = POINTER.at
	POINTER.at = at
	_send_motion(at)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		ev.position = at
		ev.global_position = at
		ev.pressed = down
		_send(ev)
	POINTER.at = held
	if not POINTER.active():
		_send_motion(Vector2(-60, -60))


func _send_motion(at: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = at
	ev.global_position = at
	_send(ev)


func _send(ev: InputEvent) -> void:
	sending = true
	get_viewport().push_input(ev, true)
	sending = false


## --- Tab: read without using ---

func _stops() -> Array:
	if not _board:
		return _targets
	var out: Array = fight.reading()
	for t in _targets:
		if bool(t.get("auto", false)):
			var u: Dictionary = t.duplicate()
			u["group"] = 4
			out.append(u)
	return out


func _same(a: Dictionary, b: Dictionary) -> bool:
	return a.node == b.node and int(a.get("seat", -1)) == int(b.get("seat", -1))


func _cursor_index(stops: Array) -> int:
	if _cursor.is_empty() or not is_instance_valid(_cursor.node):
		return -1
	for i in stops.size():
		if _same(stops[i], _cursor):
			return i
	return -1


func _step(dir: int) -> bool:
	var stops := _stops()
	if stops.is_empty():
		return false
	var i := _cursor_index(stops)
	_aim(stops[(0 if dir > 0 else stops.size() - 1) if i < 0 else posmod(i + dir, stops.size())])
	return true


func _jump_group(dir: int) -> bool:
	var stops := _stops()
	var i := _cursor_index(stops)
	var groups: Array = []
	for s in stops:
		if int(s.group) < 4 and not groups.has(int(s.group)):
			groups.append(int(s.group))
	if groups.is_empty():
		return true
	var g := 0
	if i >= 0:
		g = posmod(groups.find(int(stops[i].group)) + dir, groups.size())
	elif dir > 0 and groups.size() > 1:
		g = 1
	for s in stops:
		if int(s.group) == groups[g]:
			_aim(s)
			break
	return true


func _aim(t: Dictionary) -> void:
	_cursor = t
	_cursor_at = Vector2.INF
	_follow_cursor()


func _point_of(t: Dictionary) -> Vector2:
	if t.has("group") and int(t.group) < 4:
		return fight.point(t)
	var c: Control = t.node
	if t.has("at") and SCAN.rect_of(c).has_point(t.at):
		return t.at
	return c.get_global_transform_with_canvas() * (c.size * 0.5)


func _follow_cursor() -> void:
	if _cursor.is_empty():
		return
	if not is_instance_valid(_cursor.node) or not _cursor.node.is_visible_in_tree():
		_drop_cursor()
		return
	var at := _point_of(_cursor)
	if _cursor_at.is_finite() and at.distance_to(_cursor_at) < 2.0:
		return
	_cursor_at = at
	POINTER.at = at
	_send_motion(at)


func _drop_cursor(tell: bool = true) -> void:
	if _cursor.is_empty() and not POINTER.active():
		return
	_cursor = {}
	_cursor_at = Vector2.INF
	POINTER.at = POINTER.NONE
	if tell and is_inside_tree():
		_send_motion(Vector2(-60, -60))


func _use_cursor() -> void:
	var t := _cursor
	if not is_instance_valid(t.node):
		_drop_cursor()
		return
	if t.has("group") and int(t.group) < 4 and _question != "" and Time.get_ticks_msec() - _question_at < SETTLE_MS:
		return
	_fire(t)


## --- every frame ---

func _process(delta: float) -> void:
	if main == null or main.wheel_view == null:
		return
	var now := Time.get_ticks_msec()
	var q: String = fight.question() if fight.on_board() else ""
	if q != _question:
		_question = q
		_question_at = now
		_scan_at = 0
	_note_space()
	_follow_cursor()
	var shift: bool = Input.is_key_pressed(KEY_SHIFT) and not _typing()
	if (keys_on or showing() or shift or _row > 0.0) and now - _scan_at > RESCAN_MS:
		refresh_targets()
	_sync_row(shift, delta)
	if keys_on or showing() or _row > 0.0 or not _cursor.is_empty():
		_ink.visible = true
		_ink.queue_redraw()
	elif _ink.visible:
		_ink.visible = false


## Shift brings the bottom row forward: it lifts, gains a gold frame, and the top row dims.
func _sync_row(shift: bool, delta: float) -> void:
	var on: bool = shift and _board and _second_row().size() > 0 and fight.hand_open() and _question not in ["draft", "mode", "pending_mark"]
	var still: bool = main.home_cabin != null and bool(main.home_cabin.reduce_motion)
	var real: float = delta / maxf(Engine.time_scale, 0.01)
	_row = (1.0 if on else 0.0) if still else move_toward(_row, 1.0 if on else 0.0, real * 9.0)
	var cards: Array = _second_row() if _row > 0.0 else []
	for c in _lifted:
		if is_instance_valid(c) and not cards.has(c):
			c.offset_transform_position = Vector2.ZERO
			c.offset_transform_enabled = false
	for c in cards:
		c.offset_transform_enabled = true
		c.offset_transform_visual_only = true
		c.offset_transform_position = Vector2(0, -LIFT * _row)
	_lifted = cards


func _second_row() -> Array:
	var out: Array = []
	var s: Array = fight.seats()
	for i in range(FIGHT.ROW, mini(s.size(), FIGHT.ROW * 2)):
		if s[i] != null:
			out.append(s[i])
	return out


## --- drawing ---

func _draw_ink() -> void:
	var left: int = _shown_until - Time.get_ticks_msec()
	var a: float = clampf(float(left) / FADE_MS, 0.0, 1.0)
	if _row > 0.0:
		_draw_rows()
	for t in _targets:
		if t.key == "" or not is_instance_valid(t.node) or not t.node.is_visible_in_tree():
			continue
		var stays: bool = keys_on and str(t.tag) in ["item", "pick"] or bool(t.get("direct", false)) and keys_on
		if str(t.tag) == "item" and int(t.row) == 1 and _row > 0.0:
			stays = true
		var alpha: float = 1.0 if stays else a
		if alpha <= 0.0:
			continue
		if not bool(t.live):
			alpha *= 0.45
		_draw_label(t, alpha)
	if not _cursor.is_empty() and is_instance_valid(_cursor.node):
		_draw_cursor()
	if a > 0.0:
		_draw_legend(a)


func _union(cards: Array) -> Rect2:
	var r := Rect2()
	for c in cards:
		if c != null and is_instance_valid(c):
			r = SCAN.rect_of(c) if r.size == Vector2.ZERO else r.merge(SCAN.rect_of(c))
	return r


func _draw_rows() -> void:
	var top := _union(fight.seats().slice(0, FIGHT.ROW))
	_ink.draw_rect(top.grow(2.0), Color(0.04, 0.03, 0.02, 0.5 * _row))
	var low := _union(_second_row())
	low.position.y -= LIFT * _row
	_frame(low.grow(4.0), Color(GOLD, _row), 3)


func _frame(r: Rect2, col: Color, w: int) -> void:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = col
	sb.set_border_width_all(w)
	sb.set_corner_radius_all(6)
	_ink.draw_style_box(sb, r)


func _label_at(t: Dictionary) -> Vector2:
	if str(t.tag) == "item" or str(t.tag) == "pick" and not t.has("seat"):
		var r := SCAN.rect_of(t.node)
		var lift: float = LIFT * _row if int(t.get("row", 0)) == 1 else 0.0
		return Vector2(r.position.x + 4.0, r.position.y - 4.0 - lift)
	if bool(t.get("fight", false)):
		return fight.point(t)
	var b := SCAN.rect_of(t.node)
	## A wide button keeps its words clear: the label sits on its left edge.
	if b.size.x > 90.0 and b.size.y < 130.0:
		return Vector2(b.position.x + 4.0, b.get_center().y)
	if b.size.x <= 90.0 and b.size.y <= 60.0:
		return Vector2(b.get_center().x, b.position.y)
	## A ladder wears it halfway up, clear of whoever stands at the bottom.
	if b.size.y > b.size.x * 2.2:
		return b.get_center()
	## Big things wear it low, so it never sits on a face.
	return Vector2(b.get_center().x, b.end.y - 18.0)


func _draw_label(t: Dictionary, alpha: float) -> void:
	var key := str(t.key)
	var shifted := key.begins_with("S") and key.length() == 2
	var word := key.substr(1) if shifted else key
	var bright: bool = str(t.tag) != "item" or (int(t.row) == 1) == (_row > 0.5)
	if shifted and _row > 0.5:
		shifted = false
	if word == "SPACE":
		word = COPY.text("keys.space", "Space")
	elif word == "ESC":
		word = COPY.text("keys.esc", "Esc")
	var px := 17
	var arrow: bool = word in ["LEFT", "RIGHT"]
	var w: float = 12.0 if arrow else FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var box := Vector2(maxf(24.0, w + 13.0 + (12.0 if shifted else 0.0)), 25.0)
	var at := _label_at(t)
	var view := get_viewport().get_visible_rect()
	var r := Rect2(at - box * 0.5, box)
	r.position = r.position.clamp(view.position + Vector2(3, 3), view.end - box - Vector2(3, 3)).round()
	var rim := GOLD if bright else Color("8a7d6c")
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PLATE, PLATE.a * alpha)
	sb.border_color = Color(rim, alpha)
	sb.set_border_width_all(2)
	sb.border_width_bottom = 4
	sb.set_corner_radius_all(5)
	_ink.draw_style_box(sb, r)
	var ink := Color(CREAM if bright else Color("b8ab98"), alpha)
	var mid := r.get_center() - Vector2(0, 1)
	if arrow:
		var d := -1.0 if word == "LEFT" else 1.0
		_ink.draw_colored_polygon(PackedVector2Array([mid + Vector2(6 * d, 0), mid + Vector2(-5 * d, -7), mid + Vector2(-5 * d, 7)]), ink)
		return
	var x := mid.x - w * 0.5
	if shifted:
		## A small up arrow: the mark on a Shift key.
		var s := Vector2(r.position.x + 11.0, mid.y)
		_ink.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -6), s + Vector2(5, 0), s + Vector2(2, 0), s + Vector2(2, 5), s + Vector2(-2, 5), s + Vector2(-2, 0), s + Vector2(-5, 0)]), ink)
		x += 6.0
	_ink.draw_string(FONT, Vector2(x, mid.y + 6.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


func _draw_cursor() -> void:
	if _cursor.has("seat"):
		var at := _point_of(_cursor)
		_ink.draw_arc(at, 46.0, 0.0, TAU, 40, Color(PLATE, 0.9), 7.0, true)
		_ink.draw_arc(at, 46.0, 0.0, TAU, 40, GOLD, 3.0, true)
		return
	var r := SCAN.rect_of(_cursor.node)
	if _cursor.has("deck"):
		r = main.dungeon_deck_ui.face_global_rect()
	elif _cursor.node == main.take_arc or _cursor.node == main.btn_move_left or _cursor.node == main.btn_move_right:
		r = Rect2(_point_of(_cursor), Vector2.ZERO).grow(22.0)
	if _lifted.has(_cursor.node):
		r.position.y -= LIFT * _row
	_frame(r.grow(6.0), Color(PLATE, 0.9), 6)
	_frame(r.grow(4.0), GOLD, 3)


## One line saying what the keys do here.
func _draw_legend(a: float) -> void:
	var words := COPY.text("keys.legend.fight" if _board else "keys.legend.menu", "")
	if words == "":
		return
	var px := 17
	var w := FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var view := get_viewport().get_visible_rect()
	var r := Rect2(view.get_center().x - w * 0.5 - 16.0, view.position.y + 10.0, w + 32.0, 32.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PLATE, PLATE.a * a)
	sb.border_color = Color(GOLD, 0.6 * a)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	_ink.draw_style_box(sb, r)
	_ink.draw_string(FONT, r.position + Vector2(16, 22), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(CREAM, a))


## --- last resort ---

## Space or Enter on a screen that only waits for a click ("click to go on"). Sits first in
## the tree, so it hears the key after every other screen has had its chance.
class Tail extends Node:
	var keys

	func _unhandled_input(event: InputEvent) -> void:
		if keys == null or keys.sending or not (event is InputEventKey) or not event.pressed:
			return
		if keys._typing() or keys._desk_open():
			return
		var key: String = keys.key_name(event)
		if key in ["UP", "DOWN", "PAGE"]:
			var big: bool = key == "PAGE"
			if keys.scroll_page(key == "UP" or event.keycode in [KEY_PAGEUP, KEY_HOME], 6 if big else 1):
				get_viewport().set_input_as_handled()
			return
		if event.echo or not (key in ["SPACE", "ENTER"]):
			return
		if keys.click_backdrop():
			get_viewport().set_input_as_handled()


func make_tail() -> Node:
	var t := Tail.new()
	t.name = "KeyPlayTail"
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	t.keys = self
	return t


## Up and Down (or Page Up and Page Down) scroll whatever long page is open.
func scroll_page(up: bool, notches: int) -> bool:
	if _board:
		return false
	refresh_targets()
	for i in range(_scan.hits.size() - 1, -1, -1):
		var c: Control = _scan.hits[i].c
		if not is_instance_valid(c):
			continue
		var bar: VScrollBar = null
		if c is ScrollContainer:
			bar = (c as ScrollContainer).get_v_scroll_bar()
		elif c is RichTextLabel and (c as RichTextLabel).scroll_active:
			bar = (c as RichTextLabel).get_v_scroll_bar()
		if bar == null or bar.max_value <= bar.page or not _scan.reach(c).is_finite():
			continue
		bar.value += (-1.0 if up else 1.0) * 60.0 * notches
		return true
	return false


func click_backdrop() -> bool:
	if _board:
		return false
	refresh_targets()
	for i in range(_scan.hits.size() - 1, -1, -1):
		var c: Control = _scan.hits[i].c
		if not is_instance_valid(c) or not bool(c.get_meta("key_space", false)):
			continue
		var at: Vector2 = _scan.reach(c)
		if at.is_finite():
			_click.call_deferred(c, at)
			return true
	return false
