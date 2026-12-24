extends CanvasLayer
## Play the whole game from the keyboard (Nathan, 2026-12-16).
##
## In a fight the keys are fixed (scripts/keys/key_fight.gd): 1-5 use the top row of items,
## Shift+1-5 the bottom row, arrow keys Move, Space Spins and then takes the hit, Z / Y undo
## and redo. Holding E explains: cards show their short formula (Nathan, 2026-12-20: Shift
## only lifts the bottom row and hurries a fight).
## On every other screen, pressing a key that does nothing puts a small label on everything
## that can be pressed (scripts/keys/key_scan.gd finds them); pressing a label's key presses
## that thing. Tab steps through everything, showing what hovering would show; Enter picks.
##
## In a fight the labels stay up for as long as the player is on the keyboard, and Tab opens
## the wheel for reading: each monster gets a number, and nothing can be used until it closes.
## Two things nobody would guess (Tab, and Shift for the bottom row) are taught once each.
##
## A key the current screen already understands (Space, Esc, arrows in the cabin) is left
## alone. Moving the mouse puts everything away.

const SCAN := preload("res://scripts/keys/key_scan.gd")
const FIGHT := preload("res://scripts/keys/key_fight.gd")
const POINTER := preload("res://scripts/keys/key_pointer.gd")
const COPY := preload("res://scripts/player_copy.gd")
const TAG := preload("res://scripts/keys/key_tag.gd")
const PHOTO := preload("res://scripts/photo_mode.gd")
const BINDS := preload("res://scripts/keys/key_binds.gd")
const PAD := preload("res://scripts/keys/key_pad.gd")
const FREE := preload("res://scripts/ui/free_space.gd")
const SHOW_MS := 4000
const FADE_MS := 450
## A choice that has just appeared ignores keys for this long, so a quick "2" meant for an
## item cannot grab loot. Mode / Net / Knife choices settle immediately (single key).
const SETTLE_MS := 280
const MODE_SETTLE_MS := 0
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
const QUIET := Color("8a7d6c")
## A one-time lesson the player ignores for this many Spins is dropped for good.
const LESSON_SPINS := 4


## Wave 2 Priority 1: keycaps prefer GameFonts body (Crimson Pro), else ThemeDB fallback.
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")

func _font() -> Font:
	var f: Font = GAME_FONTS.body()
	return f if f != null else ThemeDB.fallback_font

## Hold this to explain a card (its short formula). Not in LETTERS, so no label ever uses it.
const EXPLAIN_KEY := KEY_E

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
## "" in play; "wheel" or "hand" while Tab has that part open for reading.
var _reading: String = ""
var _lesson: String = ""
## What the tutorial line's small hint said, and what is shown in its place.
var _hint_said: String = ""
var _hint_shown: String = ""
var _lesson_from: Dictionary = {}
var _lifted: Array = []
var _tags: Array = []
## The photo key (` backtick): scripts/photo_mode.gd.
var photo = null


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
	photo = PHOTO.new()
	main.add_child.call_deferred(photo)
	_tags = [TAG.put_on(main.btn_undo, "Z", Color("6bb3d9"), main.sfx), TAG.put_on(main.btn_redo, "Y", Color("c4a574"), main.sfx)]
	## A controller drives the same keys (scripts/keys/key_pad.gd). It sits last under the
	## root so it hears the pad first, and goes when this does.
	var pad = PAD.new()
	pad.keys = self
	main.get_tree().root.add_child.call_deferred(pad)


func _exit_tree() -> void:
	POINTER.at = POINTER.NONE


func showing() -> bool:
	return Time.get_ticks_msec() < _shown_until


## --- keys in ---

## Wave 2 Batch C-2: hold-Tab keeps monster inspect open until release.
var _tab_hold_reading: bool = false


