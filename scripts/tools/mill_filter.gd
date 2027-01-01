extends RefCounted
## F5-only mill blacklist. Session memory (a new Play wipes it). Default: every live card ON.
## Off cards stay out of draws until a take would fail, then they refill that hole.

const RANK_COLORS := preload("res://scripts/ui/rank_colors.gd")
const REVIEW_STAGE := preload("res://scripts/review_stage.gd")
const RECENT_EDITS := preload("res://scripts/recent_edits.gd")
const BUCKET := preload("res://scripts/bucket_rules.gd")

const MIX := ["attack", "defense", "cheese", "utility"]
const MIX_INK := {
	"attack": Color("E06C75"),
	"defense": Color("6BB3D9"),
	"cheese": Color("D19A66"),
	"utility": Color("A3BE8C"),
}


## "item:id" / "monster:id" → true when turned off.
var off: Dictionary = {}


func key(kind: String, id: String) -> String:
	return "%s:%s" % [kind, id]


func is_off(kind: String, id: String) -> bool:
	return bool(off.get(key(kind, id), false))


func set_off(kind: String, id: String, turned_off: bool) -> void:
	var k: String = key(kind, id)
	if turned_off:
		off[k] = true
	else:
		off.erase(k)


func toggle(kind: String, id: String) -> bool:
	var next: bool = not is_off(kind, id)
	set_off(kind, id, next)
	return next


func clear() -> void:
	off.clear()


func allows(kind: String, id: String, tutorial: bool) -> bool:
	if tutorial:
		return true
	return not is_off(kind, id)


func empty() -> bool:
	return off.is_empty()


func mix_type(card: Dictionary) -> String:
	var cc: String = str(card.get("card_color", "")).strip_edges().to_lower()
	if cc == "atk":
		return "attack"
	if cc == "blk" or cc == "heal":
		return "defense"
	if cc == "defeat":
		return "cheese"
	var ops: Variant = card.get("ops", {})
	if typeof(ops) == TYPE_DICTIONARY:
		var kind: String = str((ops as Dictionary).get("kind", "")).to_lower()
		if kind.begins_with("atk"):
			return "attack"
		if kind.begins_with("blk") or kind.begins_with("heal"):
			return "defense"
		if kind.begins_with("defeat") or kind == "fangs":
			return "cheese"
	return "utility"


func mix_ink(card: Dictionary) -> Color:
	return MIX_INK.get(mix_type(card), Color("8a8178"))


func rank_ink(card: Dictionary) -> Color:
	return RANK_COLORS.metal(int(card.get("tier", 1)))


func live_ids(kind: String, monsters_by_id: Dictionary, items_by_id: Dictionary) -> PackedStringArray:
	var by: Dictionary = monsters_by_id if kind == "monster" else items_by_id
	var out := PackedStringArray()
	var seen := {}
	for row in RECENT_EDITS.ranked(monsters_by_id, items_by_id):
		if str(row.get("kind", "")) != kind:
			continue
		var cid: String = str(row.get("id", ""))
		if cid == "" or seen.has(cid) or not by.has(cid):
			continue
		if _hidden(by[cid]):
			continue
		seen[cid] = true
		out.append(cid)
	var leftovers: Array = by.keys()
	leftovers.sort()
	for raw in leftovers:
		var cid2: String = str(raw)
		if seen.has(cid2):
			continue
		if _hidden(by[cid2]):
			continue
		out.append(cid2)
	return out


func _hidden(card: Dictionary) -> bool:
	var st: String = str(card.get("status", "live"))
	if st == "retired" or st == "hold":
		return true
	var flags: Variant = card.get("flags", {})
	if typeof(flags) == TYPE_DICTIONARY and bool((flags as Dictionary).get("hide", false)):
		return true
	return false


func stamp_review(
	kind: String,
	stage: String,
	turned_off: bool,
	monsters_by_id: Dictionary,
	items_by_id: Dictionary
) -> void:
	var by: Dictionary = monsters_by_id if kind == "monster" else items_by_id
	for id in live_ids(kind, monsters_by_id, items_by_id):
		if REVIEW_STAGE.of_card(by[id]) == stage:
			set_off(kind, id, turned_off)


func stamp_pool(
	kind: String,
	pool: int,
	turned_off: bool,
	monsters_by_id: Dictionary,
	items_by_id: Dictionary
) -> void:
	var by: Dictionary = monsters_by_id if kind == "monster" else items_by_id
	for id in live_ids(kind, monsters_by_id, items_by_id):
		if BUCKET.of_card(by[id]) == pool:
			set_off(kind, id, turned_off)


func stamp_rank(
	kind: String,
	tier: int,
	turned_off: bool,
	monsters_by_id: Dictionary,
	items_by_id: Dictionary
) -> void:
	var by: Dictionary = monsters_by_id if kind == "monster" else items_by_id
	for id in live_ids(kind, monsters_by_id, items_by_id):
		if int(by[id].get("tier", 1)) == tier:
			set_off(kind, id, turned_off)


func stamp_mix(
	kind: String,
	mix: String,
	turned_off: bool,
	monsters_by_id: Dictionary,
	items_by_id: Dictionary
) -> void:
	if kind != "item":
		return
	var by: Dictionary = items_by_id
	for id in live_ids(kind, monsters_by_id, items_by_id):
		if mix_type(by[id]) == mix:
			set_off(kind, id, turned_off)


func cutoff(
	kind: String,
	from_index: int,
	turned_off: bool,
	monsters_by_id: Dictionary,
	items_by_id: Dictionary
) -> void:
	var ids: PackedStringArray = live_ids(kind, monsters_by_id, items_by_id)
	for i in range(maxi(0, from_index), ids.size()):
		set_off(kind, str(ids[i]), turned_off)


func count_on(kind: String, monsters_by_id: Dictionary, items_by_id: Dictionary) -> int:
	var n: int = 0
	for id in live_ids(kind, monsters_by_id, items_by_id):
		if not is_off(kind, id):
			n += 1
	return n


## If the on-pile has no card of a rank, put the off cards of that rank back so a deal can fill.
func refill_missing_ranks(pool: Array, skipped: Array, by_id: Dictionary) -> void:
	if skipped.is_empty():
		return
	var have := {1: false, 2: false, 3: false}
	for raw in pool:
		var t: int = clampi(int(by_id.get(str(raw), {}).get("tier", 1)), 1, 3)
		have[t] = true
	for raw2 in skipped:
		var id: String = str(raw2)
		var t2: int = clampi(int(by_id.get(id, {}).get("tier", 1)), 1, 3)
		if not bool(have.get(t2, false)):
			pool.append(id)
