extends RefCounted
## Search, sort, rank/keyword filters, and Apothecary Cabinet theme for Grandpa's Journal.
## Pure: no scene needed. Rows are catalog cards (dictionaries with id, name, call_name, tier).
## Never returns the word "Tier" for player-facing labels.

const COPY := preload("res://scripts/player_copy.gd")
const RANK_COLORS := preload("res://scripts/ui/rank_colors.gd")
const UX := preload("res://scripts/ux_style.gd")
const KW := preload("res://scripts/keyword_defs.gd")

## book: the catalog's own order. seen: the newest met or found first.
const SORTS := ["book", "name", "rank", "seen"]

## Apothecary (Items) — warm parchment / brass-gold wood.
const ITEM_BG := Color("f3e6d0")
const ITEM_BG_DEEP := Color("e8d4b0")
const ITEM_FRAME := Color("8a5a28")
const ITEM_FRAME_HI := Color("c9a24a")
const ITEM_INK := Color("3a2414")
const ITEM_MUTED := Color("5a3a22")
const ITEM_WELL := Color("efe0c4")
const ITEM_ACCENT := Color("b8862e")
const ITEM_STYLE_ID := "apothecary"

## Bestiary (Monsters) — cool slate-obsidian / iron-crimson.
const MON_BG := Color("1c2228")
const MON_BG_DEEP := Color("12161c")
const MON_FRAME := Color("6a3038")
const MON_FRAME_HI := Color("a04850")
const MON_INK := Color("e8e0d4")
const MON_MUTED := Color("a89888")
const MON_WELL := Color("10141a")
const MON_ACCENT := Color("c05058")
const MON_STYLE_ID := "bestiary"


static func shown_name(row: Dictionary) -> String:
	var s: String = str(row.get("call_name", "")).strip_edges()
	if s == "":
		s = str(row.get("name", row.get("id", ""))).strip_edges()
	return s


## Every word typed must appear somewhere in the name.
static func matches(row: Dictionary, query: String) -> bool:
	var q := query.strip_edges().to_lower()
	if q == "":
		return true
	var hay := (shown_name(row) + " " + str(row.get("name", ""))).to_lower()
	for word in q.split(" ", false):
		if not hay.contains(word):
			return false
	return true


## Minion 1 to Boss 3 for monsters, Common 1 to Rare 3 for items. 0 when unknown.
static func tier(row: Dictionary) -> int:
	var t = row.get("tier", 0)
	if typeof(t) == TYPE_INT or typeof(t) == TYPE_FLOAT:
		return int(t)
	if typeof(t) == TYPE_STRING and (t as String).is_valid_int():
		return int(t)
	return 0


static func next_sort(sort: String) -> String:
	var i := SORTS.find(sort)
	return SORTS[(i + 1) % SORTS.size()]


## Player-facing singular rank. kind: "items" | "bestiary" | "item" | "monster".
## Never returns "Tier", "Weak", "Tough", or "Deadly".
static func rank_label(kind: String, t: int) -> String:
	var k := _norm_kind(kind)
	var clamped: int = clampi(t, 1, 3)
	if clamped < 1:
		return ""
	if k == "items":
		return COPY.item_rank_name(clamped)
	return COPY.monster_rank_name(clamped)


## Band header over an index group (plural when the copy has a plural board sign for items).
static func band_label(kind: String, t: int) -> String:
	var k := _norm_kind(kind)
	var clamped: int = clampi(t, 1, 3)
	if clamped < 1:
		return ""
	if k == "items":
		## Trophy-hall board signs already say Commons / Uncommons / Rares.
		match clamped:
			1:
				return COPY.text("board.rank1", "Commons")
			2:
				return COPY.text("board.rank2", "Uncommons")
			3:
				return COPY.text("board.rank3", "Rares")
			_:
				return ""
	## Monsters: Minions / Elites / Bosses — never Commons.
	match clamped:
		1:
			return COPY.text("journal.band.minions", "Minions")
		2:
			return COPY.text("journal.band.elites", "Elites")
		3:
			return COPY.text("journal.band.bosses", "Bosses")
		_:
			return ""


## Copper / silver / gold (items) or bronze / silver / gold (monsters) rim metal.
static func rank_metal(t: int) -> Color:
	return RANK_COLORS.metal(clampi(t, 1, 3))


## Cabinet palette for the active tab. Distinct Items vs Monsters at a glance.
static func theme_for(kind: String) -> Dictionary:
	var k := _norm_kind(kind)
	if k == "items":
		return {
			"id": ITEM_STYLE_ID,
			"kind": "items",
			"bg": ITEM_BG,
			"bg_deep": ITEM_BG_DEEP,
			"frame": ITEM_FRAME,
			"frame_hi": ITEM_FRAME_HI,
			"ink": ITEM_INK,
			"muted": ITEM_MUTED,
			"well": ITEM_WELL,
			"accent": ITEM_ACCENT,
		}
	return {
		"id": MON_STYLE_ID,
		"kind": "bestiary",
		"bg": MON_BG,
		"bg_deep": MON_BG_DEEP,
		"frame": MON_FRAME,
		"frame_hi": MON_FRAME_HI,
		"ink": MON_INK,
		"muted": MON_MUTED,
		"well": MON_WELL,
		"accent": MON_ACCENT,
	}


## True when two themes are visually distinct (Items vs Monsters).
static func themes_distinct(a: Dictionary, b: Dictionary) -> bool:
	if a.is_empty() or b.is_empty():
		return false
	if str(a.get("id", "")) == str(b.get("id", "")):
		return false
	if a.get("bg") == b.get("bg"):
		return false
	if a.get("frame") == b.get("frame"):
		return false
	return true


