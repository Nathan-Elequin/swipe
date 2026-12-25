class_name TrophyBoardModel
extends RefCounted
## Pure trophy-board membership, layout, lights and slot state.
## No nodes. Package B shared contract — A/C/D/E code against this.


const CAMPAIGN_SHELL := preload("res://scripts/campaign_shell.gd")
const WILL := preload("res://scripts/will_rules.gd")
const COPY := preload("res://scripts/player_copy.gd")
const RANKS := preload("res://scripts/ui/rank_colors.gd")

const STATUS_UNKNOWN := "unknown"
const STATUS_SEEN := "seen"
const STATUS_CARRIED := "carried"
const STATUS_BANKED := "banked"
const STATUS_BANKED_CARRIED := "banked_carried"

const SLUGS := {
	"b1": "verdant",
	"b2": "crystal",
	"b3": "ashen",
	"b4": "cinder",
	"b5": "shadow",
}

## Screen absolute board geometry (px @ 1680×1040).
## Board sits ABOVE the hall floor/dais line so Nib's feet read on the floor, not on the frame.
## Raised 80px from the old (176,40) origin so bottom clears HALL_FLOOR_Y.
const BOARD_RAISE_PX := 80.0
const BOARD_OUTER := Rect2(176, 40.0 - BOARD_RAISE_PX, 1328, 776)
const FACE_VIEWPORT := Rect2(224, 128.0 - BOARD_RAISE_PX, 1232, 616)
const PYRAMID_AREA := Rect2(224, 272.0 - BOARD_RAISE_PX, 1232, 464)
const FACE_CENTER_X := 840.0
## Visible floor line in front of the board dais (Nib feet + lever feet land here).
## Dais sits at y 812 height 96; front face ≈896, floor shadow ≈904. Feet walk 904–940.
const HALL_FLOOR_Y := 920.0

const SLOT_NORMAL := 128.0
const HGAP_NORMAL := 24.0
## 32 leaves air under each low plinth slab; 3×128 + 2×32 = 448 ≤ 464 pyramid area.
const VGAP_NORMAL := 32.0
const MAX_PER_LINE_NORMAL := 8

const SLOT_COMPACT := 80.0
const HGAP_COMPACT := 16.0
## 20 leaves air under compact slabs; 4×80 + 3×20 = 380 ≤ 464.
const VGAP_COMPACT := 20.0
const MAX_PER_LINE_COMPACT := 14
const MAX_COMPACT_LINES := 4

const SILHOUETTE := Color(0.04, 0.03, 0.025, 0.92)

## Collector's Crest + boss mounts (Visual Picker Option A wall + Option C crest).
## Boss strip sits below the oak plate on the extended face (clear of the lever).
const CREST_RECT_LOCAL := Rect2(16, 12, 120, 120)
const BOSS_STRIP_LOCAL := Rect2(40, 620, 1000, 88)
const BOSS_MOUNT := Vector2(64, 72)
const BOSS_MOUNT_GAP := 10.0
## Player-facing rarity keys — Commons / Uncommons / Rares (never capital-T word).
const RARITY_COPY_KEY := {1: "board.rank1", 2: "board.rank2", 3: "board.rank3"}


## Membership for one pool. One function for board, lights and 100% checks.
static func board_ids(rules: Dictionary, items_by_id: Dictionary, pool_id: String) -> Array[String]:
	var out: Array[String] = []
	var want := str(pool_id)
	if want == "":
		return out
	for raw_id in items_by_id.keys():
		var card: Variant = items_by_id[raw_id]
		if typeof(card) != TYPE_DICTIONARY:
			continue
		if not _is_board_member(rules, card as Dictionary):
			continue
		if _pool_of(rules, card as Dictionary) != want:
			continue
		out.append(str((card as Dictionary).get("id", raw_id)))
	out.sort_custom(func(a: String, b: String) -> bool:
		var ca: Dictionary = items_by_id.get(a, {})
		var cb: Dictionary = items_by_id.get(b, {})
		var na := str(ca.get("name", a)).to_lower()
		var nb := str(cb.get("name", b)).to_lower()
		if na != nb:
			return na < nb
		return a < b
	)
	return out


## With Grandpa's Will the cabinet is a collection: one face for each rank, every item of
## every area on it, nothing to open. Backdrops are borrowed from the areas.
const RANK_FACES := [
	{"rank": 1, "pool_id": "rank1", "name": "Commons", "slug": "ashen"},
	{"rank": 2, "pool_id": "rank2", "name": "Uncommons", "slug": "crystal"},
	{"rank": 3, "pool_id": "rank3", "name": "Rares", "slug": "shadow"},
]


