extends RefCounted
class_name UndoWhy
## Why Undo has nothing to take back right now, in one short line under the button.
##
## Pure: main.gd gathers the facts, this picks the copy key (data/player-copy.json,
## `undo.why.*`), or "" when Undo can still take something back.
##
## facts:
##   inflight   bool  an item is part-way through (Undo cancels it)
##   stack      int   steps that can be undone
##   shroud     bool  a hidden enemy was just seen (Undo cannot put the veil back)
##   area_lock  bool  this area's rule switches Undo off
##   used       int   items used since the last Spin
##   spun       bool  the wheel has Spun in this dungeon (default true)

static func why(facts: Dictionary) -> String:
	if bool(facts.get("area_lock", false)):
		return "undo.why.area"
	if bool(facts.get("shroud", false)):
		return "undo.why.shroud"
	if bool(facts.get("inflight", false)) or int(facts.get("stack", 0)) > 0:
		return ""
	if int(facts.get("used", 0)) > 0:
		return "undo.why.locked"
	if not bool(facts.get("spun", true)):
		return "undo.why.none"
	return "undo.why.spin"
