extends SceneTree
## Audit-only: capture every catalog item's real hotbar slot plate (glyph picture row)
## as drawn in a fight — DEFAULT state only (not hovered, E not held).
## Never preload from runtime (scripts/dev is web-export excluded).
##
## Run:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1680x1040 \
##     --script res://scripts/dev/hotbar_plate_gallery_shots.gd \
##     -- design/visual/hotbar-plates-2027-01-02
##
## Optional: HOTBAR_PLATE_ONLY=shield,net,longbow to capture a subset.

const LIB := preload("res://scripts/dev/every_card_lib.gd")

const VIEW := Vector2i(1680, 1040)
const DEFAULT_DIR := "design/visual/hotbar-plates-2027-01-02"
const MONSTERS := ["ogre", "goblin", "wizard", "bandit", "hollow"]
const FACE := "ogre"
const BATCH := 5
const PAD := 6
## Scale crops 2× nearest so glyph chips stay crisp for review.
const SCALE := 2

var lib
var main
var dir: String = DEFAULT_DIR
var index: Array = []
var counts := {"default": 0, "fail": 0}


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0 and str(args[0]).strip_edges() != "":
		dir = str(args[0]).strip_edges()
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	var abs_dir: String = ProjectSettings.globalize_path(dir) if dir.begins_with("res://") else dir
	DirAccess.make_dir_recursive_absolute(abs_dir)
	dir = abs_dir

	lib = LIB.new()
	if not await lib.boot(self):
		push_error("HOTBAR_PLATE_GALLERY_FAIL boot")
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	paused = false
	_quiet_chrome()
	for _i in 20:
		await process_frame

	var ids: Array = _item_ids()
	print("HOTBAR_PLATE_GALLERY items=", ids.size(), " out=", dir)

	var i := 0
	while i < ids.size():
		var batch: Array = ids.slice(i, mini(i + BATCH, ids.size()))
		await _capture_batch(batch)
		i += BATCH
		print("progress ", mini(i, ids.size()), "/", ids.size())

	_write_index()
	print("HOTBAR_PLATE_GALLERY_OK default=%d fail=%d" % [counts["default"], counts["fail"]])
	OS.kill(OS.get_process_id())
	quit(0)


func _item_ids() -> Array:
	var only: PackedStringArray = OS.get_environment("HOTBAR_PLATE_ONLY").split(",", false)
	var out: Array = []
	## Prefer catalog order so retired / hold / todo still appear (Nathan asked for all 118).
	var rows: Array = []
	if typeof(main.catalog) == TYPE_DICTIONARY:
		rows = main.catalog.get("items", [])
	if rows.is_empty():
		for id in main.items_by_id.keys():
			rows.append(main.items_by_id[id])
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var id: String = str(row.get("id", "")).strip_edges()
		if id == "":
			continue
		if not only.is_empty() and not only.has(id):
			continue
		if not main.items_by_id.has(id):
			continue
		out.append(id)
	return out


func _quiet_chrome() -> void:
	main.in_tutorial = false
	if main.key_play != null and main.key_play.has_method("put_away"):
		main.key_play.put_away()
	if main.has_method("stuck_helper_review_clear"):
		main.stuck_helper_review_clear()
	if main._copy_stamp != null:
		main._copy_stamp.visible = false
	if main.fly_tip != null and main.fly_tip.has_method("hide_plate"):
		main.fly_tip.hide_plate()
	## Experienced-player plate: no under-picture words.
	if main.sfx != null and main.sfx.has_method("set_item_words"):
		main.sfx.set_item_words("off")
	elif main.sfx != null and "item_words" in main.sfx:
		main.sfx.item_words = "off"


func _prep_fight() -> void:
	_quiet_chrome()
	main.in_delve = false
	main.phase = "fighting"
	main.hp = 6
	main.blk = 2
	main.player_poison = 0
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
		main.wheel_view.busy = false
	var f: int = main.facing_index
	if f >= 0 and f < main.wheel.size():
		main._sync_wheel_stats()
		main.wheel[f]["spin_locked"] = true
		main.last_mob_hp = int(main.wheel[f].get("hp", 0))
		main.last_mob_atk = maxi(0, int(main.wheel[f].get("atk", 0)))
	main._refresh()
	main._layout_play_field()


func _capture_batch(ids: Array) -> void:
	if not lib.stage(MONSTERS, FACE, ids):
		for id in ids:
			_fail_row(str(id), "stage failed")
		return
	_prep_fight()
	await _wait(16)

	## DEFAULT — mouse away, no tip, no E.
	main._on_item_unhovered()
	Input.warp_mouse(Vector2(8, 8))
	await _wait(6)
	for id in ids:
		await _shot_default(str(id))


