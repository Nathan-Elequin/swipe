extends SceneTree
## Capture approved deck-draw FX frames at SPEC timestamps.
## Run: godot --headless --path . -s res://scripts/dev/deck_draw_fx_frames.gd
## Expect: DECK_DRAW_FX_FRAMES_OK + PNGs under design/audit-shots/deck-draw-fx/


const DECK_DRAW_FX := preload("res://scripts/fx/deck_draw_fx.gd")
const DUNGEON_DECK := preload("res://scripts/dungeon_deck.gd")

const OUT_DIR := "res://design/audit-shots/deck-draw-fx"
const OUT_ABS := "design/audit-shots/deck-draw-fx"
const W := 1680
const H := 1040
const TIMES_MS := [40, 160, 300, 420, 530, 650, 800, 900, 1050, 1350]

var _marks := {
	"present_ms": -1,
	"seat_ms": -1,
	"input_ms": -1,
	"flip0_ms": -1,
	"flip1_ms": -1,
}
var _play_done := false
var _play_result := {}
var _fx: Control


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	ProjectSettings.set_setting("deck_draw_fx/enabled", true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var host := Node.new()
	root.add_child(host)
	var root_ctl := Control.new()
	root_ctl.size = Vector2(W, H)
	root_ctl.custom_minimum_size = Vector2(W, H)
	host.add_child(root_ctl)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("1a1612")
	root_ctl.add_child(bg)
	var wheel := ColorRect.new()
	wheel.position = Vector2(520, 120)
	wheel.size = Vector2(640, 640)
	wheel.color = Color("2a241c")
	root_ctl.add_child(wheel)
	var seat_mark := ColorRect.new()
	seat_mark.size = Vector2(12, 12)
	seat_mark.position = Vector2(840, 76) - seat_mark.size * 0.5
	seat_mark.color = Color("e8c36a")
	root_ctl.add_child(seat_mark)
	var dest_a := ColorRect.new()
	dest_a.size = Vector2(8, 8)
	dest_a.position = Vector2(1300, 400) - dest_a.size * 0.5
	dest_a.color = Color("c08050")
	root_ctl.add_child(dest_a)
	var dest_b := ColorRect.new()
	dest_b.size = Vector2(8, 8)
	dest_b.position = Vector2(1500, 400) - dest_b.size * 0.5
	dest_b.color = Color("c08050")
	root_ctl.add_child(dest_b)
	var layer := CanvasLayer.new()
	root_ctl.add_child(layer)
	_fx = DECK_DRAW_FX.attach(layer)
	var deck = DUNGEON_DECK.new()
	deck.setup()
	deck.set_count(3)
	var dragon: Texture2D = _load_dragon()
	deck.set_peek(dragon, "Dragon", 3)
	deck.position = Vector2(1200, 40)
	root_ctl.add_child(deck)
	await process_frame
	await process_frame
	deck.fx_begin_draw()
	## Fire play without awaiting so we can capture mid-beat.
	_start_play(deck, host, wheel, dragon)
	## Wait until the beat clock starts inside _play_full.
	var beat0 := 0
	for _i in 120:
		beat0 = int(_fx.get("_beat0_ms"))
		if beat0 > 0:
			break
		await process_frame
	if beat0 <= 0:
		print("FAIL: beat clock never started")
		print("DECK_DRAW_FX_FRAMES_FAIL")
		quit(1)
		return
	await _capture_loop(beat0)
	for _i in 180:
		if _play_done:
			break
		await process_frame
	var failed := false
	failed = _check(failed, "play ok", bool(_play_result.get("ok", false))) or failed
	failed = _check(failed, "draft_presented", bool(_play_result.get("draft_presented", false))) or failed
	failed = _check(failed, "seated", bool(_play_result.get("seated", false))) or failed
	var present_ms: int = int(_marks["present_ms"])
	var seat_ms: int = int(_marks["seat_ms"])
	var input_ms: int = int(_marks["input_ms"])
	## Timings are from beat0 wall clock; allow wider windows under slow OpenGL frames.
	failed = _check(failed, "present fired", present_ms > 0) or failed
	failed = _check(failed, "seat after present", seat_ms >= present_ms) or failed
	failed = _check(failed, "input after seat", input_ms >= seat_ms) or failed
	## Under Xvfb/llvmpipe, capture frames can stretch wall-clock; order still matters.
	failed = _check(
		failed,
		"flip0 then flip1 (same frame OK under slow capture)",
		int(_marks["flip0_ms"]) > 0 and int(_marks["flip1_ms"]) >= int(_marks["flip0_ms"])
	) or failed
	failed = _check(failed, "seat before input", seat_ms > 0 and input_ms >= seat_ms) or failed
	for ms in TIMES_MS:
		var path := "%s/frame_%04d.png" % [OUT_ABS, ms]
		failed = _check(failed, "frame %d exists" % ms, FileAccess.file_exists(path)) or failed
	failed = _build_contact_sheet() or failed
	## Position sanity from late frames (probes printed during capture).
	failed = _check_positions() or failed
	print(
		"MARKS present=%d seat=%d input=%d flip0=%d flip1=%d"
		% [present_ms, seat_ms, input_ms, int(_marks["flip0_ms"]), int(_marks["flip1_ms"])]
	)
	if failed:
		print("DECK_DRAW_FX_FRAMES_FAIL")
		quit(1)
		return
	print("DECK_DRAW_FX_FRAMES_OK")
	quit(0)


func _start_play(deck, host: Node, wheel: Control, dragon: Texture2D) -> void:
	var result: Dictionary = await _fx.play({
		"deck": deck,
		"host": host,
		"wheel": wheel,
		"wheel_rect": wheel.get_global_rect(),
		"seat_global": Vector2(840, 76),
		"tier": 3,
		"hidden": false,
		"monster_tex": dragon,
		"monster_name": "Dragon",
		"item_dests": [Vector2(1300, 400), Vector2(1500, 400)],
		"stale": Callable(self, "_never_stale"),
		"on_present_draft": Callable(self, "_on_present"),
		"on_seat": Callable(self, "_on_seat"),
		"on_flip_item": Callable(self, "_on_flip_item"),
		"on_input_ready": Callable(self, "_on_input"),
	})
	_play_result = result
	_play_done = true


func _never_stale() -> bool:
	return false


func _on_present() -> void:
	_marks["present_ms"] = Time.get_ticks_msec() - int(_fx.get("_beat0_ms"))


func _on_seat() -> void:
	_marks["seat_ms"] = Time.get_ticks_msec() - int(_fx.get("_beat0_ms"))


func _on_flip_item(side: int) -> void:
	_marks["flip%d_ms" % side] = Time.get_ticks_msec() - int(_fx.get("_beat0_ms"))


func _on_input() -> void:
	_marks["input_ms"] = Time.get_ticks_msec() - int(_fx.get("_beat0_ms"))


func _capture_loop(beat0: int) -> void:
	var shot_i := 0
	while shot_i < TIMES_MS.size():
		var target: int = int(TIMES_MS[shot_i])
		var elapsed: int = Time.get_ticks_msec() - beat0
		if elapsed + 8 >= target:
			await process_frame
			_save_frame(target)
			_probe(target)
			shot_i += 1
		else:
			await process_frame


func _probe(ms: int) -> void:
	var card: Control = _fx.get("_drawn") as Control
	var monster: Control = _fx.get("_monster") as Control
	var flyers: Array = []
	var fly_var: Variant = _fx.get("_flyers")
	if fly_var is Array:
		flyers = fly_var
	var card_c := Vector2.ZERO
	var card_sx := -1.0
	if card != null and is_instance_valid(card):
		card_c = card.global_position + card.pivot_offset
		card_sx = card.scale.x
	var mon_c := Vector2.ZERO
	if monster != null and is_instance_valid(monster):
		## Report visual center (seat anchor), not the feet pivot point.
		var feet: Vector2 = monster.global_position + monster.pivot_offset
		mon_c = feet - Vector2(0.0, monster.size.y * 0.5 * absf(monster.scale.y))
	var f0 := Vector2.ZERO
	var f1 := Vector2.ZERO
	if flyers.size() > 0 and flyers[0] != null and is_instance_valid(flyers[0]):
		f0 = (flyers[0] as Control).global_position + (flyers[0] as Control).pivot_offset
	if flyers.size() > 1 and flyers[1] != null and is_instance_valid(flyers[1]):
		f1 = (flyers[1] as Control).global_position + (flyers[1] as Control).pivot_offset
	print(
		"PROBE %dms card=%s scale_x=%.2f mon=%s fly0=%s fly1=%s"
		% [ms, str(card_c.round()), card_sx, str(mon_c.round()), str(f0.round()), str(f1.round())]
	)
	## Persist probes for position checks.
	_marks["probe_%d" % ms] = {
		"card": card_c,
		"card_sx": card_sx,
		"mon": mon_c,
		"fly0": f0,
		"fly1": f1,
	}


func _check_positions() -> bool:
	var failed := false
	## Stage F is deck_center + (120,187); with deck near x=1200 the card sits ~1320–1450.
	var p160: Dictionary = _marks.get("probe_160", {}) as Dictionary
	var p300: Dictionary = _marks.get("probe_300", {}) as Dictionary
	if not p160.is_empty() and not p300.is_empty():
		var c160: Vector2 = p160.get("card", Vector2.ZERO)
		var c300: Vector2 = p300.get("card", Vector2.ZERO)
		failed = _check(
			failed,
			"160–300ms card at stage (y≥250, not stuck at deck y~90)",
			c160.y >= 250.0 and c300.y >= 250.0 and c300.x >= 1200.0
		) or failed
	## After split the monster must travel toward the seat; items toward pick-two.
	var p800: Dictionary = _marks.get("probe_800", {}) as Dictionary
	if not p800.is_empty():
		var mon800: Vector2 = p800.get("mon", Vector2.ZERO)
		failed = _check(
			failed,
			"800ms monster in flight (not stuck at deck)",
			mon800 != Vector2.ZERO and mon800.y < 280.0 and mon800.x < 1450.0
		) or failed
		var fly0: Vector2 = p800.get("fly0", Vector2.ZERO)
		var fly1: Vector2 = p800.get("fly1", Vector2.ZERO)
		failed = _check(
			failed,
			"800ms items near destinations",
			fly0.distance_to(Vector2(1300, 400)) < 160.0
			and fly1.distance_to(Vector2(1500, 400)) < 160.0
		) or failed
	var p900: Dictionary = _marks.get("probe_900", {}) as Dictionary
	if not p900.is_empty():
		var mon900: Vector2 = p900.get("mon", Vector2.ZERO)
		failed = _check(
			failed,
			"900ms monster near seat (840,76)",
			mon900.distance_to(Vector2(840, 76)) < 280.0
		) or failed
		var p1050: Dictionary = _marks.get("probe_1050", {}) as Dictionary
		if not p1050.is_empty():
			var mon1050: Vector2 = p1050.get("mon", Vector2.ZERO)
			failed = _check(
				failed,
				"1050ms monster settled near seat",
				mon1050.distance_to(Vector2(840, 76)) < 160.0
			) or failed
		var fly0b: Vector2 = p900.get("fly0", Vector2.ZERO)
		var fly1b: Vector2 = p900.get("fly1", Vector2.ZERO)
		if fly0b != Vector2.ZERO:
			failed = _check(
				failed,
				"900ms left item near dest (1300,400) or hidden",
				fly0b.distance_to(Vector2(1300, 400)) < 80.0
			) or failed
		if fly1b != Vector2.ZERO:
			failed = _check(
				failed,
				"900ms right item near dest (1500,400) or hidden",
				fly1b.distance_to(Vector2(1500, 400)) < 80.0
			) or failed
	return failed


func _save_frame(ms: int) -> void:
	var vp := get_root().get_viewport()
	var tex: ViewportTexture = vp.get_texture()
	if tex == null:
		print("FAIL: no viewport texture at %d" % ms)
		return
	var img: Image = tex.get_image()
	if img == null:
		print("FAIL: no image at %d" % ms)
		return
	if img.get_width() != W or img.get_height() != H:
		img.resize(W, H, Image.INTERPOLATE_NEAREST)
	var path := "%s/frame_%04d.png" % [OUT_DIR, ms]
	var err := img.save_png(path)
	if err != OK:
		print("FAIL: save_png %s err=%s" % [path, err])
	else:
		print("ok: saved frame_%04d.png" % ms)


func _build_contact_sheet() -> bool:
	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	var script_path := abs_dir.path_join("_mk_sheet.py")
	var lines: PackedStringArray = PackedStringArray([
		"from PIL import Image",
		"import os",
		"times = [40, 160, 300, 420, 530, 650, 800, 900, 1050, 1350]",
		"d = " + var_to_str(abs_dir),
		"thumbs = []",
		"for t in times:",
		"    p = os.path.join(d, 'frame_%04d.png' % t)",
		"    im = Image.open(p).convert('RGBA')",
		"    im = im.resize((336, 208), Image.NEAREST)",
		"    thumbs.append(im)",
		"cols, rows = 5, 2",
		"sheet = Image.new('RGBA', (cols * 336, rows * 208), (26, 22, 18, 255))",
		"for i, im in enumerate(thumbs):",
		"    x = (i % cols) * 336",
		"    y = (i // cols) * 208",
		"    sheet.paste(im, (x, y))",
		"sheet.save(os.path.join(d, 'contact_sheet.png'))",
		"print('CONTACT_OK')",
	])
	var f := FileAccess.open(script_path, FileAccess.WRITE)
	if f == null:
		return _check(false, "contact sheet write script", false)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	var out: Array = []
	var code: int = OS.execute("python3", [script_path], out, true)
	print("\n".join(PackedStringArray(out)))
	var ok: bool = code == 0 and FileAccess.file_exists(OUT_DIR.path_join("contact_sheet.png"))
	return _check(false, "contact sheet", ok)


func _load_dragon() -> Texture2D:
	var paths := [
		"res://assets/dungeon/extra/dragon.png",
		"res://assets/dungeon/anim/facing/dragon_facing_idle_f0.png",
		"res://assets/dungeon/anim/wheel/dragon_wheel_idle_f0.png",
	]
	for p in paths:
		if ResourceLoader.exists(p):
			return load(p) as Texture2D
	## Fallback: solid block so the sprite is still visible in frames.
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color("c04040"))
	for x in range(64):
		img.set_pixel(x, 0, Color("100e0c"))
		img.set_pixel(x, 63, Color("100e0c"))
		img.set_pixel(0, x, Color("100e0c"))
		img.set_pixel(63, x, Color("100e0c"))
	return ImageTexture.create_from_image(img)


func _check(failed: bool, label: String, ok: bool) -> bool:
	if not ok:
		print("FAIL: ", label)
		return true
	print("ok: ", label)
	return failed