func _input(event: InputEvent) -> void:
	if sending or main == null or BINDS.listening:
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
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	var key := key_name(ke)
	## Hold-Tab: open on press, keep open while held, close on release.
	if key == "TAB" and not _desk_open() and not _typing():
		if ke.pressed and not ke.echo:
			if _reading == "" and _can_read():
				_tab_hold_reading = true
				open_reading()
				_eat()
				return
			if _reading != "" and not _tab_hold_reading:
				## Legacy toggle close when Tab was not a hold open.
				close_reading()
				_eat()
				return
			_eat()
			return
		if not ke.pressed and _tab_hold_reading:
			_tab_hold_reading = false
			if _reading != "":
				close_reading()
			_eat()
			return
		if ke.echo and _tab_hold_reading:
			_eat()
			return
	if not ke.pressed:
		return
	if key == "" or _desk_open():
		return
	## Ctrl+Z and Ctrl+Y undo and redo, wherever the player put Undo and Redo.
	if (ke.ctrl_pressed or ke.meta_pressed) and key in ["Z", "Y"]:
		key = BINDS.key("undo" if key == "Z" else "redo")
	if _typing():
		## Tab steps out of a text box; everything else is writing.
		if key != "TAB":
			return
		get_viewport().gui_get_focus_owner().release_focus()
	if key == "PHOTO" and photo != null:
		if not event.echo:
			photo.toggle()
		_eat()
		return
	if event.echo:
		## Holding a key must not fire twice, but a screen may want the repeat (sliders).
		if key.length() <= 2 and _find(key).size() > 0:
			_eat()
		return
	if _press(key, ke.shift_pressed):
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
		KEY_QUOTELEFT: return "PHOTO"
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
	if _reading != "":
		if _can_read():
			return _read_key(key, shift)
		close_reading()
	if key == "TAB":
		## Hold-Tab open is handled in `_input`; here Tab only steps when reading is off
		## and hold-open is not active.
		if _tab_hold_reading:
			return true
		if _can_read() and _reading == "":
			open_reading()
			return true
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
	## Rules card keyword list: Up/Down must reach Tail.scroll_page, not pad_step
	## the card's tabs and Close (those are the 6 targets while it is open).
	if key in ["UP", "DOWN"] and _rules_card_open():
		return false
	## Menus / modals / Rest Area / Journal: arrows and free WASD step the cursor
	## (pad_step). Letter keys that already have a label still fire that button.
	if key in ["LEFT", "RIGHT", "UP", "DOWN"]:
		var arrow_dir := Vector2.ZERO
		match key:
			"LEFT":
				arrow_dir = Vector2.LEFT
			"RIGHT":
				arrow_dir = Vector2.RIGHT
			"UP":
				arrow_dir = Vector2.UP
			"DOWN":
				arrow_dir = Vector2.DOWN
		if pad_step(arrow_dir):
			return true
		return false
	if key in ["W", "A", "S", "D"] and not BINDS.is_bound(key):
		var wasd := _find(key)
		if wasd.is_empty() or not showing():
			var wasd_dir := Vector2.ZERO
			match key:
				"W":
					wasd_dir = Vector2.UP
				"S":
					wasd_dir = Vector2.DOWN
				"A":
					wasd_dir = Vector2.LEFT
				"D":
					wasd_dir = Vector2.RIGHT
			if pad_step(wasd_dir):
				return true
	if key in ["SPACE", "ENTER", "PAGE"]:
		return false
	var t := _find(key)
	if not t.is_empty() and (showing() or bool(t.get("direct", false))):
		if not _settling(t):
			_fire_or_pick_out(t)
		return true
	if _screen_owns(key) and not showing():
		return false
	return _reveal()


func _press_board(key: String, shift: bool) -> bool:
	## Nib already answers Space: it goes on with the lesson, whatever the lesson wants.
	if key in ["SPACE", "ENTER"] and main.in_tutorial and main.tut != null and main.tut.visible:
		return false
	var want := key
	if shift and key == BINDS.key("undo"):
		want = BINDS.key("redo")
	elif shift and key.is_valid_int() and fight.question() not in ["draft", "mode", "pending_mark"]:
		want = "S" + key
	elif key == "ENTER":
		want = BINDS.key("spin")
	## E explains while held (main.gd reads it each frame). Nothing else, and no labels.
	if want == "E":
		return true
	if want in ["UP", "DOWN"] and not BINDS.is_bound(want):
		## Shift lifts the bottom row. Do not jump to the wheel while it is held.
		if shift:
			return true
		if _can_read():
			open_reading("wheel" if want == "UP" else "hand")
		return true
	var t := _find(want)
	## A/D used to Move. They are ignored on the board so a resting left hand does not Move.
	if want in ["A", "D"] and not BINDS.is_bound(want):
		return true
	if not t.is_empty() and (not bool(t.get("auto", false)) or showing()):
		if not _settling(t):
			if want.length() == 2 and want.begins_with("S"):
				_learn("shift")
			_fire_or_pick_out(t)
		return true
	## A command key with nothing to do right now is not a lost player: no labels.
	if BINDS.is_bound(want) or want == "ENTER" or want.trim_prefix("S").is_valid_int():
		if main.sfx and want != BINDS.key("spin"):
			main.sfx.play("error", -18.0, 1.2)
		return true
	if key == "M" and main._can_peek_campaign_map():
		return false
	## L shows or hides the Combat Log (main.gd handles it; the button shows the key).
	if key == "L" and main.has_method("_can_toggle_log_key") and main._can_toggle_log_key():
		return false
	return _reveal()


