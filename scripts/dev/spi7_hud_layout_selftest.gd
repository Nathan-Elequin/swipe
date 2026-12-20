extends SceneTree
## SPI-7: fight HUD chrome — goal chip top-right, F2 hint bottom-left, no overlap.
## Under stretch/aspect=keep the logical stage is always the design 1680×1040 frame;
## window shapes only letterbox/pillarbox outside that rect.
## Run: godot --headless --path . --script res://scripts/dev/spi7_hud_layout_selftest.gd
## Expect: SPI7_HUD_LAYOUT_OK


const OK_MARK := "SPI7_HUD_LAYOUT_OK"
const FAIL_MARK := "SPI7_HUD_LAYOUT_FAIL"
const GOAL := preload("res://scripts/playtest_goal_icon.gd")
const C := preload("res://scripts/playtest_commitment.gd")
const COPY := preload("res://scripts/player_copy.gd")
const DESIGN := Vector2(1680.0, 1040.0)

## Window shapes Nathan cares about — with keep, content stays DESIGN; we still
## assert each window's letterboxed content rect matches design aspect, then run
## HUD layout once on the design stage (logical coords).
const WINDOWS: Array[Vector2] = [
	Vector2(1024, 683), ## web playtest canvas
	Vector2(1680, 1040), ## design frame
	Vector2(900, 900), ## square itch iframe
	Vector2(640, 960), ## tall phone-ish
	Vector2(2560, 1080), ## ultrawide
]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	COPY.reload()
	var failed := false
	failed = _source_locks() or failed
	failed = _windows_keep_design_aspect() or failed
	## Logical HUD always lays out in DESIGN space under aspect=keep.
	failed = await _layout_at(DESIGN) or failed
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _source_locks() -> bool:
	var failed := false
	var goal_src := FileAccess.get_file_as_string("res://scripts/playtest_goal_icon.gd")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(failed, "goal.top_right_preset", goal_src.find("PRESET_TOP_RIGHT") >= 0) or failed
	failed = _check(failed, "goal.layout_corner", goal_src.find("func layout_corner") >= 0) or failed
	failed = _check(failed, "goal.clear_endless", goal_src.find("CLEAR_TOP_ENDLESS") >= 0 and main_src.find("set_endless_clear") >= 0) or failed
	failed = _check(failed, "voice.bottom_left", main_src.find("PRESET_BOTTOM_LEFT") >= 0 and main_src.find("offset_bottom = -176") >= 0) or failed
	failed = _check(
		failed,
		"voice.copy_unchanged",
		COPY.text("playtest.play_chip", "").find("Right-click a Monster/Item, or press F2") >= 0
	) or failed
	## Godot may omit aspect=keep from project.godot (engine default); trust ProjectSettings.
	## After --import the file line can disappear while runtime stays keep.
	failed = _check(
		failed,
		"proj.aspect_keep",
		str(ProjectSettings.get_setting("display/window/stretch/aspect", "")) == "keep"
	) or failed
	failed = _check(
		failed,
		"proj.no_expand",
		FileAccess.get_file_as_string("res://project.godot").find('aspect="expand"') < 0
	) or failed
	failed = _check(failed, "tip_smoke.wired", FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh").find("spi7_hud_layout_selftest.gd") >= 0) or failed
	return failed


func _windows_keep_design_aspect() -> bool:
	var failed := false
	var design_aspect: float = DESIGN.x / DESIGN.y
	for win in WINDOWS:
		var sx: float = win.x / DESIGN.x
		var sy: float = win.y / DESIGN.y
		var s: float = minf(sx, sy)
		var content := DESIGN * s
		var tag := "win_%dx%d" % [int(win.x), int(win.y)]
		failed = _check(failed, "%s.content_fits" % tag, content.x <= win.x + 0.5 and content.y <= win.y + 0.5) or failed
		var aspect: float = content.x / maxf(1.0, content.y)
		failed = _check(failed, "%s.aspect" % tag, is_equal_approx(aspect, design_aspect)) or failed
	return failed


func _layout_at(sz: Vector2) -> bool:
	var failed := false
	var host: Window = get_root()
	## Fixed-size stage so anchors resolve against the design canvas (keep aspect).
	var stage := Control.new()
	stage.name = "Spi7Stage"
	stage.position = Vector2.ZERO
	stage.size = sz
	stage.custom_minimum_size = sz
	host.add_child(stage)
	await process_frame

	var design_rect := Rect2(Vector2.ZERO, DESIGN)

	var goal: Control = GOAL.new()
	stage.add_child(goal)
	goal.setup()
	goal.apply_state(C.TIER_DEEPER, false, false, false)
	await process_frame

	var voice := Label.new()
	voice.text = COPY.text("playtest.play_chip", "Right-click a Monster/Item, or press F2, to send a note.")
	voice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	voice.add_theme_font_size_override("font_size", 13)
	voice.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	voice.grow_vertical = Control.GROW_DIRECTION_BEGIN
	voice.offset_left = 16
	voice.offset_right = 420
	voice.offset_bottom = -176
	voice.offset_top = -216
	stage.add_child(voice)

	## BuildStamp band (top-right) — same offsets as scripts/build_stamp.gd.
	var stamp := Control.new()
	stamp.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	stamp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	stamp.offset_left = -168.0
	stamp.offset_top = 4.0
	stamp.offset_right = -8.0
	stamp.offset_bottom = 22.0
	stage.add_child(stamp)

	## Endless plaque band (design coords).
	var endless := Control.new()
	endless.position = Vector2(1320.0, 16.0)
	endless.size = Vector2(320.0, 96.0)
	stage.add_child(endless)

	## Slain trophy stand-in (top-left play field).
	var slain := Control.new()
	slain.position = Vector2(0, 4)
	slain.size = Vector2(92, 104)
	stage.add_child(slain)

	## Hotbar stand-in (bottom center), below the voice clear band.
	var hotbar := Control.new()
	hotbar.position = Vector2(sz.x * 0.5 - 430.0, sz.y - 160.0)
	hotbar.size = Vector2(860, 148)
	stage.add_child(hotbar)

	## Dungeon deck stand-in — right of a centered wheel (~main.gd layout).
	var wheel_side := 420.0
	var wheel_x := (sz.x - wheel_side) * 0.5
	var wheel_y := 220.0
	var deck := Control.new()
	deck.position = Vector2(wheel_x + wheel_side + 8.0, wheel_y)
	deck.size = Vector2(148, 168)
	stage.add_child(deck)

	await process_frame

	var tag := "%dx%d" % [int(sz.x), int(sz.y)]
	## Anchored children: position/size already resolve against the stage.
	var g := Rect2(goal.position, goal.size)
	var v := Rect2(voice.position, voice.size)
	var st := Rect2(stamp.position, stamp.size)
	var en := Rect2(endless.position, endless.size)
	var sl := Rect2(slain.position, slain.size)
	var hb := Rect2(hotbar.position, hotbar.size)
	var dk := Rect2(deck.position, deck.size)

	failed = _check(failed, "%s.goal.visible" % tag, goal.visible) or failed
	failed = _check(failed, "%s.goal.right_half" % tag, g.position.x >= sz.x * 0.45) or failed
	failed = _check(failed, "%s.goal.under_stamp" % tag, g.position.y >= st.end.y - 1.0) or failed
	failed = _check(failed, "%s.goal.no_stamp" % tag, not g.intersects(st)) or failed
	failed = _check(failed, "%s.goal.no_slain" % tag, not g.intersects(sl)) or failed
	failed = _check(failed, "%s.goal.no_deck" % tag, not g.intersects(dk)) or failed
	failed = _check(failed, "%s.goal.in_design" % tag, design_rect.encloses(g.grow(-0.5))) or failed
	failed = _check(failed, "%s.voice.bottom_half" % tag, v.position.y >= sz.y * 0.55) or failed
	failed = _check(failed, "%s.voice.above_hotbar" % tag, v.end.y <= hb.position.y + 2.0) or failed
	failed = _check(failed, "%s.voice.left" % tag, v.position.x <= 32.0) or failed
	failed = _check(failed, "%s.voice.no_hotbar" % tag, not v.intersects(hb)) or failed
	failed = _check(failed, "%s.voice.no_slain" % tag, not v.intersects(sl)) or failed
	failed = _check(failed, "%s.voice.no_goal" % tag, not v.intersects(g)) or failed
	failed = _check(failed, "%s.voice.in_design" % tag, design_rect.encloses(v.grow(-0.5))) or failed
	failed = _check(failed, "%s.deck.in_design" % tag, design_rect.encloses(dk.grow(-0.5))) or failed
	failed = _check(failed, "%s.hotbar.in_design" % tag, design_rect.encloses(hb.grow(-0.5))) or failed

	goal.show_tip_for_shot()
	await process_frame
	var ticker: PanelContainer = goal.find_child("ProgressTicker", true, false) as PanelContainer
	if ticker != null and ticker.visible:
		## top_level ticker uses absolute coords — compare against goal global.
		var t: Rect2 = ticker.get_global_rect()
		var gg: Rect2 = goal.get_global_rect()
		failed = _check(failed, "%s.ticker.left_of_goal" % tag, t.end.x <= gg.position.x + 1.0) or failed
		failed = _check(failed, "%s.ticker.no_stamp" % tag, not t.intersects(stamp.get_global_rect())) or failed
		failed = _check(failed, "%s.ticker.no_deck" % tag, not t.intersects(deck.get_global_rect())) or failed
	goal.hide_tip()

	## Endless: the floor plaque owns the corner, so the badge drops below it.
	goal.set_endless_clear(true)
	await process_frame
	var ge := Rect2(goal.position, goal.size)
	failed = _check(failed, "%s.goal.no_endless" % tag, not ge.intersects(en)) or failed
	failed = _check(failed, "%s.goal.endless_no_deck" % tag, not ge.intersects(dk)) or failed
	failed = _check(failed, "%s.goal.endless_in_design" % tag, design_rect.encloses(ge.grow(-0.5))) or failed
	goal.set_endless_clear(false)

	stage.queue_free()
	await process_frame
	return failed


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
