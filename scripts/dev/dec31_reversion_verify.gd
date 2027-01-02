extends SceneTree
## Render Fairweather spin/lose frames + Sprout side-run frames for the Dec 31 restore PR.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 --script res://scripts/dev/dec31_reversion_verify.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OUT := "res://design/audit-shots/cursor/dec31_reversion/"

var main = null

func _initialize() -> void:
	await _boot()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var bad := false
	bad = await _fairweather_frames() or bad
	bad = _sprout_run_frames() or bad
	print("DEC31_REVERSION_VERIFY_OK" if not bad else "DEC31_REVERSION_VERIFY_FAIL")
	quit(1 if bad else 0)


func _boot() -> void:
	var lib = LIB.new()
	lib.boot(self)
	await process_frame
	await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await process_frame
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		push_error("no image for %s" % name)
		return
	var path := OUT + name
	img.save_png(path)
	print("shot ", path, " ", img.get_width(), "x", img.get_height())


func _fairweather_frames() -> bool:
	var lib = LIB.new()
	lib.boot(self)
	await process_frame
	main = lib.main
	if main == null:
		print("FAIL no main")
		return true
	lib.stage(
		["fairweather", "golem", "wizard", "golem", "wizard", "golem"],
		"fairweather",
		["shield"]
	)
	await process_frame
	var seat := -1
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "fairweather":
			seat = i
			break
	if seat < 0:
		print("FAIL no fairweather seat")
		return true
	main.wheel[seat]["fairweather_bonus"] = 0
	main.wheel[seat]["fairweather_hp_bonus"] = 0
	main.wheel[seat]["hp"] = 2
	main.wheel[seat]["hp_max"] = 2
	main.wheel[seat]["atk"] = 1
	main.wheel[seat]["atk_innate"] = 1
	main.wheel[seat]["spin_locked"] = true
	main.hp = 4
	main._sync_wheel_stats()
	main._refresh()
	await _settle_ui()
	await _shot("01-fairweather-before-spin.png")
	await main._apply_fairweather_on_spin()
	main._refresh()
	await _settle_ui()
	var hp_spin: int = int(main.wheel[seat].get("hp", 0))
	var atk_spin: int = int(main.wheel[seat].get("atk", 0))
	if hp_spin != 4 or atk_spin != 3:
		print("FAIL after spin want 4/3 got %s/%s" % [hp_spin, atk_spin])
		return true
	await _shot("02-fairweather-after-spin.png")
	await main._fairweather_on_hp_lost()
	main._refresh()
	await _settle_ui()
	var hp_lose: int = int(main.wheel[seat].get("hp", 0))
	var atk_lose: int = int(main.wheel[seat].get("atk", 0))
	if hp_lose != 4 or atk_lose != 3:
		print("FAIL lose-HP must not shrink Fairweather, want 4/3 got %s/%s" % [hp_lose, atk_lose])
		return true
	await _shot("03-fairweather-after-lose-hp.png")
	print("ok fairweather frames hp/atk spin=%s/%s lose=%s/%s" % [hp_spin, atk_spin, hp_lose, atk_lose])
	return false


func _settle_ui() -> void:
	## Let slash / announce finish so face plates show the new numbers.
	if main != null and main.get("ability_slash") != null:
		var slash = main.ability_slash
		if slash != null and slash.has_method("hide"):
			slash.hide()
	for _i in 8:
		await process_frame
		await RenderingServer.frame_post_draw


func _sprout_run_frames() -> bool:
	## Contact strip of the side-run frames cabin arrive + rope exit use.
	var paths: Array[String] = [
		"res://assets/dungeon/anim/player/sprout_side_run_f0.png",
		"res://assets/dungeon/anim/player/sprout_side_run_f1.png",
		"res://assets/dungeon/anim/player/sprout_side_run_f2.png",
		"res://assets/dungeon/anim/player/sprout_side_run_f3.png",
	]
	var imgs: Array = []
	for p in paths:
		if not ResourceLoader.exists(p):
			print("FAIL missing ", p)
			return true
		var tex: Texture2D = load(p)
		if tex == null:
			print("FAIL load ", p)
			return true
		imgs.append(tex.get_image())
	var w: int = 0
	var h: int = 0
	for im in imgs:
		w += im.get_width() * 4 + 4
		h = maxi(h, im.get_height() * 4)
	w -= 4
	var sheet := Image.create(w, h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.06, 0.05, 0.05, 1))
	var x := 0
	for im in imgs:
		var big: Image = im.duplicate()
		big.resize(im.get_width() * 4, im.get_height() * 4, Image.INTERPOLATE_NEAREST)
		sheet.blit_rect(big, Rect2i(0, 0, big.get_width(), big.get_height()), Vector2i(x, 0))
		x += big.get_width() + 4
	var path := ProjectSettings.globalize_path(OUT + "04-sprout-side-run-contact.png")
	sheet.save_png(path)
	print("shot ", path, " ", sheet.get_width(), "x", sheet.get_height())
	## Also dump front run for comparison.
	var fronts: Array[String] = [
		"res://assets/dungeon/anim/player/sprout_run_f0.png",
		"res://assets/dungeon/anim/player/sprout_run_f1.png",
		"res://assets/dungeon/anim/player/sprout_run_f2.png",
		"res://assets/dungeon/anim/player/sprout_run_f3.png",
	]
	imgs.clear()
	for p in fronts:
		imgs.append((load(p) as Texture2D).get_image())
	w = 0
	h = 0
	for im in imgs:
		w += im.get_width() * 4 + 4
		h = maxi(h, im.get_height() * 4)
	w -= 4
	sheet = Image.create(w, h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.06, 0.05, 0.05, 1))
	x = 0
	for im in imgs:
		var big2: Image = im.duplicate()
		big2.resize(im.get_width() * 4, im.get_height() * 4, Image.INTERPOLATE_NEAREST)
		sheet.blit_rect(big2, Rect2i(0, 0, big2.get_width(), big2.get_height()), Vector2i(x, 0))
		x += big2.get_width() + 4
	path = ProjectSettings.globalize_path(OUT + "05-sprout-front-run-contact-for-compare.png")
	sheet.save_png(path)
	print("shot ", path)
	print("ok sprout frames")
	return false
