extends RefCounted
## "Copy my hand": the fight on screen as plain text, for asking a friend "what would you
## do here?". Pure: main.gd's state is gathered by scripts/ui/copy_hand.gd and handed in as
## plain dictionaries, so the words can be checked without a scene.
##
## state = {
##   hp, moves,
##   monsters: [{name, hp, atk, facing}],   ## wheel order
##   items: [{name, kind, n, spent, hidden}], ## hand order; kind is the card's number kind
## }

const COPY := preload("res://scripts/player_copy.gd")


## The word in front of an item's number. "" when the number speaks for itself.
static func kind_word(kind: String) -> String:
	match kind:
		"ATK":
			return COPY.text("hand.copy.kind.attack", "Attack")
		"BLK":
			return COPY.text("hand.copy.kind.block", "Block")
		"HP":
			return COPY.text("hand.copy.kind.heal", "Heal")
	return ""


static func item_line(it: Dictionary) -> String:
	if bool(it.get("hidden", false)):
		return COPY.text("hand.copy.hidden", "Something hidden")
	var name: String = str(it.get("name", "")).strip_edges()
	var n: String = str(it.get("n", "")).strip_edges()
	var word: String = kind_word(str(it.get("kind", "")))
	var out: String = name
	if n.is_valid_int():
		out = "%s (%s)" % [name, ("%s %s" % [word, n]) if word != "" else n]
	if bool(it.get("spent", false)):
		out = COPY.fill("hand.copy.spent", {"item": out}, "{item}, used")
	return out


static func monster_line(m: Dictionary) -> String:
	var line: String = COPY.fill("hand.copy.monster", {
		"name": str(m.get("name", "")).strip_edges(),
		"hp": int(m.get("hp", 0)),
		"attack": int(m.get("atk", 0)),
	}, "{name}: {hp} HP, {attack} Attack")
	if bool(m.get("facing", false)):
		line = COPY.fill("hand.copy.facing", {"line": line}, "{line} (facing me)")
	return line


static func compose(state: Dictionary) -> String:
	var out: PackedStringArray = []
	out.append(COPY.text("hand.copy.head", "Spinheritance. What would you do here?"))
	out.append(COPY.fill("hand.copy.me", {"hp": int(state.get("hp", 0)), "moves": int(state.get("moves", 0))}, "Me: {hp} HP, {moves} Moves"))
	out.append("")
	out.append(COPY.text("hand.copy.wheel", "On the wheel:"))
	var mons: Array = state.get("monsters", [])
	if mons.is_empty():
		out.append("  " + COPY.text("hand.copy.none", "Nothing"))
	for m in mons:
		if typeof(m) == TYPE_DICTIONARY:
			out.append("  " + monster_line(m))
	out.append("")
	out.append(COPY.text("hand.copy.hand", "In my hand:"))
	var items: Array = state.get("items", [])
	if items.is_empty():
		out.append("  " + COPY.text("hand.copy.none", "Nothing"))
	for it in items:
		if typeof(it) == TYPE_DICTIONARY:
			out.append("  " + item_line(it))
	out.append("")
	out.append(COPY.text("hand.copy.where", "nathan-elequin.itch.io/spinheritance-playtest"))
	return "\n".join(out)
