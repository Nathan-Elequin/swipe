extends RefCounted
## Matchup card pool — same live mill cards as the tier-list picker (all buckets).
## Filter: skip todo/hold/retired and non-collectible (tokens, grant-only, pair extras,
## mode-only). No class_name; shell loads this with ResourceLoader / load().

const COPY := preload("res://scripts/player_copy.gd")
## Prefer class_name statics — Godot 4.8 does not expose them on a bare Script preload.

var _items: Dictionary = {}
var _monsters: Dictionary = {}
var _art = null


func setup(items_by_id: Dictionary, monsters_by_id: Dictionary, art = null) -> void:
	_items = items_by_id
	_monsters = monsters_by_id
	_art = art


func cards(kind: String, group: int) -> Array:
	var out: Array = []
	var src: Dictionary = _src(kind)
	var ids: Array = src.keys()
	ids.sort()
	var g: int = clampi(group, 1, 3)
	for raw_id in ids:
		var id: String = str(raw_id)
		if not _include(src[id], g):
			continue
		out.append(card(kind, id))
	return out


func card(kind: String, id: String) -> Dictionary:
	var k: String = _norm_kind(kind)
	var src: Dictionary = _src(k)
	var raw: Dictionary = src.get(id, {})
	if raw.is_empty():
		return {}
	var group: int = _tier_of(raw)
	return {
		"id": id,
		"kind": k,
		"group": group,
		"name": str(raw.get("name", id)),
		"text": str(raw.get("ability", "")).strip_edges(),
		"stats": _stats_line(k, raw),
		"rarity": group_name(k, group),
		"tex": _tex(k, id),
	}


func group_name(kind: String, group: int) -> String:
	return COPY.rank_name(clampi(group, 1, 3), _norm_kind(kind))


func _src(kind: String) -> Dictionary:
	if _norm_kind(kind) == "item":
		return _items
	return _monsters


func _norm_kind(kind: String) -> String:
	var k: String = kind.strip_edges().to_lower()
	if k == "items" or k == "item":
		return "item"
	return "monster"


func _include(raw: Variant, group: int) -> bool:
	if typeof(raw) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = raw
	var st: String = str(d.get("status", "live")).strip_edges().to_lower()
	## Contract: exclude todo (picker already drops hold/retired via counts_for_mill).
	if st == "todo" or st == "hold" or st == "retired":
		return false
	if not BucketRules.counts_for_mill(d):
		return false
	var b: int = BucketRules.of_card(d)
	## Picker: tokens (b < 0) hidden. All buckets 1..MAX for matchup.
	if b < 1 or b > int(BucketRules.MAX_BUCKET):
		return false
	return _tier_of(d) == group


func _tier_of(d: Dictionary) -> int:
	return clampi(int(d.get("tier", 1)), 1, 3)


func _stats_line(kind: String, d: Dictionary) -> String:
	if kind != "monster":
		return ""
	var hp: int = _stat_base(d, "hp")
	var atk: int = _stat_base(d, "atk")
	## Avoid banned player-facing "ATK"; Attack matches card text style.
	return "HP %d · Attack %d" % [hp, atk]


func _stat_base(d: Dictionary, which: String) -> int:
	var base_key: String = "%s_base" % which
	if d.get(base_key) != null and str(d.get(base_key, "")).strip_edges() != "":
		return int(d.get(base_key, 0))
	var blob: Variant = d.get(which, {})
	if typeof(blob) == TYPE_DICTIONARY and (blob as Dictionary).has("base"):
		return int((blob as Dictionary)["base"])
	if typeof(blob) == TYPE_INT or typeof(blob) == TYPE_FLOAT:
		return int(blob)
	return 0


func _tex(kind: String, id: String) -> Texture2D:
	## Same lookup as the live game (DungeonArt.item_tex / monster_still + main maps).
	## Returns null when art is missing — FX draws a neutral wood tile (not blue/?).
	if _art == null:
		return null
	if kind == "item":
		if _art.has_method("item_tex"):
			var t: Variant = _art.item_tex(id)
			if t is Texture2D and not _is_game_placeholder(t):
				return t as Texture2D
		## Main also keeps tex_by_item for live faces.
		if "tex_by_item" in _art:
			var m: Variant = _art.get("tex_by_item")
			if typeof(m) == TYPE_DICTIONARY and (m as Dictionary).has(id):
				var t2: Variant = (m as Dictionary)[id]
				if t2 is Texture2D and not _is_game_placeholder(t2):
					return t2 as Texture2D
	if kind == "monster":
		if _art.has_method("monster_still"):
			var mt: Variant = _art.monster_still(id)
			if mt is Texture2D and not _is_game_placeholder(mt):
				return mt as Texture2D
		if _art.has_method("monster_tex"):
			var mt2: Variant = _art.monster_tex(id)
			if mt2 is Texture2D and not _is_game_placeholder(mt2):
				return mt2 as Texture2D
		if "tex_by_monster" in _art:
			var mm: Variant = _art.get("tex_by_monster")
			if typeof(mm) == TYPE_DICTIONARY and (mm as Dictionary).has(id):
				var mt3: Variant = (mm as Dictionary)[id]
				if mt3 is Texture2D and not _is_game_placeholder(mt3):
					return mt3 as Texture2D
	## null → FX neutral wood tile (not blue, not the loud "?" hatch).
	return null


func _is_game_placeholder(tex: Texture2D) -> bool:
	if tex == null:
		return true
	if _art != null and _art.has_method("is_placeholder"):
		return bool(_art.is_placeholder(tex))
	return false