func _settling(t: Dictionary) -> bool:
	var now := Time.get_ticks_msec()
	if str(t.get("bind", "")) == "spin":
		_note_space()
		if now - _space_at < SPACE_SETTLE_MS:
			return true
	## Wave 2 Batch C-2: Net / Knife / Magnet mode choices resolve on a single key press.
	if _question == "mode" or str(t.get("group", "")) == "mode":
		return now - _question_at < MODE_SETTLE_MS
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
	_reading = ""
	_drop_cursor(false)


## True while the explain key is held, and nobody is typing into a box.
func explain_held() -> bool:
	return Input.is_key_pressed(EXPLAIN_KEY) and not _typing()


func _typing() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit


func _desk_open() -> bool:
	for n in get_tree().get_nodes_in_group("authoring_overlay"):
		if n is CanvasItem and n.is_visible_in_tree():
			return true
	return false


func _rules_card_open() -> bool:
	return main != null and main.rules_card != null and main.rules_card.is_open()


## --- what can be pressed ---

func _find(key: String) -> Dictionary:
	for t in _targets:
		if t.key == key:
			return t
	return {}


func refresh_targets() -> void:
	_scan_at = Time.get_ticks_msec()
	var screen: Rect2 = get_viewport().get_visible_rect()
	## key_scan scopes to the topmost modal and skips nested SubViewports, so badges
	## never float on empty space beside Nathan's welcome box (or similar overlays).
	var all: Array = _scan.run(get_tree().root, screen, self)
	_board = false
	if fight.on_board():
		_board = fight.owns(_scan.top_at(main.wheel_view.hub_center_global())) \
				and fight.owns(_scan.top_at(main.hotbar_wrap.get_global_rect().get_center()))
	## A marked key_modal owns the keys (welcome / settings / choice). Tutorial
	## click-shields and playfield Controls are never modals — board numbers stay
	## on for B10.2 Sai and friends.
	if _scan.blocking_root() != null:
		_board = false
	## Rules card is a full-screen overlay but is not marked key_modal. Fight
	## keys must not own Up/Down while it is open, or Tail cannot scroll.
	if _rules_card_open():
		_board = false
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
		if not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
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
		t["confirm"] = bool(c.get_meta("key_confirm", false))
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
		if not (_board and (l in ["A", "D", "R"] or BINDS.is_bound(l))):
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

## A loot choice asks twice: the first press picks the item out (gold frame, its card
## opens) and the same key again, or Enter, takes it. Anything else fires at once.
func _confirms(t: Dictionary) -> bool:
	if bool(t.get("confirm", false)):
		return true
	return bool(t.get("fight", false)) and str(t.get("tag", "")) == "pick" and _question == "draft"


func _fire_or_pick_out(t: Dictionary) -> void:
	if not _confirms(t) or (not _cursor.is_empty() and _same(_cursor, t)):
		_fire(t)
		return
	_aim(t)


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
	return fight.picks() if _board else _targets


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


## A controller's d-pad or stick: the cursor goes to the nearest thing that way.
## Returns false when there is nothing to step to.
func pad_step(dir: Vector2) -> bool:
	_mouse_travel = 0.0
	keys_on = true
	refresh_targets()
	var stops := _stops()
	if stops.is_empty():
		return false
	var i := _cursor_index(stops)
	if i < 0:
		_aim(stops[0])
		return true
	var pts: Array = []
	for t in stops:
		pts.append(_point_of(t) if is_instance_valid(t.node) else Vector2.INF)
	var n := PAD.nearest(pts[i], dir, pts)
	if n >= 0:
		_aim(stops[n])
	return true