## Keyword ids present in ability / explainer / call text (player-shown only).
static func keywords_in_row(row: Dictionary) -> Array:
	if typeof(row) != TYPE_DICTIONARY:
		return []
	var bits: PackedStringArray = PackedStringArray()
	for key in ["ability", "explainer", "call_name", "reminder"]:
		var s: String = str(row.get(key, "")).strip_edges()
		if s != "":
			bits.append(s)
	var hay: String = " ".join(bits)
	if hay == "":
		return []
	## Paint once so collect_kw_ids sees [url=kw:…] chips.
	var painted: String = UX.paint(hay, true, "#E07A7A", "", false, true)
	var ids: Array = UX.collect_kw_ids(painted)
	## Also catch Option B combat words that paint without tip urls (Attack / Block / HP / Spin / Keep).
	var low := hay.to_lower()
	var fallbacks := {
		"attack": ["attack", "attacks", "attacked", "attacking"],
		"block": ["block", "blocks", "blocked", "blocking"],
		"hp": ["hp"],
		"spin": ["spin", "spins", "spun", "spinning"],
		"keep": ["keep", "kept"],
		"defeated": ["defeat", "defeats", "defeated", "defeating"],
	}
	for kid in fallbacks.keys():
		if ids.has(kid):
			continue
		var hit := false
		for w in fallbacks[kid]:
			if low.find(str(w)) >= 0:
				hit = true
				break
		if hit:
			ids.append(kid)
	return ids


## Flat StyleBox for cabinet panels / index cells. Rank metal overrides the rim when > 0.
static func style_box(kind: String, rank: int = 0, selected: bool = false) -> StyleBoxFlat:
	var th: Dictionary = theme_for(kind)
	var sb := StyleBoxFlat.new()
	sb.bg_color = th.well if not selected else th.bg_deep
	var rim: Color = th.frame_hi if selected else th.frame
	if rank >= 1:
		rim = rank_metal(rank)
	sb.border_color = rim
	var bw: int = 4 if selected else 3
	sb.set_border_width_all(bw)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	if selected:
		sb.shadow_color = Color(th.accent.r, th.accent.g, th.accent.b, 0.35)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 2)
	return sb


## Outer cabinet frame (apothecary wood vs bestiary iron).
static func cabinet_frame_style(kind: String) -> StyleBoxFlat:
	var th: Dictionary = theme_for(kind)
	var sb := StyleBoxFlat.new()
	sb.bg_color = th.bg
	sb.border_color = th.frame_hi
	sb.set_border_width_all(6)
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 12
	sb.corner_radius_bottom_right = 12
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	## Inner wood / iron lip.
	sb.draw_center = true
	return sb


static func filter_chip_style(kind: String, on: bool) -> StyleBoxFlat:
	var th: Dictionary = theme_for(kind)
	var sb := StyleBoxFlat.new()
	sb.bg_color = th.accent if on else th.well
	sb.border_color = th.frame_hi if on else th.frame
	sb.set_border_width_all(2)
	sb.corner_radius_top_left = 16
	sb.corner_radius_top_right = 16
	sb.corner_radius_bottom_left = 16
	sb.corner_radius_bottom_right = 16
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


## `seen_order` lists ids from first met to last met.
## `rank_filter` 0 = all ranks; 1–3 = that rank only.
## `keyword_filter` empty = all; otherwise keep rows whose ability mentions that keyword id.
static func apply(
	rows: Array,
	query: String,
	sort: String,
	seen_order: Array = [],
	rank_filter: int = 0,
	keyword_filter: String = ""
) -> Array:
	var keep: Array = []
	var kw: String = keyword_filter.strip_edges().to_lower()
	for i in rows.size():
		var r = rows[i]
		if typeof(r) != TYPE_DICTIONARY:
			continue
		if not matches(r, query):
			continue
		if rank_filter >= 1 and tier(r) != rank_filter:
			continue
		if kw != "":
			var kids: Array = keywords_in_row(r)
			var hit := false
			for kid in kids:
				if str(kid) == kw:
					hit = true
					break
			if not hit:
				continue
		keep.append({"row": r, "at": i})
	var when := {}
	for i in seen_order.size():
		when[str(seen_order[i])] = i
	match sort:
		"name":
			keep.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var na := shown_name(a.row).to_lower()
				var nb := shown_name(b.row).to_lower()
				return na < nb if na != nb else a.at < b.at)
		"rank":
			keep.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var ta := tier(a.row)
				var tb := tier(b.row)
				if ta != tb:
					return ta < tb
				var na := shown_name(a.row).to_lower()
				var nb := shown_name(b.row).to_lower()
				return na < nb if na != nb else a.at < b.at)
		"seen":
			keep.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var wa: int = int(when.get(str(a.row.get("id", "")), -1))
				var wb: int = int(when.get(str(b.row.get("id", "")), -1))
				return wa > wb if wa != wb else a.at < b.at)
	var out: Array = []
	for k in keep:
		out.append(k.row)
	return out


## Unique keyword ids across rows, stable first-seen order (for the filter bar).
static func catalog_keywords(rows: Array) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for r in rows:
		if typeof(r) != TYPE_DICTIONARY:
			continue
		for kid in keywords_in_row(r):
			var k: String = str(kid)
			if k == "" or seen.has(k):
				continue
			seen[k] = true
			out.append(k)
	return out


static func _norm_kind(kind: String) -> String:
	var k := kind.strip_edges().to_lower()
	if k == "item" or k == "items" or k == "curiosities":
		return "items"
	return "bestiary"
