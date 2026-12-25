extends RefCounted
## The fight keys a player can change (Settings, Keys page). Pure: no scene needed.
## A key is named the way scripts/keys/key_play.gd names it: "SPACE", "LEFT", "Q".
## The sound-and-settings store (scripts/audio_fx.gd) saves the map and hands it to `use`.

const COPY := preload("res://scripts/player_copy.gd")

const ACTIONS := ["spin", "move_left", "move_right", "undo", "redo"]
## Wheel rotate defaults are letter keys A / D (Dec 24 audit screen 15 — not arrow glyphs).
const DEFAULTS := {"spin": "SPACE", "move_left": "A", "move_right": "D", "undo": "Z", "redo": "Y"}
## Keys that can be given to an action. Digits stay with the items; Tab, Enter, Esc and
## Shift keep their fixed jobs.
const NAMED := ["SPACE", "LEFT", "RIGHT", "UP", "DOWN"]

## The keys in use now. Empty means the defaults.
static var _map: Dictionary = {}
## True while the Keys page waits for a key, so no other screen acts on it.
static var listening: bool = false


static func allowed(key: String) -> bool:
	if key in NAMED:
		return true
	return key.length() == 1 and key >= "A" and key <= "Z"


## A full, valid map from whatever was saved. Anything odd falls back to the default, and
## two actions never share a key.
static func clean(saved) -> Dictionary:
	var out: Dictionary = DEFAULTS.duplicate()
	if typeof(saved) != TYPE_DICTIONARY:
		return out
	for a in ACTIONS:
		var k: String = str((saved as Dictionary).get(a, "")).to_upper()
		if allowed(k):
			out = with_key(out, a, k)
	return out


## `map` with `action` on `key`. If another action had that key, the two swap.
static func with_key(map: Dictionary, action: String, key: String) -> Dictionary:
	var out: Dictionary = map.duplicate()
	if not (action in ACTIONS) or not allowed(key):
		return out
	var old: String = str(out.get(action, DEFAULTS[action]))
	for a in ACTIONS:
		if a != action and str(out.get(a, DEFAULTS[a])) == key:
			out[a] = old
	out[action] = key
	return out


static func use(map: Dictionary) -> void:
	_map = clean(map)


static func current() -> Dictionary:
	return clean(_map)


static func is_default() -> bool:
	return current() == DEFAULTS


static func key(action: String) -> String:
	return str(_map.get(action, DEFAULTS.get(action, "")))


## The action on `key`, or "".
static func action_of(k: String) -> String:
	for a in ACTIONS:
		if key(a) == k:
			return a
	return ""


static func is_bound(k: String) -> bool:
	return action_of(k) != ""


## What a player reads for a key: "Space", "Left arrow", "Q".
static func label(k: String) -> String:
	match k:
		"SPACE":
			return COPY.text("keys.space", "Space")
		"LEFT":
			return COPY.text("keys.left", "Left arrow")
		"RIGHT":
			return COPY.text("keys.right", "Right arrow")
		"UP":
			return COPY.text("keys.up", "Up arrow")
		"DOWN":
			return COPY.text("keys.down", "Down arrow")
	return k


## What a player reads for an action: "Spin / End Combat".
static func action_label(action: String) -> String:
	var fallback := {"spin": "Spin / End Combat", "move_left": "Move left", "move_right": "Move right", "undo": "Undo", "redo": "Redo"}
	return COPY.text("settings.keys." + action, str(fallback.get(action, action)))