## --- Tab in a fight: the wheel opens for reading ---

func _can_read() -> bool:
	return _board and main.phase in ["ready", "fighting"] and _question not in ["draft", "mode", "toss"]


func reading() -> String:
	return _reading


func open_reading(part: String = "") -> void:
	var lesson: Dictionary = _tutorial_read()
	if part == "":
		part = str(lesson.get("part", "wheel"))
	if part == "wheel" and fight.monsters().is_empty():
		part = "hand"
	if part == "hand" and fight.hand().is_empty():
		part = "wheel"
	_reading = part
	_shown_until = 0
	_learn("read")
	## Keyboard reading: show keyword defs at once so they do not wait 0.8s then flicker.
	if main.fly_tip != null:
		main.fly_tip.keyword_tips_delay = 0.0
	var stops := _read_stops()
	if stops.is_empty():
		close_reading()
		return
	var at: Dictionary = stops[0]
	for s in stops:
		if lesson.has("want") and (lesson.want as Callable).call(s):
			at = s
			break
	_aim(at)


func close_reading() -> void:
	_reading = ""
	if main != null and main.fly_tip != null:
		main.fly_tip.keyword_tips_delay = 0.8
	_drop_cursor()


func _read_stops() -> Array:
	return fight.monsters() if _reading == "wheel" else fight.hand()


func _read_key(key: String, shift: bool) -> bool:
	## Hold-Tab: Tab press while held must not collapse inspect (release closes).
	if key == "TAB" and _tab_hold_reading:
		return true
	if key in ["TAB", "ESC", "SPACE", "ENTER"]:
		_tab_hold_reading = false
		close_reading()
		## In a lesson Space still goes on with the lesson.
		return not (key == "SPACE" and main.in_tutorial and main.tut != null and main.tut.visible)
	if key in ["UP", "W"]:
		if shift:
			return true
		open_reading("wheel")
		return true
	if key in ["DOWN", "S"]:
		if shift:
			return true
		open_reading("hand")
		return true
	var stops := _read_stops()
	if key in ["LEFT", "RIGHT"]:
		## The wheel counts round to the left, the way the numbers go; the hand reads rightwards.
		var back: bool = key == "LEFT"
		var dir: int = 1 if back == (_reading == "wheel") else -1
		var i := _cursor_index(stops)
		_aim(stops[posmod(maxi(i, 0) + dir, stops.size())])
		return true
	if key.is_valid_int():
		if _reading == "wheel":
			var n := int(key) - 1
			if n >= 0 and n < stops.size():
				_aim(stops[n])
			return true
		for s in stops:
			if str(s.key) == ("S" + key if shift else key):
				_aim(s)
	return true


## The tutorial line on screen that asks the player to hover something: which part Tab
## should open, and which thing it means. Empty when it asks for nothing of the kind.
func _tutorial_read() -> Dictionary:
	if not main.in_tutorial or main.tut == null or not main.tut.visible:
		return {}
	var w: String = str(main.tut.wait)
	if w == "hover_item":
		var id: String = str(main.tut.focus_tag).trim_prefix("item:")
		return {"part": "hand", "want": func(s: Dictionary) -> bool:
			var uid: int = main._control_uid(s.node)
			return main.hotbar.any(func(it) -> bool: return int(it.get("uid", -1)) == uid and str(it.get("card_id", "")) == id)}
	if w.begins_with("hover_slice:"):
		var mid: String = w.trim_prefix("hover_slice:")
		return {"part": "wheel", "want": func(s: Dictionary) -> bool:
			return s.has("seat") and str(main.wheel[s.seat].get("card_id", "")) == mid}
	if w in ["hover", "hover_shift"]:
		return {"part": "wheel", "want": func(s: Dictionary) -> bool:
			return s.has("seat") and main._tutorial_hover_matches(int(s.seat))}
	return {}


## --- things taught once ---

func labels_on() -> bool:
	return TAG.wanted(main.sfx)


func _learn(what: String) -> void:
	if main.home_cabin != null and main.home_cabin.has_method("note_coach_seen"):
		main.home_cabin.note_coach_seen("keys_" + what)


