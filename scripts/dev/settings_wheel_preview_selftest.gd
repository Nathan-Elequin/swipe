extends SceneTree
## Settings & Wheel Key Bindings — Option C Compact Drawer + Live Wheel Preview.
## Run: godot --headless --path . --script res://scripts/dev/settings_wheel_preview_selftest.gd
## Expect SETTINGS_WHEEL_PREVIEW_OK.

const PANEL := preload("res://scripts/ui/settings_panel.gd")
const KEYS := preload("res://scripts/ui/key_wheel.gd")
const BINDS := preload("res://scripts/keys/key_binds.gd")

var failed := false


class FakeAudio extends RefCounted:
	var fight_keys: Dictionary = {}

	func set_fight_keys(map: Dictionary) -> void:
		fight_keys = BINDS.clean(map)
		BINDS.use(fight_keys)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	BINDS.use({})
	_source_contract()
	await _panel_layout()
	await _live_demo()
	print("SETTINGS_WHEEL_PREVIEW_FAIL" if failed else "SETTINGS_WHEEL_PREVIEW_OK")
	quit(1 if failed else 0)


func _source_contract() -> void:
	var wheel_src := FileAccess.get_file_as_string("res://scripts/ui/key_wheel.gd")
	var panel_src := FileAccess.get_file_as_string("res://scripts/ui/settings_panel.gd")
	var boss_src := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	_check("preview uses DEMO_SPIN_S 1.56", wheel_src.find("DEMO_SPIN_S := 1.56") >= 0)
	_check("preview uses cubic in-out", wheel_src.find("TRANS_CUBIC") >= 0 and wheel_src.find("EASE_IN_OUT") >= 0)
	_check("upward curved arrows", wheel_src.find("ARROW_START_OFF") >= 0 and wheel_src.find("_draw_arrow") >= 0)
	_check("keycaps on move arrows", wheel_src.find("move_left") >= 0 and wheel_src.find("_cap_at") >= 0)
	_check("combat SPIN_DURATION untouched", boss_src.find("const SPIN_DURATION := 1.56") >= 0)
	_check("drawer + preview layout", panel_src.find("KeysDrawer") >= 0 and panel_src.find("KEYS_W") >= 0)
	## No second in-drawer KeysTitle — plaque/crest owns the page name (audit screen 15).
	_check("no duplicate KeysTitle in drawer", panel_src.find('name = "KeysTitle"') < 0)
	_check("no Tier in keys UI sources", wheel_src.find("Tier") < 0 and panel_src.find("\"Tier\"") < 0)
	_check("A/D defaults in key_binds", FileAccess.get_file_as_string("res://scripts/keys/key_binds.gd").find('"move_left": "A"') >= 0)


func _panel_layout() -> void:
	var audio := FakeAudio.new()
	var panel = PANEL.new()
	root.add_child(panel)
	panel.setup(audio, true)
	panel.show_page("keys")
	await process_frame
	await process_frame
	_check("Keys page is wide", panel.is_wide() and panel.page() == "keys")
	_check("drawer exists", panel._keys_drawer != null and panel._keys_drawer.visible)
	_check("no in-drawer KeysTitle", panel._keys_title == null)
	_check("single KeysDrawer only", panel.find_children("KeysDrawer", "", true, false).size() == 1)
	_check("live wheel preview exists", panel._key_wheel != null and panel._key_wheel.visible)
	_check("five rebind rows", panel._key_rows.size() == 5)
	for a in BINDS.ACTIONS:
		var b: Button = panel._key_rows[a]
		_check("%s row seated in drawer" % a, b.get_parent() == panel._keys_drawer and b.visible)
		var r := Rect2(b.position, b.size)
		_check("%s row inside drawer" % a, Rect2(Vector2.ZERO, panel._keys_drawer.size).grow(2).encloses(r))
	_check("reset in drawer", panel._btn_keys_reset.get_parent() == panel._keys_drawer)
	_check("keys page fits design height", panel._keys_page.size.y < 900.0)
	_check("keys page wider than video grid", panel._keys_page.size.x >= 700.0)
	## Caps answer clicks (left/right ride the curved arrows after first draw).
	panel._key_wheel.queue_redraw()
	await process_frame
	for a in ["spin", "move_left", "move_right", "undo", "redo"]:
		var cr: Rect2 = panel._key_wheel.cap_rect(a)
		_check("wheel answers click on " + a, panel._key_wheel.action_at(cr.get_center()) == a)
	panel.queue_free()
	await process_frame


func _live_demo() -> void:
	var w = KEYS.new()
	root.add_child(w)
	await process_frame
	_check("CAP_AT has five actions", KEYS.CAP_AT.size() >= 5)
	_check("demo method present", w.has_method("demo"))
	var before: float = float(w.get("_rot"))
	w.demo("move_right")
	await create_timer(0.15, true, false, true).timeout
	_check("demo rotates the preview", not is_equal_approx(float(w.get("_rot")), before) or str(w.get("_demo_action")) == "move_right")
	w.listening = "move_left"
	_check("listening shows ?", w._cap_text("move_left") == "?")
	BINDS.use({})
	w.listening = ""
	_check("default A/D labels on arrows", w._cap_text("move_left") == "A" and w._cap_text("move_right") == "D")
	_check("no bare < > labels", w._cap_text("move_left") != "<" and w._cap_text("move_right") != ">")
	BINDS.use({"move_left": "LEFT", "move_right": "RIGHT"})
	_check("LEFT/RIGHT still map to A/D glyphs", w._cap_text("move_left") == "A" and w._cap_text("move_right") == "D")
	BINDS.use({})
	w.queue_free()


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
	else:
		print("PASS ", label)