func _shot_default(id: String) -> void:
	var card: Control = _card_for(id)
	var row: Dictionary = _row_for(id)
	var files: Dictionary = row.get("files", {})
	var notes: PackedStringArray = PackedStringArray(row.get("notes", []))

	if card == null or not is_instance_valid(card):
		notes.append("no hotbar card node")
		_fail_row(id, "missing card", files, notes)
		return

	main._on_item_unhovered()
	Input.warp_mouse(Vector2(8, 8))
	await _wait(4)

	var path: String = "%s/%s.png" % [dir, id]
	var ok: bool = await _capture_node(card, path)
	if ok:
		files["default"] = path.get_file()
		counts["default"] = int(counts["default"]) + 1
		if _looks_blank(path):
			notes.append("default crop looks blank/near-empty")
	else:
		notes.append("default capture failed")
		counts["fail"] = int(counts["fail"]) + 1

	var face: Node = card.find_child("Face", true, false)
	if face != null and not face.visible:
		notes.append("Face/glyph row not visible")

	row["files"] = files
	row["notes"] = notes
	_upsert_row(row)


func _capture_node(card: Control, path: String) -> bool:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var vp := get_root().get_viewport()
	if vp == null or vp.get_texture() == null:
		return false
	var img: Image = vp.get_texture().get_image()
	if img == null:
		return false
	var r: Rect2 = card.get_global_rect()
	var ri := Rect2i(
		maxi(0, int(floor(r.position.x)) - PAD),
		maxi(0, int(floor(r.position.y)) - PAD),
		maxi(8, int(ceil(r.size.x)) + PAD * 2),
		maxi(8, int(ceil(r.size.y)) + PAD * 2)
	)
	ri = ri.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if ri.size.x < 8 or ri.size.y < 8:
		return false
	var crop: Image = img.get_region(ri)
	if SCALE != 1:
		crop.resize(crop.get_width() * SCALE, crop.get_height() * SCALE, Image.INTERPOLATE_NEAREST)
	var err: int = crop.save_png(path)
	if err != OK:
		push_error("save failed %s err=%s" % [path, err])
		return false
	print("saved ", path, " ", crop.get_width(), "x", crop.get_height(), " region=", ri)
	return true


func _looks_blank(path: String) -> bool:
	var img := Image.new()
	if img.load(path) != OK:
		return true
	var opaque := 0
	var step: int = maxi(1, int(img.get_width() / 32))
	for y in range(0, img.get_height(), step):
		for x in range(0, img.get_width(), step):
			if img.get_pixel(x, y).a > 0.15:
				opaque += 1
				if opaque > 12:
					return false
	return opaque <= 12


func _card_for(id: String) -> Control:
	for c in main._hotbar_all_cards():
		if c == null or not is_instance_valid(c):
			continue
		if "uid" in c:
			var live: Dictionary = {}
			if main.has_method("_find_item"):
				live = main._find_item(int(c.uid))
			if str(live.get("card_id", "")) == id:
				return c as Control
		if c.has_meta("card_id") and str(c.get_meta("card_id")) == id:
			return c as Control
	for i in main.hotbar.size():
		if str(main.hotbar[i].get("card_id", "")) != id:
			continue
		var cards: Array = main._hotbar_all_cards()
		if i < cards.size():
			return cards[i] as Control
	return null


func _effect_of(id: String) -> String:
	var card: Dictionary = main.items_by_id.get(id, {})
	var ops: Dictionary = {}
	if typeof(card.get("ops", null)) == TYPE_DICTIONARY:
		ops = card["ops"]
	var kind: String = str(ops.get("kind", "")).strip_edges()
	if kind == "":
		return "other"
	if kind.begins_with("atk") or kind in ["chakram", "sling", "shrapnel_gun", "napalm", "tesla_coil", "ofuda"]:
		return "attack"
	if kind.begins_with("blk") or kind in ["shield_alt", "stone_wall", "medallion", "grief_jar", "anchor", "shardplate", "pain_mail", "flying_saucer", "rubber_vest"]:
		return "block"
	if kind.begins_with("heal") or kind in ["love_potion", "hammock", "ale_flagon", "fairy_in_a_bottle", "blood_chalice", "cursed_scroll"]:
		return "heal"
	if kind.begins_with("defeat") or kind in ["polymorph", "eject_draw", "kiss_of_death", "catapult", "spinning_top"]:
		return "defeat"
	if kind.find("poison") >= 0 or kind in ["miasma", "venom_veins", "blightblade", "blight_flight", "mark_poison"]:
		return "poison"
	if kind in ["echo", "quiet", "bola", "nope_silence", "hex", "freeze_ray", "mute_stone", "orb"]:
		return "control"
	if kind in ["bag_hold", "bag_marbles", "marble", "padlock_deck", "recycle_watch", "signpost", "magnet", "homunculus", "nebula", "exhaustion", "cube_devour"]:
		return "utility"
	return kind


