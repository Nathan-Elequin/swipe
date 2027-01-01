extends SceneTree
## Postcard / combat-log monster+item faces must use DungeonArt.monster_face / item_face
## (wheel portrait / hand art), not raw MONSTER_PNG / ITEM_PNG extras.
## Run: godot --headless --path . --script res://scripts/dev/postcard_portrait_match_selftest.gd

const ART := preload("res://scripts/dungeon_art.gd")
const CARD := preload("res://scripts/ui/postcard_card.gd")
const LOG := preload("res://scripts/combat_log.gd")

const BOSSES := [
	{"id": "phoenix_egg", "name": "Phoenix Egg"},
	{"id": "slime_boss", "name": "Slime Boss"},
	{"id": "vampire", "name": "Vampire"},
	{"id": "spider_queen", "name": "Spider Queen"},
	{"id": "dragon", "name": "Dragon"},
]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var art = ART.new()
	art.setup()

	failed = _check("instance portrait helper", art.has_method("monster_portrait_tex")) or failed
	var face_probe: Texture2D = ART.monster_face("dragon")
	failed = _check("static monster_face works", face_probe != null) or failed
	var item_probe: Texture2D = ART.item_face("shield")
	failed = _check("static item_face works", item_probe != null) or failed

	## Postcard must not load MONSTER_PNG / ITEM_PNG paths directly anymore.
	var src: String = FileAccess.get_file_as_string("res://scripts/ui/postcard_card.gd")
	failed = _check("postcard uses monster_face", src.find("monster_face") >= 0) or failed
	failed = _check("postcard uses item_face", src.find("item_face") >= 0) or failed
	failed = _check("postcard drops MONSTER_PNG load", src.find("MONSTER_PNG.has") < 0) or failed
	failed = _check("postcard drops ITEM_PNG load", src.find("ITEM_PNG.has") < 0) or failed

	var log_src: String = FileAccess.get_file_as_string("res://scripts/combat_log.gd")
	failed = _check("combat_log uses monster_face", log_src.find("monster_face") >= 0) or failed
	failed = _check("combat_log drops MONSTER_PNG load", log_src.find("MONSTER_PNG.has") < 0) or failed

	var card: Control = CARD.new()
	root.add_child(card)
	card.setup()
	for row in BOSSES:
		var id: String = str(row["id"])
		var nm: String = str(row["name"])
		var want: Texture2D = art.monster_portrait_tex(id)
		var got: Texture2D = card.call("_monster_tex", id, nm)
		failed = _check("%s postcard tex present" % id, got != null) or failed
		failed = _check("%s wheel portrait present" % id, want != null) or failed
		if got != null and want != null:
			failed = _check("%s postcard matches wheel portrait" % id, _same_pixels(got, want)) or failed
			## Old MONSTER_PNG extra must NOT be what the postcard shows when a
			## portrait pack exists (the bug Nathan saw).
			var old_path: String = str(ART.MONSTER_PNG.get(id, ""))
			if old_path != "" and ResourceLoader.exists(old_path):
				var old_tex: Texture2D = load(old_path) as Texture2D
				if old_tex != null and not _same_pixels(want, old_tex):
					failed = _check("%s not the old MONSTER_PNG still" % id, not _same_pixels(got, old_tex)) or failed

	## Items home uses the same item_tex path as the hand.
	var item_id := "shield"
	var item_want: Texture2D = art.item_tex(item_id)
	var item_got: Texture2D = card.call("_item_tex", item_id, "Shield")
	failed = _check("item postcard tex present", item_got != null) or failed
	failed = _check("item hand tex present", item_want != null) or failed
	if item_got != null and item_want != null:
		failed = _check("item postcard matches hand", _same_pixels(item_got, item_want)) or failed

	## Combat log fallback (no icon passed) uses the shared face helpers.
	var lg: ScrollContainer = LOG.new()
	root.add_child(lg)
	lg.setup()
	var via_log: Texture2D = lg.call("_entity_tex_for", "monster", null, "dragon")
	var via_art: Texture2D = art.monster_portrait_tex("dragon")
	failed = _check("combat_log dragon present", via_log != null) or failed
	if via_log != null and via_art != null:
		failed = _check("combat_log dragon matches portrait", _same_pixels(via_log, via_art)) or failed

	card.queue_free()
	lg.queue_free()
	if failed:
		print("POSTCARD_PORTRAIT_MATCH_FAIL")
		quit(1)
	else:
		print("POSTCARD_PORTRAIT_MATCH_OK")
		quit(0)


func _same_pixels(a: Texture2D, b: Texture2D) -> bool:
	if a == b:
		return true
	var ia: Image = a.get_image()
	var ib: Image = b.get_image()
	if ia == null or ib == null:
		return false
	if ia.is_compressed():
		ia.decompress()
	if ib.is_compressed():
		ib.decompress()
	if ia.get_width() != ib.get_width() or ia.get_height() != ib.get_height():
		return false
	return ia.get_data() == ib.get_data()


func _check(label: String, ok: bool, detail: String = "") -> bool:
	if ok:
		print("PASS ", label)
		return false
	print("FAIL ", label, (" — " + detail) if detail != "" else "")
	return true