static func by_rank(rules: Dictionary) -> bool:
	return WILL.is_on(rules)


static func _rank_faces(rules: Dictionary, items_by_id: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var all: Array[String] = []
	for raw in CAMPAIGN_SHELL.biomes_of(rules):
		all.append_array(board_ids(rules, items_by_id, str((raw as Dictionary).get("id", ""))))
	for i in RANK_FACES.size():
		var f: Dictionary = RANK_FACES[i].duplicate()
		## Area by area, so the shelf fills from the left as the mountain opens.
		var ids: Array = all.filter(func(id: String) -> bool:
			return clampi(BucketRules.tier_of(items_by_id.get(id, {})), 1, 3) == int(f["rank"]))
		f["index"] = i
		f["by_rank"] = true
		f["ids"] = ids
		f["rows"] = {int(f["rank"]): ids}
		out.append(f)
	return out


## What a slot shows: brought home, revealed, or still only an outline.
static func will_slot_state(rules: Dictionary, state: Dictionary, card: Dictionary, held := []) -> StringName:
	var id := str(card.get("id", ""))
	if slot_state({}, state, id, held) == &"claimed":
		return &"claimed"
	return &"revealed" if CAMPAIGN_SHELL.card_open(rules, state, id, _pool_of(rules, card)) else &"hidden"


static func faces(rules: Dictionary, items_by_id: Dictionary) -> Array[Dictionary]:
	if by_rank(rules):
		return _rank_faces(rules, items_by_id)
	var out: Array[Dictionary] = []
	var biomes: Array = CAMPAIGN_SHELL.biomes_of(rules)
	var i := 0
	for raw in biomes:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var biome: Dictionary = raw
		var pool_id := str(biome.get("id", "b%d" % (i + 1)))
		var ids: Array[String] = board_ids(rules, items_by_id, pool_id)
		var rows := {3: [], 2: [], 1: []}
		for id in ids:
			var card: Dictionary = items_by_id.get(id, {})
			var tier: int = clampi(BucketRules.tier_of(card), 1, 3)
			(rows[tier] as Array).append(id)
		for t in [3, 2, 1]:
			var line: Array = rows[t]
			line.sort_custom(func(a, b) -> bool:
				var ca: Dictionary = items_by_id.get(str(a), {})
				var cb: Dictionary = items_by_id.get(str(b), {})
				var na := str(ca.get("name", a)).to_lower()
				var nb := str(cb.get("name", b)).to_lower()
				if na != nb:
					return na < nb
				return str(a) < str(b)
			)
			rows[t] = line
		out.append({
			"pool_id": pool_id,
			"name": str(biome.get("name", pool_id)),
			"slug": str(SLUGS.get(pool_id, pool_id)),
			"index": i,
			"rows": rows,
			"ids": ids,
		})
		i += 1
	return out


## Face-local pixel layout for the pyramid slots.
static func layout(face: Dictionary) -> Dictionary:
	if bool(face.get("by_rank", false)):
		## One rank, wrapped over as few even lines as fit.
		var all: Array = face["ids"]
		var most: int = MAX_PER_LINE_NORMAL if all.size() <= MAX_PER_LINE_NORMAL * 3 else MAX_PER_LINE_COMPACT
		var n_lines: int = maxi(1, ceili(all.size() / float(most)))
		var per: int = maxi(1, ceili(all.size() / float(n_lines)))
		var lines: Array = []
		for i in range(0, all.size(), per):
			lines.append({"ids": all.slice(i, i + per)})
		return _layout_normal(lines) if most == MAX_PER_LINE_NORMAL else _layout_compact(lines)
	var rows: Dictionary = face.get("rows", {3: [], 2: [], 1: []})
	var tiers: Array = []
	for t in [3, 2, 1]:
		var line: Array = rows.get(t, [])
		if line is Array and not (line as Array).is_empty():
			tiers.append({"tier": t, "ids": line})
	var need_compact := false
	for raw in tiers:
		if (raw["ids"] as Array).size() > MAX_PER_LINE_NORMAL:
			need_compact = true
			break
	if tiers.size() > 3:
		need_compact = true
	if need_compact:
		return _layout_compact(tiers)
	return _layout_normal(tiers)


static func claimed_unique(state: Dictionary, face: Dictionary) -> int:
	var banked: Dictionary = state.get("banked", {})
	if typeof(banked) != TYPE_DICTIONARY:
		banked = {}
	var n := 0
	for id in _face_ids(face):
		if banked.has(str(id)):
			n += 1
	return n


## Arch lights: one per unique find that has *landed* on the board.
## Nathan lock: a light never turns on before its item arrives (satchel land / place_claimed).
## Prefer `landed` (ids that finished presentation). Legacy callers without `landed`
## fall back to banked − held (held = still in the satchel queue).
static func lights_lit(rules: Dictionary, state: Dictionary, face: Dictionary, held := [], landed = null) -> int:
	if bool(face.get("by_rank", false)):
		return 0
	var quota: int = CAMPAIGN_SHELL.quota_of(rules)
	if _portal_opened_for_next(rules, state, face):
		return quota
	if typeof(landed) == TYPE_DICTIONARY:
		var n := 0
		for id in _face_ids(face):
			if (landed as Dictionary).has(str(id)):
				n += 1
		return clampi(n, 0, quota)
	var claimed := claimed_unique(state, face)
	var held_in := _held_in_face(face, held)
	return clampi(claimed - held_in, 0, quota)


static func lever_state(rules, state, face) -> StringName:
	var rules_d: Dictionary = rules if typeof(rules) == TYPE_DICTIONARY else {}
	var state_d: Dictionary = state if typeof(state) == TYPE_DICTIONARY else {}
	var face_d: Dictionary = face if typeof(face) == TYPE_DICTIONARY else {}
	if bool(face_d.get("by_rank", false)):
		return &"locked"
	var quota: int = CAMPAIGN_SHELL.quota_of(rules_d)
	var lit: int = lights_lit(rules_d, state_d, face_d, [])
	if lit < quota:
		return &"locked"
	if _portal_opened_for_next(rules_d, state_d, face_d):
		return &"spent"
	return &"ready"


static func is_complete(state, face) -> bool:
	var ids: Array = _face_ids(face)
	if ids.is_empty():
		return false
	return claimed_unique(state, face) == ids.size()


static func is_face_locked(rules: Dictionary, state: Dictionary, face: Dictionary) -> bool:
	if bool(face.get("by_rank", false)):
		return false
	var idx := int(face.get("index", 0))
	if idx <= 0:
		return false
	var biomes: Array = CAMPAIGN_SHELL.biomes_of(rules)
	if idx >= biomes.size():
		return true
	var biome: Dictionary = biomes[idx]
	return not _map_has(state, str(biome.get("id", "")))


## Two states only: unclaimed (dark silhouette) or claimed (full color).
## bank_pending / held ids stay visually unclaimed until Homecoming place_claimed
## (satchel float → land → poof, then the slot lights). Credit may already be in banked.
static func slot_state(_cabin_seen: Dictionary, state: Dictionary, id: String, held := []) -> StringName:
	var sid := str(id)
	if sid == "":
		return &"unclaimed"
	## Still in the satchel ceremony queue — do not light the plinth early.
	for raw in held:
		if str(raw) == sid:
			return &"unclaimed"
	var banked: Dictionary = state.get("banked", {})
	if typeof(banked) != TYPE_DICTIONARY:
		banked = {}
	if banked.has(sid):
		return &"claimed"
	return &"unclaimed"


## Floor spill grid for Rope Exit open-satchel haul (rows of up to max_cols).
## Default cell 60 + gap 16 = 76 px pitch (floor_grid_cell.png).
## Returns local top-left positions for n cells of size cell_px.
static func satchel_grid_positions(n: int, cell_px: float = 60.0, max_cols: int = 5, gap: float = 16.0) -> Array:
	var out: Array = []
	var count := maxi(0, n)
	if count <= 0:
		return out
	var cols := mini(max_cols, count)
	var rows := int(ceil(float(count) / float(maxi(1, max_cols))))
	var i := 0
	for row in rows:
		var remaining := count - i
		var row_cols := mini(cols, remaining)
		var row_w: float = float(row_cols) * cell_px + float(maxi(0, row_cols - 1)) * gap
		var x0: float = -row_w * 0.5
		var y: float = float(row) * (cell_px + gap)
		for c in row_cols:
			out.append(Vector2(x0 + float(c) * (cell_px + gap), y))
			i += 1
	return out


## Hotbar New! badge — absorbed from CollectionJourney.item_status.
static func item_status(
	card_id: String,
	seen_map: Dictionary,
	banked: Dictionary,
	held_ids: Array = []
) -> String:
	var id := str(card_id)
	if id == "":
		return STATUS_UNKNOWN
	var qty := 0
	for raw in held_ids:
		if str(raw) == id:
			qty += 1
	var is_banked: bool = banked.has(id)
	if is_banked:
		return STATUS_BANKED_CARRIED if qty > 0 else STATUS_BANKED
	if qty > 0:
		return STATUS_CARRIED
	if bool(seen_map.get(id, false)):
		return STATUS_SEEN
	return STATUS_UNKNOWN


static func face_ids_flat(face: Dictionary) -> Array:
	return _face_ids(face)


static func next_biome_id(rules: Dictionary, face: Dictionary) -> String:
	var idx := int(face.get("index", 0))
	var biomes: Array = CAMPAIGN_SHELL.biomes_of(rules)
	if idx + 1 >= biomes.size():
		var endless: Dictionary = rules.get("endless", {})
		return str(endless.get("id", "endless"))
	return str((biomes[idx + 1] as Dictionary).get("id", ""))


static func prev_biome_name(rules: Dictionary, face: Dictionary) -> String:
	var idx := int(face.get("index", 0))
	if idx <= 0:
		return ""
	var biomes: Array = CAMPAIGN_SHELL.biomes_of(rules)
	if idx - 1 >= biomes.size():
		return ""
	return str((biomes[idx - 1] as Dictionary).get("name", ""))


## Common / Uncommon / Rare (singular) — never the capital-T word.
static func rarity_name(rank: int) -> String:
	return COPY.item_rank_name(clampi(rank, 1, 3))


## Commons / Uncommons / Rares for row rails (existing board.rankN copy).
static func rarity_row_label(rank: int) -> String:
	var key: String = str(RARITY_COPY_KEY.get(clampi(rank, 1, 3), "board.rank1"))
	var fallback := "Commons"
	match clampi(rank, 1, 3):
		3:
			fallback = "Rares"
		2:
			fallback = "Uncommons"
		_:
			fallback = "Commons"
	return COPY.text(key, fallback)


static func rarity_metal(rank: int) -> Color:
	return RANKS.metal(clampi(rank, 1, 3))


## Collector's Crest progress for one face: home / total unique finds.
static func crest_progress(state: Dictionary, face: Dictionary) -> Dictionary:
	var total: int = _face_ids(face).size()
	var home: int = claimed_unique(state, face)
	return {"home": home, "total": total, "label": COPY.fill(
		"board.rank.count",
		{"n": home, "all": total},
		"{n} of {all} brought home"
	)}


## Boss cards for this face's biome pool (rank 3 mill monsters). Will faces: empty.
static func boss_ids_for_face(rules: Dictionary, monsters_by_id: Dictionary, face: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if bool(face.get("by_rank", false)):
		return out
	var want_pool := str(face.get("pool_id", ""))
	if want_pool == "":
		return out
	for raw_id in monsters_by_id.keys():
		var card: Variant = monsters_by_id[raw_id]
		if typeof(card) != TYPE_DICTIONARY:
			continue
		var m: Dictionary = card
		var st := str(m.get("status", "live"))
		if st == "retired" or st == "hold":
			continue
		if clampi(BucketRules.tier_of(m), 1, 3) < 3:
			continue
		if BucketRules.is_token(m):
			continue
		if _pool_of(rules, m) != want_pool:
			continue
		out.append(str(m.get("id", raw_id)))
	out.sort_custom(func(a: String, b: String) -> bool:
		var ca: Dictionary = monsters_by_id.get(a, {})
		var cb: Dictionary = monsters_by_id.get(b, {})
		var na := str(ca.get("name", a)).to_lower()
		var nb := str(cb.get("name", b)).to_lower()
		if na != nb:
			return na < nb
		return a < b
	)
	return out


## True when this boss has been met or beaten (never spoil unencountered art).
static func boss_encountered(monster_record: Dictionary, met_monsters: Dictionary, boss_id: String) -> bool:
	var id := str(boss_id)
	if id == "":
		return false
	if bool(met_monsters.get(id, false)):
		return true
	var row: Variant = monster_record.get(id, null)
	if typeof(row) != TYPE_DICTIONARY:
		return false
	return int((row as Dictionary).get("met", 0)) > 0 \
			or int((row as Dictionary).get("beaten", 0)) > 0


## Per-boss defeat count from the cabin record. Missing rows → 0 (save-safe).
static func boss_defeat_count(monster_record: Dictionary, boss_id: String) -> int:
	var id := str(boss_id)
	if id == "":
		return 0
	var row: Variant = monster_record.get(id, null)
	if typeof(row) != TYPE_DICTIONARY:
		return 0
	return maxi(0, int((row as Dictionary).get("beaten", 0)))


## Face-local rects for boss mounts in BOSS_STRIP_LOCAL. Compact when many.
static func boss_mount_layout(boss_ids: Array) -> Dictionary:
	var ids: Array = []
	for raw in boss_ids:
		var sid := str(raw)
		if sid != "":
			ids.append(sid)
	var n: int = ids.size()
	var rects := {}
	if n <= 0:
		return {"rects": rects, "slot": BOSS_MOUNT}
	var slot: Vector2 = BOSS_MOUNT
	var gap: float = BOSS_MOUNT_GAP
	var strip: Rect2 = BOSS_STRIP_LOCAL
	var need_w: float = float(n) * slot.x + float(maxi(0, n - 1)) * gap
	if need_w > strip.size.x:
		slot = Vector2(52, 60)
		gap = 6.0
		need_w = float(n) * slot.x + float(maxi(0, n - 1)) * gap
	var x0: float = strip.position.x + maxf(0.0, (strip.size.x - need_w) * 0.5)
	var y0: float = strip.position.y + maxf(0.0, (strip.size.y - slot.y) * 0.5)
	for i in n:
		rects[str(ids[i])] = Rect2(Vector2(x0 + float(i) * (slot.x + gap), y0), slot)
	return {"rects": rects, "slot": slot}


## Left-side rarity rail hints from a layout() result (rank → face-local y band).
static func rarity_rails(face: Dictionary, lay: Dictionary) -> Array:
	var out: Array = []
	if bool(face.get("by_rank", false)):
		## One face = one rarity; single rail for the whole shelf.
		var rank: int = clampi(int(face.get("rank", 1)), 1, 3)
		out.append({
			"rank": rank,
			"label": rarity_row_label(rank),
			"metal": rarity_metal(rank),
			"y": 120.0,
			"h": 360.0,
		})
		return out
	var rows: Dictionary = face.get("rows", {})
	var rects: Dictionary = lay.get("rects", {})
	for t in [3, 2, 1]:
		var line: Array = rows.get(t, [])
		if not (line is Array) or (line as Array).is_empty():
			continue
		var y_min := 9999.0
		var y_max := 0.0
		for id in line:
			var r: Variant = rects.get(str(id), null)
			if typeof(r) != TYPE_RECT2:
				continue
			var abs_r: Rect2 = r
			var local_y: float = abs_r.position.y - FACE_VIEWPORT.position.y
			y_min = minf(y_min, local_y)
			y_max = maxf(y_max, local_y + abs_r.size.y)
		if y_min > 9000.0:
			continue
		out.append({
			"rank": int(t),
			"label": rarity_row_label(int(t)),
			"metal": rarity_metal(int(t)),
			"y": y_min,
			"h": maxf(24.0, y_max - y_min),
		})
	return out


# --- internals ---------------------------------------------------------------


static func _is_board_member(rules: Dictionary, card: Dictionary) -> bool:
	var st := str(card.get("status", "live"))
	if st == "retired" or st == "hold":
		return false
	if BucketRules.is_token(card):
		return false
	if BucketRules.is_always_starter(card):
		return false
	var pool := _pool_of(rules, card)
	return pool != ""


static func _pool_of(rules: Dictionary, card: Dictionary) -> String:
	var bucket: int = BucketRules.of_card(card)
	if bucket < 1:
		return ""
	var mapped := CAMPAIGN_SHELL.pool_for_bucket(rules, bucket)
	if mapped != "":
		return mapped
	return "b%d" % mini(5, bucket)


static func _face_ids(face: Dictionary) -> Array:
	var ids: Variant = face.get("ids", null)
	if ids is Array:
		return ids as Array
	var out: Array = []
	var rows: Dictionary = face.get("rows", {})
	for t in [3, 2, 1]:
		for id in rows.get(t, []):
			out.append(str(id))
	return out


static func _held_has(held: Array, id: String) -> bool:
	for raw in held:
		if str(raw) == id:
			return true
	return false


static func _held_in_face(face: Dictionary, held: Array) -> int:
	var face_set := {}
	for id in _face_ids(face):
		face_set[str(id)] = true
	var seen := {}
	var n := 0
	for raw in held:
		var sid := str(raw)
		if sid == "" or seen.has(sid) or not face_set.has(sid):
			continue
		seen[sid] = true
		n += 1
	return n


static func _map_has(state: Dictionary, biome_id: String) -> bool:
	var pieces: Variant = state.get("map_pieces", [])
	if typeof(pieces) != TYPE_ARRAY:
		return false
	for raw in pieces as Array:
		if str(raw) == biome_id:
			return true
	return false


static func _portal_opened_for_next(rules: Dictionary, state: Dictionary, face: Dictionary) -> bool:
	var nxt := next_biome_id(rules, face)
	if nxt == "" or nxt == "endless":
		return bool(state.get("endless_unlocked", false))
	return _map_has(state, nxt)


static func _layout_normal(tiers: Array) -> Dictionary:
	var slot := SLOT_NORMAL
	var hgap := HGAP_NORMAL
	var vgap := VGAP_NORMAL
	var line_h := slot
	var block_h: float = float(tiers.size()) * line_h + float(maxi(0, tiers.size() - 1)) * vgap
	var area_local := Rect2(
		PYRAMID_AREA.position - FACE_VIEWPORT.position,
		PYRAMID_AREA.size
	)
	## Top-align the pyramid in PYRAMID_AREA (screen y 192 after #512 raise).
	## With VGAP_NORMAL 32, block_h is 448 and leftover air sits under the bottom row.
	var y0: float = area_local.position.y
	if tiers.size() != 3:
		y0 = area_local.position.y + (area_local.size.y - block_h) * 0.5
	var rects := {}
	var y := y0
	for raw in tiers:
		var ids: Array = raw["ids"]
		var n: int = ids.size()
		var w: float = float(n) * slot + float(maxi(0, n - 1)) * hgap
		var x0: float = FACE_CENTER_X - FACE_VIEWPORT.position.x - w * 0.5
		## Convert to absolute screen x for callers that want board space:
		## store absolute px (screen) in rects so slot_global_center is simple.
		var abs_x0: float = FACE_VIEWPORT.position.x + x0
		var abs_y: float = FACE_VIEWPORT.position.y + y
		for i in n:
			var id := str(ids[i])
			rects[id] = Rect2(abs_x0 + float(i) * (slot + hgap), abs_y, slot, slot)
		y += line_h + vgap
	return {"mode": "normal", "slot": int(slot), "rects": rects}


static func _layout_compact(tiers: Array) -> Dictionary:
	var slot := SLOT_COMPACT
	var hgap := HGAP_COMPACT
	var vgap := VGAP_COMPACT
	## Expand wrapped lines per tier.
	var lines: Array = []
	for raw in tiers:
		var ids: Array = raw["ids"]
		var i := 0
		while i < ids.size():
			var chunk: Array = ids.slice(i, mini(ids.size(), i + MAX_PER_LINE_COMPACT))
			lines.append(chunk)
			i += MAX_PER_LINE_COMPACT
	if lines.size() > MAX_COMPACT_LINES:
		push_warning(
			"TrophyBoardModel: compact overflow (%d lines > %d)" % [lines.size(), MAX_COMPACT_LINES]
		)
	var use_lines: Array = lines.slice(0, mini(lines.size(), MAX_COMPACT_LINES))
	var block_h: float = float(use_lines.size()) * slot + float(maxi(0, use_lines.size() - 1)) * vgap
	var area_local := Rect2(
		PYRAMID_AREA.position - FACE_VIEWPORT.position,
		PYRAMID_AREA.size
	)
	var y0: float = area_local.position.y + (area_local.size.y - block_h) * 0.5
	var rects := {}
	var y := y0
	for chunk in use_lines:
		var ids: Array = chunk
		var n: int = ids.size()
		var w: float = float(n) * slot + float(maxi(0, n - 1)) * hgap
		var x0: float = FACE_CENTER_X - FACE_VIEWPORT.position.x - w * 0.5
		var abs_x0: float = FACE_VIEWPORT.position.x + x0
		var abs_y: float = FACE_VIEWPORT.position.y + y
		for i in n:
			rects[str(ids[i])] = Rect2(abs_x0 + float(i) * (slot + hgap), abs_y, slot, slot)
		y += slot + vgap
	return {"mode": "compact", "slot": int(slot), "rects": rects, "overflow": lines.size() > MAX_COMPACT_LINES}