func _knows(what: String) -> bool:
	return main.home_cabin == null or main.home_cabin.has_coach_seen("keys_" + what)


## Nib's scoldings ("Hey, finish this first") are left alone.
## Nib's small hint reads "(click the Sai)" for the mouse and "(press 1)" for the keyboard.
func _sync_tutorial_hint() -> void:
	if not main.in_tutorial or main.tut == null or not main.tut.visible:
		return
	var h = main.tut._hint
	if str(h.text) != _hint_shown:
		_hint_said = str(h.text)
	var want := _key_hint() if keys_on and labels_on() and _hint_said.begins_with("(") else ""
	_hint_shown = want if want != "" else _hint_said
	if str(h.text) != _hint_shown:
		h.text = _hint_shown


func _key_hint() -> String:
	var w: String = str(main.tut.wait)
	var key := ""
	if w.begins_with("hover"):
		key = COPY.text("keys.tab", "Tab")
	elif w == "choice":
		return COPY.text("keys.hint.choice", "(press a number, or Space)")
	elif w == "move":
		return COPY.text("keys.hint.move", "(press A or D)")
	elif w.begins_with("draft:"):
		return COPY.text("keys.hint.pick", "(press 1 or 2, then Enter)")
	elif w in ["spin", "auto_spin", "done"] or _hint_said.to_lower().contains("take"):
		key = BINDS.label(BINDS.key("spin"))
	elif w.begins_with("item:"):
		for s in fight.hand():
			var uid: int = main._control_uid(s.node)
			for it in main.hotbar:
				if int(it.get("uid", -1)) == uid and str(it.get("card_id", "")) == w.trim_prefix("item:"):
					key = str(s.key).replace("S", "Shift+")
	return "" if key == "" else COPY.fill("keys.hint.press", {"key": key}, "(press {key})")


## Which one-time line is due now, or "".
func _lesson_due() -> String:
	if not keys_on or not labels_on() or not _board or _reading != "" or _question != "" or _row > 0.0:
		return ""
	## The tutorial's own hint names the key there (_sync_tutorial_hint).
	if main.in_tutorial:
		return ""
	if not _can_read():
		return ""
	var due := ""
	if not _knows("read"):
		due = "read"
	elif main.phase == "fighting" and not _knows("shift") and not _second_row().is_empty():
		due = "shift"
	if due == "":
		return ""
	if not _lesson_from.has(due):
		_lesson_from[due] = int(main._coach_spins)
	elif int(main._coach_spins) - int(_lesson_from[due]) >= LESSON_SPINS:
		_learn(due)
		return ""
	return due


func _aim(t: Dictionary) -> void:
	## Leave the old inspect first. Going right along the hand, the open plate covers
	## the next card's center, so a single motion event hits the plate and skips a seat.
	if not _cursor.is_empty() and not _same(_cursor, t):
		_send_motion(Vector2(-60, -60))
	_cursor = t
	_cursor_at = Vector2.INF
	_follow_cursor()


func _point_of(t: Dictionary) -> Vector2:
	if t.has("group"):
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
	if t.has("group") and _question != "" and Time.get_ticks_msec() - _question_at < SETTLE_MS:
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
		## Wave 2 Batch C-2: only close hold-Tab inspect when a real choice modal opens,
		## not on every question-string flicker.
		if _reading != "" and q in ["draft", "mode", "toss", "pending_mark"]:
			_tab_hold_reading = false
			close_reading()
	_note_space()
	_follow_cursor()
	var shift: bool = Input.is_key_pressed(KEY_SHIFT) and not _typing()
	if (keys_on or showing() or shift or _row > 0.0) and now - _scan_at > RESCAN_MS:
		refresh_targets()
	_sync_row(shift, delta)
	## Keep hold-Tab open while Tab is physically down.
	if _tab_hold_reading and _reading != "" and not Input.is_key_pressed(KEY_TAB) and not Input.is_key_pressed(KEY_BACKTAB):
		_tab_hold_reading = false
		close_reading()
	if _reading != "" and (not _board or not main.phase in ["ready", "fighting"]):
		_tab_hold_reading = false
		close_reading()
	_lesson = _lesson_due()
	_sync_tutorial_hint()
	for i in _tags.size():
		var t = _tags[i]
		var word: String = BINDS.key("undo" if i == 0 else "redo")
		if t.visible != labels_on() or t.word != word:
			t.word = word
			t.sync()
	if keys_on or showing() or _row > 0.0 or not _cursor.is_empty():
		_ink.visible = true
		_ink.queue_redraw()
	elif _ink.visible:
		_ink.visible = false


