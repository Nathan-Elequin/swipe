extends RefCounted
## A few plain words under the picture of an item in the hand, for new players
## ("3 Attack, or 1 and Keep"). Pure: built from the card's own data, never written
## per card. Shown for the first few outings, then off, unless Settings says otherwise.
##
## Where the words come from, in order:
##   1. An item that offers a choice of hits: built from its options.
##   2. The card's short log line (the catalog's "log_hint"), when it is short enough.
##   3. A plain Attack, Block or Heal number from the card's data.
## Anything else gets no words; the hover still explains it.

const COPY := preload("res://scripts/player_copy.gd")

## Outings with words on, counting the one being played.
const FIRST_OUTINGS := 3
## Longest line that fits under the picture on one line.
const MAX_CHARS := 24
const MODES: Array[String] = ["auto", "on", "off"]


## mode: "auto" (first outings only), "on" or "off". outings: outings set out on,
## counting the one in hand.
static func shown(mode: String, outings: int) -> bool:
	match mode:
		"on":
			return true
		"off":
			return false
	return outings <= FIRST_OUTINGS


static func next_mode(mode: String) -> String:
	var i: int = MODES.find(mode)
	return MODES[(i + 1) % MODES.size()] if i >= 0 else MODES[1]


## card: the catalog row (needs "ops", "log_hint", "name").
static func line(card: Dictionary) -> String:
	if card.is_empty():
		return ""
	var ops: Dictionary = card.get("ops", {}) if typeof(card.get("ops", {})) == TYPE_DICTIONARY else {}
	var k: String = str(ops.get("kind", ""))
	if k == "choose":
		var chosen: String = _choose_line(ops.get("options", []))
		return chosen if chosen.length() <= MAX_CHARS else ""
	var hint: String = _plain(str(card.get("log_hint", "")))
	if hint != "" and hint.length() <= MAX_CHARS and hint.to_lower() != str(card.get("name", "")).strip_edges().to_lower():
		return hint
	var n: int = int(ops.get("n", 0)) if ops.get("n") != null else 0
	if n > 0:
		match k:
			"atk":
				return COPY.fill("item_words.atk", {"n": n})
			"blk":
				return COPY.fill("item_words.blk", {"n": n})
			"heal":
				return COPY.fill("item_words.heal", {"n": n})
	return ""


static func _choose_line(options: Variant) -> String:
	if typeof(options) != TYPE_ARRAY or (options as Array).is_empty():
		return ""
	var parts: PackedStringArray = []
	var i: int = 0
	for o in options:
		if typeof(o) != TYPE_DICTIONARY or not (o as Dictionary).has("atk"):
			return ""
		var n: int = int(o.get("atk", 0))
		var s: String = COPY.fill("item_words.atk", {"n": n}) if i == 0 else COPY.fill("item_words.or", {"n": n})
		if bool(o.get("keep", false)):
			s = COPY.fill("item_words.keep", {"what": s})
		parts.append(s)
		i += 1
	return ", ".join(parts)


## Card shorthand never reaches the player.
static func _plain(s: String) -> String:
	var t: String = s.strip_edges()
	t = t.replace("ATK", "Attack").replace("BLK", "Block")
	return t