func _row_for(id: String) -> Dictionary:
	for r in index:
		if str(r.get("id", "")) == id:
			return r
	var card: Dictionary = main.items_by_id.get(id, {})
	var row := {
		"id": id,
		"name": str(card.get("name", id)),
		"rarity": str(card.get("rarity", "")),
		"tier": int(card.get("tier", 0)),
		"status": str(card.get("status", "")),
		"effect": _effect_of(id),
		"ops_kind": str((card.get("ops", {}) if typeof(card.get("ops", null)) == TYPE_DICTIONARY else {}).get("kind", "")),
		"files": {},
		"notes": [],
	}
	index.append(row)
	return row


func _upsert_row(row: Dictionary) -> void:
	for i in index.size():
		if str(index[i].get("id", "")) == str(row.get("id", "")):
			index[i] = row
			return
	index.append(row)


func _fail_row(id: String, why: String, files: Dictionary = {}, notes: PackedStringArray = PackedStringArray()) -> void:
	var row: Dictionary = _row_for(id)
	var n: PackedStringArray = PackedStringArray(row.get("notes", []))
	for x in notes:
		n.append(str(x))
	n.append(why)
	row["notes"] = n
	if not files.is_empty():
		row["files"] = files
	counts["fail"] = int(counts["fail"]) + 1
	_upsert_row(row)


func _write_index() -> void:
	index.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ae: String = str(a.get("effect", ""))
		var be: String = str(b.get("effect", ""))
		if ae != be:
			return ae < be
		var at: int = int(a.get("tier", 0))
		var bt: int = int(b.get("tier", 0))
		if at != bt:
			return at < bt
		return str(a.get("name", "")) < str(b.get("name", ""))
	)
	var payload := {
		"generated": "2027-01-02",
		"purpose": "audit-only hotbar plate gallery (glyph picture row as drawn in a fight)",
		"states": {
			"default": "tight crop of hotbar slot, not hovered, E not held",
		},
		"counts": counts,
		"items": index,
	}
	var f := FileAccess.open("%s/index.json" % dir, FileAccess.WRITE)
	if f == null:
		push_error("could not write index.json")
		return
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	_write_html(payload)


func _write_html(payload: Dictionary) -> void:
	var parts: PackedStringArray = PackedStringArray()
	parts.append("<!DOCTYPE html><html><head><meta charset='utf-8'><title>Hotbar plate gallery 2027-01-02</title>")
	parts.append("<style>")
	parts.append("body{font:14px/1.4 system-ui,sans-serif;background:#1a1612;color:#f2e6d0;margin:24px}")
	parts.append("h1{font-size:22px} h2{margin-top:28px;border-bottom:1px solid #5a4a34;padding-bottom:6px}")
	parts.append(".row{display:flex;flex-wrap:wrap;gap:14px}")
	parts.append(".card{width:220px;background:#2a2218;border:1px solid #5a4a34;padding:8px;border-radius:6px}")
	parts.append(".card img{width:100%;image-rendering:pixelated;background:#0e0c0a}")
	parts.append(".meta{font-size:12px;opacity:.85;margin:4px 0 8px}")
	parts.append(".notes{color:#e0a060;font-size:11px}")
	parts.append("</style></head><body>")
	parts.append("<h1>Hotbar plate gallery — audit only</h1>")
	parts.append("<p>Real fight hotbar slots (default only). Grouped by effect, then tier.</p>")
	var by: Dictionary = {}
	for it in payload.get("items", []):
		var ef: String = str(it.get("effect", "other"))
		if not by.has(ef):
			by[ef] = []
		by[ef].append(it)
	var keys: Array = by.keys()
	keys.sort()
	for ef in keys:
		parts.append("<h2>%s</h2><div class='row'>" % str(ef).xml_escape())
		for it in by[ef]:
			var files: Dictionary = it.get("files", {})
			var def_f: String = str(files.get("default", ""))
			parts.append("<div class='card'>")
			parts.append("<div><strong>%s</strong></div>" % str(it.get("name", "")).xml_escape())
			parts.append("<div class='meta'>%s · T%s · %s · <code>%s</code></div>" % [
				str(it.get("rarity", "")).xml_escape(),
				str(it.get("tier", "")),
				str(it.get("ops_kind", "")).xml_escape(),
				str(it.get("id", "")).xml_escape(),
			])
			if def_f != "":
				parts.append("<img src='%s' alt='%s'>" % [def_f.xml_escape(), str(it.get("id", "")).xml_escape()])
			var notes: Array = it.get("notes", [])
			if notes.size() > 0:
				var note_bits: PackedStringArray = PackedStringArray()
				for n in notes:
					note_bits.append(str(n))
				parts.append("<div class='notes'>%s</div>" % (", ".join(note_bits)).xml_escape())
			parts.append("</div>")
		parts.append("</div>")
	parts.append("</body></html>")
	var f := FileAccess.open("%s/index.html" % dir, FileAccess.WRITE)
	if f == null:
		return
	f.store_string("".join(parts))
	f.close()


func _wait(frames: int) -> void:
	for _i in frames:
		await process_frame
