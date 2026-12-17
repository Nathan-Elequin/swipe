extends SceneTree
## Comfort settings: "Hover text: large" and Fullscreen.
## Run: godot --headless --path . --script res://scripts/dev/comfort_settings_selftest.gd
## Expect COMFORT_SETTINGS_OK.

const MAIN_SCENE := "res://scenes/main.tscn"
const PANEL := preload("res://scripts/ui/settings_panel.gd")
const CLAMP := preload("res://scripts/ui/tooltip_clamp.gd")

var main: Node
var failed := false


func _initialize() -> void:
	change_scene_to_file(MAIN_SCENE)
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	_check("main boots", main != null)
	if main != null:
		for i in 30:
			await process_frame
		paused = false
		await _run()
	print("COMFORT_SETTINGS_FAIL" if failed else "COMFORT_SETTINGS_OK")
	quit(1 if failed else 0)


func _run() -> void:
	var sfx = main.sfx
	_check("starts at normal size", not bool(sfx.hover_text_large) and is_equal_approx(float(sfx.hover_text_scale()), 1.0))

	var panel = PANEL.new()
	root.add_child(panel)
	panel.setup(sfx, true)
	panel.show_page("video")
	_check("Hover text row shows on the video page", panel._btn_hover_text != null and panel._btn_hover_text.visible)
	_check("Fullscreen row shows on the video page", panel._btn_fullscreen != null and panel._btn_fullscreen.visible)
	_check("Hover text reads normal", str(panel._btn_hover_text.text).to_lower().find("normal") >= 0)
	_check("Fullscreen reads off", str(panel._btn_fullscreen.text).to_lower().find("off") >= 0)
	panel.show_page("sound")
	_check("both hide on the sound page", not panel._btn_hover_text.visible and not panel._btn_fullscreen.visible)

	panel._btn_hover_text.pressed.emit()
	_check("one press turns large on", bool(sfx.hover_text_large) and str(panel._btn_hover_text.text).to_lower().find("large") >= 0)
	_check("large is bigger than normal", float(sfx.hover_text_scale()) > 1.05)

	panel.show_page("video")
	_check("Key labels row shows on the video page and starts on", panel._btn_key_labels.visible and str(panel._btn_key_labels.text).to_lower().find("on") >= 0)
	panel._btn_key_labels.pressed.emit()
	_check("one press turns key labels off", not bool(sfx.key_labels) and str(panel._btn_key_labels.text).to_lower().find("off") >= 0)
	sfx.key_labels = true
	sfx._load_save()
	_check("key labels stay off after a reload", not bool(sfx.key_labels))
	sfx.set_key_labels(true)

	## Saved and loaded with the other settings.
	sfx.hover_text_large = false
	sfx._load_save()
	_check("the choice survives a reload", bool(sfx.hover_text_large))

	## Pressing Fullscreen must never break the game, even where it cannot work.
	panel._btn_fullscreen.pressed.emit()
	await process_frame
	_check("Fullscreen press is safe when it cannot apply", str(panel._btn_fullscreen.text) != "")

	## The larger box still lands fully on screen, drawn at the larger size.
	main.in_tutorial = false
	var view: Vector2 = main.get_viewport_rect().size
	var safe: Rect2 = CLAMP.bounds(view).grow(1.0)
	for corner in [Vector2(view.x - 20.0, view.y - 20.0), Vector2(20.0, 20.0), Vector2(view.x - 20.0, 20.0), Vector2(20.0, view.y - 20.0)]:
		main.fly_tip.show_text("Stone Wall", "Gain 4 Block. Block wears off after the monster swings, so this is a long line of text to make the box tall.")
		## Place in the same frame: with nothing hovered the game hides the box next frame.
		main.fly_tip.visible = true
		main._place_fly(null, corner)
		var drawn: Rect2 = main._fly_tip_rect()
		_check("large box at %s stays on screen (%s)" % [corner, drawn], safe.encloses(drawn))
		_check("large box is drawn larger", is_equal_approx(main.fly_tip.scale.x, float(sfx.hover_text_scale())))
	var large_w: float = main._fly_tip_rect().size.x

	sfx.set_hover_text_large(false)
	main.fly_tip.show_text("Stone Wall", "Gain 4 Block.")
	main.fly_tip.visible = true
	main._place_fly(null, Vector2(400, 400))
	_check("normal box is drawn at normal size", is_equal_approx(main.fly_tip.scale.x, 1.0))
	_check("large really was wider", large_w > main._fly_tip_rect().size.x + 20.0)

	## The tutorial is laid out around the normal box, so it never grows there.
	sfx.set_hover_text_large(true)
	main.in_tutorial = true
	_check("tutorial keeps the normal size", is_equal_approx(float(main._hover_text_scale()), 1.0))
	main.in_tutorial = false
	sfx.set_hover_text_large(false)
	main.fly_tip.hide_plate()
	panel.queue_free()


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