## Shift brings the bottom row forward: it lifts, gains a gold frame, and the top row dims.
func _sync_row(shift: bool, delta: float) -> void:
	var on: bool = shift and _board and _reading != "wheel" and _second_row().size() > 0 and fight.hand_open() and _question not in ["draft", "mode", "pending_mark"]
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
	if fight.one_row():
		return out
	var s: Array = fight.seats()
	for i in range(FIGHT.ROW, mini(s.size(), FIGHT.ROW * 2)):
		if s[i] != null:
			out.append(s[i])
	return out


## --- drawing ---

func _draw_ink() -> void:
	var left: int = _shown_until - Time.get_ticks_msec()
	var a: float = clampf(float(left) / FADE_MS, 0.0, 1.0)
	if _typing():
		return
	if _row > 0.0:
		_draw_rows()
	if _reading != "":
		_draw_reading()
		return
	var lasting: bool = keys_on and labels_on()
	for t in _targets:
		if t.key == "" or not is_instance_valid(t.node) or not t.node.is_visible_in_tree():
			continue
		var bottom: bool = str(t.tag) == "item" and int(t.row) == 1
		## Undo and Redo wear their own key all the time.
		if bool(t.get("fight", false)) and str(t.get("bind", "")) in ["undo", "redo"] and labels_on():
			continue
		var stays: bool = keys_on and bool(t.get("direct", false)) or lasting and bool(t.get("fight", false)) and not bottom
		if bottom and _row > 0.0:
			stays = true
		var alpha: float = 1.0 if stays else a
		if alpha <= 0.0:
			continue
		if not bool(t.live):
			alpha *= 0.45
		_draw_label(t, alpha)
	if _board and lasting and _question == "":
		_draw_lasting()
	if not _cursor.is_empty() and is_instance_valid(_cursor.node):
		_draw_cursor()
		if _confirms(_cursor) and str(_cursor.get("key", "")) != "":
			_draw_confirm_line()
	if a > 0.0 and not _board:
		_draw_legend(a)
	if _lesson != "":
		_draw_lesson()


func _rim() -> float:
	return main.wheel_view.rim_radius() * main.wheel_view.get_global_transform().get_scale().x


## Shift beside the bottom row, and Tab and E beside the wheel.
func _draw_lasting() -> void:
	var row := _second_row()
	if not row.is_empty() and _row <= 0.0 and not showing():
		_cap(_shift_spot(), COPY.text("keys.shift", "Shift"), QUIET, 14)
	if _can_read():
		var tab_at: Vector2 = main.wheel_view.hub_center_global() + Vector2.from_angle(-0.84) * (_rim() + 30.0)
		_cap_line(tab_at, COPY.text("keys.tab", "Tab"), COPY.text("keys.read", "Read"), 14)
		_cap_line(tab_at + Vector2(0, 36), COPY.text("keys.explain", "E"), COPY.text("keys.explain_word", "Hold to explain"), 14)


func _shift_spot() -> Vector2:
	var r := _union(fight.seats().slice(FIGHT.ROW, FIGHT.ROW * 2))
	return Vector2(r.position.x - 38.0, r.get_center().y)


func _cap(at: Vector2, word: String, rim: Color, px: int, alpha: float = 1.0) -> Rect2:
	return TAG.cap(_ink, at, word, rim, px, alpha)


