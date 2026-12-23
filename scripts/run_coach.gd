extends RefCounted
## Nib's one-time coaching during a run. Pure rules: which hint is due, if any.
##
## Each hint is said once per save, and only to a player who is making the mistake it is
## about. Someone who already blocks, Moves, Undoes and hovers never sees any of them.
## main.gd keeps the facts and shows the line; this file only decides.

## Retired mid-run popups (Nathan's Wave 1 picks): the Block explainer ("no_block") and the
## two Move arrow explainers ("late_moves", "no_move"). The board already shows both, so
## they are gone from the list and never fire.
const HINTS: Array[String] = ["skip_basics", "hand_full", "late_chain", "late_boss", "no_hover", "no_undo"]

## Said in the rest room, not on the wheel, so kept apart from HINTS. Remove the id here
## to retire it; nothing else depends on it.
const REST_HINTS: Array[String] = ["big_choice"]

## Spins this session before each "you have never..." hint can fire.
const SPINS_NO_HOVER := 2
## SPINS_NO_BLOCK and SPINS_NO_MOVE were for the retired Block and Move hints.
const SPINS_NO_BLOCK := 3
const SPINS_NO_MOVE := 5
const SPINS_NO_UNDO := 6
## Spins to leave between two hints, so Nib never talks two fights running.
const GAP_SPINS := 2


## facts:
##   said: Dictionary      hint id -> true once said
##   tutorial_done: bool   finished the tutorial (skippers get the short version instead)
##   spins: int            Spins this session
##   last_hint_spin: int   `spins` when the last hint was said, -100 if none
##   hand, hand_limit: int
##   hovered, blocked, moved, undone: bool   ever done, on this save
##   holds_block: bool     holding at least one Block item right now
##   moves_left: int
##   needs_late: bool      did not finish the full tutorial (skipped it, or took the short one)
##   boss_on_wheel: bool
## Returns a hint id from HINTS, or "".
static func due(facts: Dictionary) -> String:
	var said: Dictionary = facts.get("said", {})
	var spins: int = int(facts.get("spins", 0))
	if not bool(facts.get("tutorial_done", false)) and not said.has("skip_basics"):
		return "skip_basics"
	if spins - int(facts.get("last_hint_spin", -100)) < GAP_SPINS:
		return ""
	if not said.has("hand_full") and int(facts.get("hand", 0)) >= int(facts.get("hand_limit", 10)):
		return "hand_full"
	## What the full tutorial teaches in its second half, said when it first matters.
	if bool(facts.get("needs_late", false)):
		if not said.has("late_chain") and spins >= 1:
			return "late_chain"
		if not said.has("late_boss") and bool(facts.get("boss_on_wheel", false)):
			return "late_boss"
	if not said.has("no_hover") and not bool(facts.get("hovered", false)) and spins >= SPINS_NO_HOVER:
		return "no_hover"
	if not said.has("no_undo") and not bool(facts.get("undone", false)) and spins >= SPINS_NO_UNDO:
		return "no_undo"
	return ""


## The first rest room of a real outing: what climbing home, going deeper and falling
## do to the items in hand. Once per save; never in Endless or the tutorial.
## facts: said: Dictionary (hint id -> true), endless: bool, in_tutorial: bool
static func rest_due(facts: Dictionary) -> String:
	if bool(facts.get("endless", false)) or bool(facts.get("in_tutorial", false)):
		return ""
	var said: Dictionary = facts.get("said", {})
	for hint in REST_HINTS:
		if not said.has(hint):
			return hint
	return ""


## Copy keys for a hint, in the order Nib says them.
static func keys(hint: String) -> Array[String]:
	if hint == "skip_basics":
		return ["nib.coach.skip_basics.1", "nib.coach.skip_basics.2", "nib.coach.skip_basics.3"]
	if hint == "big_choice":
		return ["nib.coach.big_choice", "nib.coach.big_choice.2"]
	if HINTS.has(hint) or REST_HINTS.has(hint):
		return ["nib.coach." + hint]
	return []


## What each line points at: "hand" (first item), "hotbar" (the whole item bar), "spin",
## "rules", "moves", "undo", "wheel" or "".
static func target(key: String) -> String:
	match key:
		"nib.coach.skip_basics.1":
			return "hand"
		"nib.coach.skip_basics.2":
			return "spin"
		"nib.coach.skip_basics.3":
			return "rules"
		"nib.coach.hand_full":
			return "hotbar"
		"nib.coach.no_hover", "nib.coach.late_chain", "nib.coach.late_boss":
			return "wheel"
		"nib.coach.no_undo":
			return "undo"
	return ""


static func fallback(key: String) -> String:
	match key:
		"nib.coach.skip_basics.1":
			return "Skipped my lesson? Fair enough. Short version: these are your items. Click one to use it on whoever you land on."
		"nib.coach.skip_basics.2":
			return "Spin, use what you like, then take the hit. A monster that has swung at you leaves."
		"nib.coach.skip_basics.3":
			return "Everything else is under this question mark."
		"nib.coach.hand_full":
			return "Ten items. That's a full hand. Take an eleventh and you'll have to throw one away."
		"nib.coach.late_chain":
			return "One more thing. The moment a monster is Defeated, the wheel Spins again by itself. Check who's left before you finish one off."
		"nib.coach.late_boss":
			return "Red background means Boss. Every Boss breaks a rule. Hover it and read before you go near."
		"nib.coach.no_hover":
			return "A tip, free of charge: hover a monster before you Spin. Every one of them has a trick."
		"nib.coach.no_undo":
			return "Used the wrong thing? Undo takes it back, right up until something is Defeated."
		"nib.coach.big_choice":
			return "Now we choose. The ladder goes home, and you keep everything you're holding."
		"nib.coach.big_choice.2":
			return "The portal goes deeper. Everything you're holding goes in the soup first. And if you fall down there, it's all gone."
	return ""


static func fallbacks(hint: String) -> Dictionary:
	var out := {}
	for k in keys(hint):
		out[k] = fallback(k)
	return out
