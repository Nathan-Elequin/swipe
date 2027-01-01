extends SceneTree
## Real-path Will + Pool 1 unlock shots for unlock-fixes QA.
## Builds Will state through main._will_plan / _will_progress_at / _will_show_notch —
## no hand-made progress dictionaries or empty timeline segments.
##
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     --resolution 1680x1040 --audio-driver Dummy -s res://scripts/dev/unlock_fix_shots.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const OUT_DIR := "user://unlock_fix_shots"
const VIEWPORT := Vector2i(1680, 1040)
const OUT_REPO := "playtest/repot/outbox/REQ-20260101-unlock-fixes/shots"
const ARTIFACTS := "/opt/cursor/artifacts/unlock-fixes"


var lib
var main


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT)
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	DirAccess.make_dir_recursive_absolute(OUT_REPO)
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)

	lib = LIB.new()
	if not await lib.boot(self):
		print("UNLOCK_FIX_SHOTS_FAIL main boot")
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
	for key in ["playtest_hub", "playtest_intro", "home_cabin", "campaign_map", "playtest_feedback", "playtest_tier"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false

	## --- Pool 1 settled (real bucket entries + reveal fill) ---
	var entries: Array = main._bucket_entries(1)
	var loot: Array = []
	var foes: Array = []
	for e in entries:
		if str(e.get("kind", "")) == "Foe":
			foes.append(e)
		else:
			loot.append(e)
	print("POOL1 loot=%d foes=%d" % [loot.size(), foes.size()])
	if loot.is_empty() or foes.is_empty() or main._bucket_reveal == null:
		print("UNLOCK_FIX_SHOTS_FAIL pool1")
		quit(1)
		return

	var br = main._bucket_reveal
	br.visible = true
	br.set_process(true)
	br.process_mode = Node.PROCESS_MODE_ALWAYS
	br._playing = true
	br._go = false
	br.call("_fit")
	br.call("_apply_portal_ctx", {})
	br._title.modulate.a = 1.0
	br._next.modulate.a = 1.0
	br._next.disabled = false
	br._anim_slots.clear()
	var cards: Array = []
	cards.append_array(br.call("_fill_tiers", br._loot_grids, loot, 1))
	cards.append_array(br.call("_fill_tiers", br._foe_grids, foes, 1))
	br._fitted = Vector2(-1, -1)
	br.call("_fit_cards")
	await _frames(12)
	for c in cards:
		var slot: Control = c.get("slot")
		if slot == null:
			continue
		slot.modulate.a = 1.0
		slot.scale = Vector2.ONE
		slot.rotation = 0.0
		br.call("_mark_revealed", slot.get_meta("panel") if slot.has_meta("panel") else null)
		var tex: TextureRect = c.get("tex")
		if tex != null:
			tex.modulate = Color.WHITE
		if c.has("name") and c["name"] is CanvasItem:
			(c["name"] as CanvasItem).modulate.a = 1.0
		if slot.has_meta("stats"):
			(slot.get_meta("stats") as CanvasItem).modulate.a = 1.0
		if slot.has_meta("chips"):
			(slot.get_meta("chips") as CanvasItem).modulate.a = 1.0
	await _frames(14)
	await _shot("after_pool1_settled.png")
	br.visible = false
	br._playing = false

	## --- Will via the same functions the game uses ---
	## Fresh Will (shown=0) so Unlock 1 progress matches notch 0 — never hand-feed Verdant.
	const WILL_RULES := preload("res://scripts/will_rules.gd")
	main._campaign.rules["will"]["on"] = true
	main._campaign_on = true
	main._campaign.state["will"] = WILL_RULES.blank()
	SHELL.begin_run(main._campaign.state, 0, false, false)
	main._outing_begin()
	var plan: Array = main._will_plan()
	if plan.is_empty():
		print("UNLOCK_FIX_SHOTS_FAIL empty will plan")
		quit(1)
		return
	## Earn notch 0 without watching it yet (points cover first notch; shown stays 0).
	if not plan.is_empty():
		var need_at: int = int(plan[0].get("at", 1))
		main._outing["will"]["points"] = need_at
		main._outing["will"]["notches"] = 1
		main._outing["will"]["shown"] = 0
		main._will_save()
	var progress: Dictionary = main._will_progress_at(0)
	var tl: Dictionary = main._will_timeline(0)
	print("WILL progress n=%s total=%s left=%s area=%s segs=%d" % [
		str(progress.get("n")), str(progress.get("total")), str(progress.get("left")),
		str(progress.get("area")), (tl.get("segments", []) as Array).size(),
	])
	for seg in tl.get("segments", []):
		print("  seg pool=%s name=%s from=%s to=%s" % [
			str(seg.get("pool")), str(seg.get("name")), str(seg.get("from")), str(seg.get("to")),
		])

	## Fire the real notch path (builds item nodes + timeline through main).
	main._will_show_notch(plan[0])
	for _i in 240:
		await process_frame
		if main.will_card != null and main.will_card.is_open():
			break
	if main.will_card == null or not main.will_card.is_open():
		print("UNLOCK_FIX_SHOTS_FAIL will card never opened")
		quit(1)
		return

	## Mid-flip while the first pair is still settling, then skip to settled.
	await _frames(18)
	await _shot("after_will_mid_flip.png")
	Engine.time_scale = 8.0
	await _frames(100)
	Engine.time_scale = 1.0
	if main.will_card.has_method("skip_to"):
		main.will_card.skip_to(main.will_card._slots.size())
	await _frames(20)
	await _shot("after_will_settled.png")

	## Dump callout + timeline truth for the report.
	var bar_tl: Dictionary = main.will_card._timeline()
	print("WILL settled callout area=%s left=%s segs=%d" % [
		str(bar_tl.get("area")), str(bar_tl.get("left")),
		(bar_tl.get("segments", []) as Array).size(),
	])

	if main.will_card.has_method("close_card"):
		main.will_card.close_card()
	await _frames(10)

	_copy_out()
	print("UNLOCK_FIX_SHOTS_OK")
	OS.kill(OS.get_process_id())


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw()
	await process_frame
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		print("SHOT_FAIL ", name)
		return
	var path := "%s/%s" % [OUT_DIR, name]
	img.save_png(path)
	DirAccess.copy_absolute(ProjectSettings.globalize_path(path), "%s/%s" % [OUT_REPO, name])
	DirAccess.copy_absolute(ProjectSettings.globalize_path(path), "%s/%s" % [ARTIFACTS, name])
	print("SHOT ", name, " ", img.get_width(), "x", img.get_height())


func _copy_out() -> void:
	var src := ProjectSettings.globalize_path(OUT_DIR)
	for dest in [OUT_REPO, ARTIFACTS]:
		DirAccess.make_dir_recursive_absolute(dest)
		var d := DirAccess.open(src)
		if d == null:
			continue
		d.list_dir_begin()
		var f := d.get_next()
		while f != "":
			if f.ends_with(".png"):
				DirAccess.copy_absolute("%s/%s" % [src, f], "%s/%s" % [dest, f])
			f = d.get_next()