## A key cap with a word after it, on a dark strip. `at` is the left middle.
func _cap_line(at: Vector2, key: String, words: String, px: int) -> void:
	var kw: float = maxf(px + 8.0, _font().get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 12.0)
	var w: float = _font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PLATE, 0.8)
	sb.set_corner_radius_all(7)
	_ink.draw_style_box(sb, Rect2(at - Vector2(5, px * 0.5 + 8), Vector2(kw + w + 20.0, px + 16.0)))
	_cap(at + Vector2(kw * 0.5, 0), key, QUIET, px)
	_ink.draw_string(_font(), at + Vector2(kw + 7.0, px * 0.5 - 2.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, CREAM)


## A number on every monster (or the usual keys on every item), and one line saying how to
## get about. What is not being read steps back.
func _draw_reading() -> void:
	var stops := _read_stops()
	var hand_box: Rect2 = main.hotbar_wrap.get_global_rect()
	var line: String
	var card := _open_card()
	var strip_at := Vector2(hand_box.get_center().x, hand_box.position.y - 14.0)
	if _reading == "wheel":
		_ink.draw_rect(hand_box.grow(6.0), Color(0.03, 0.025, 0.02, 0.6))
		## Dim wash is first; key numbers sit on top so they stay readable.
		_draw_hand_keycaps()
		if not _cursor.is_empty() and is_instance_valid(_cursor.node) and _cursor.has("seat"):
			_draw_cursor()
		var hub: Vector2 = main.wheel_view.hub_center_global()
		for i in stops.size():
			var s: Dictionary = stops[i]
			var on: bool = not _cursor.is_empty() and _same(s, _cursor)
			var at: Vector2 = _point_of(s)
			if s.has("seat"):
				at = _clear_of_card(hub, at)
			_cap(at, str(i + 1), CREAM if on else GOLD, 20)
		line = COPY.fill("keys.reading.wheel", {"n": stops.size()}, "1-{n} read a monster")
	else:
		if not _cursor.is_empty() and is_instance_valid(_cursor.node) and not _cursor.has("seat"):
			_draw_cursor()
		_draw_hand_keycaps()
		if not _second_row().is_empty() and _row <= 0.0:
			_cap(_shift_spot(), COPY.text("keys.shift", "Shift"), QUIET, 14)
		line = COPY.fill("keys.reading.hand" if _second_row().is_empty() else "keys.reading.hand2", {"n": mini(stops.size(), FIGHT.ROW) if not fight.one_row() else stops.size()}, "1-{n} read an item")
		## Beside the open card, never over it.
		var half: float = _font().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x * 0.5 + 24.0
		if card.grow(8.0).intersects(Rect2(strip_at.x - half, strip_at.y - 16.0, half * 2.0, 32.0)):
			var right: float = get_viewport().get_visible_rect().end.x - card.end.x
			strip_at.x = card.end.x + half if right > card.position.x else card.position.x - half
	_strip(line, strip_at)


func _draw_hand_keycaps() -> void:
	## Always after any dim overlay / selection frame so 1–5 stay visible.
	for s in fight.hand():
		if s.node == null or not is_instance_valid(s.node):
			continue
		var r := SCAN.rect_of(s.node)
		var low: bool = str(s.key).begins_with("S")
		_cap(r.position + Vector2(5.0, -2.0), str(s.key).trim_prefix("S"), QUIET if low and _row < 0.5 else GOLD, 15)


## Where the card being read is showing.
func _open_card() -> Rect2:
	if main.fly_tip == null or not main.fly_tip.visible:
		return Rect2()
	return SCAN.rect_of(main.fly_tip).grow(16.0)


## The monster's place on the wheel's edge, slid along it if the open card is in the way.
func _clear_of_card(hub: Vector2, at: Vector2) -> Vector2:
	var out: Vector2 = (at - hub).normalized() * _rim()
	var card := _open_card()
	for deg in [0, 8, -8, 16, -16, 24, -24]:
		var p: Vector2 = hub + out.rotated(deg_to_rad(deg))
		if not card.has_point(p):
			return p
	return hub + out


func _strip(words: String, at: Vector2, alpha: float = 1.0) -> void:
	var px := 17
	var w := _font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var r := Rect2(at.x - w * 0.5 - 16.0, at.y - 16.0, w + 32.0, 32.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PLATE, PLATE.a * alpha)
	sb.border_color = Color(GOLD, 0.6 * alpha)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	_ink.draw_style_box(sb, r)
	_ink.draw_string(_font(), r.position + Vector2(16, 22), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(CREAM, alpha))


## The one-time line, on parchment, in free space — never on a wheel card or the hand.
func _draw_lesson() -> void:
	var part := "hand" if _lesson == "shift" else "wheel"
	var words := COPY.text("keys.lesson." + _lesson, "Press Tab to read.")
	var px := 20
	var size := Vector2(_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 36.0, 44.0)
	var view := get_viewport().get_visible_rect()
	var vp: Vector2 = view.size
	var hand := _hand_block_rect()
	var blocks: Array = []
	var disks: Array = []
	var open: Rect2 = _open_card()
	if open.size.x >= 8.0:
		blocks.append(open)
	if hand.size.x >= 8.0:
		blocks.append(hand)
	var hub := Vector2(vp.x * 0.5, vp.y * 0.42)
	var rim := 320.0
	var at: Vector2
	if part == "wheel" and main.wheel_view != null:
		hub = main.wheel_view.hub_center_global()
		rim = _rim() + 8.0
		_ink.draw_arc(hub, _rim() + 4.0, 0.0, TAU, 96, GOLD, 5.0, true)
		disks.append({"c": hub, "r": rim})
		## Top-of-wheel monster faces (Eel etc.) are hard avoids, not only the disk.
		blocks.append_array(_wheel_slice_blocks())
		var cands: Array = FREE.banner_candidates(vp, size, hub, rim, hand)
		at = FREE.place(vp, size, cands, blocks, disks)
	else:
		var r := _union(_second_row())
		_frame(r.grow(5.0), GOLD, 3)
		if r.size.x >= 8.0:
			blocks.append(r.grow(6.0))
		var prefer := Vector2(maxf(view.position.x + 8.0, _shift_spot().x - 36.0 - size.x), r.get_center().y - 22.0)
		var cands_h: Array = [prefer]
		cands_h.append_array(FREE.banner_candidates(vp, size, hub, rim, hand))
		at = FREE.place(vp, size, cands_h, blocks, disks)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("f0e2c0")
	sb.border_color = Color("8a5a2e")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(7)
	_ink.draw_style_box(sb, Rect2(at, size))
	_ink.draw_string(_font(), at + Vector2(18, 29), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("3a2414"))


## Hotbar / hand row the banner must not cover.
func _hand_block_rect() -> Rect2:
	if main == null:
		return Rect2()
	if main.has_method("tutorial_hotbar_rect"):
		var r: Rect2 = main.tutorial_hotbar_rect()
		if r.size.x >= 8.0:
			return r
	if main.get("hotbar_panel") != null and is_instance_valid(main.hotbar_panel) and main.hotbar_panel.visible:
		return main.hotbar_panel.get_global_rect()
	if main.get("hotbar_box") != null and is_instance_valid(main.hotbar_box) and main.hotbar_box.visible:
		return main.hotbar_box.get_global_rect()
	return Rect2()


## Each wheel seat face — lesson parchment must not land on a card being read.
func _wheel_slice_blocks() -> Array:
	var out: Array = []
	if main == null or main.wheel_view == null or not main.wheel_view.has_method("slice_avoid_global"):
		return out
	var n: int = main.wheel.size() if main.get("wheel") != null else 0
	for i in n:
		var r: Rect2 = main.wheel_view.slice_avoid_global(i)
		if r.size.x >= 8.0 and r.size.y >= 8.0:
			out.append(r.grow(4.0))
	return out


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
	if bool(t.get("fight", false)) and not showing():
		## The quiet look: small, and only Space stands out.
		bright = str(t.get("bind", "")) == "spin" or str(t.tag) == "pick" or (str(t.tag) == "item" and int(t.row) == 1)
	var px := 17 if showing() or str(t.tag) == "pick" else 15
	var arrow: bool = word in ["LEFT", "RIGHT"]
	var w: float = 12.0 if arrow else _font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var box := Vector2(maxf(px + 7.0, w + 13.0 + (12.0 if shifted else 0.0)), px + 8.0)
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
	_ink.draw_string(_font(), Vector2(x, mid.y + 6.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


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


## Under a picked-out loot item: how to take it.
func _draw_confirm_line() -> void:
	## Wave 2 Batch C: remove "Press 2 again, or Enter, to take it."
	return


## One line saying what the keys do here.
func _draw_legend(a: float) -> void:
	var words := COPY.text("keys.legend.menu", "")
	if words != "":
		var view := get_viewport().get_visible_rect()
		_strip(words, Vector2(view.get_center().x, view.position.y + 26.0), a)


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
