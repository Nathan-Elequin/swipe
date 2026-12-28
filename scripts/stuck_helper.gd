extends RefCounted
## Slice 5: two-stage stuck help. Pure rules — no nodes, no randomness, no LLM.
##
## Stage 1 (idle pulse): after IDLE_PULSE_S with no input, gently pulse the primary
## valid action. Zero text.
## Stage 2 (opt-in lamp): after IDLE_HINT_S, a quiet Nib lamp appears. Clicking it
## shows one factual tactical observation from the live board. Never a forced popup.
##
## Help Level (persisted with audio settings):
##   "" / "auto" — Full while the tutorial is unfinished, Minimal after
##   "full" / "minimal" / "off" — player chose; Off suppresses both stages
## Minimal waits longer before each stage.
##
## main.gd gathers the snapshot, shows the pulse / lamp / line; this file only decides.

const COPY := preload("res://scripts/player_copy.gd")

const LEVELS: Array[String] = ["full", "minimal", "off"]
const LEVEL_AUTO := ""

## Full Help Level idle thresholds (seconds of no input).
const IDLE_PULSE_S := 15.0
const IDLE_HINT_S := 28.0
## Minimal stretches both waits so help shows less often.
const MINIMAL_SCALE := 1.75

## Scenario ids (stable for tests and review-reel captions).
const SC_FULL_BLOCK := "full_block"
const SC_LETHAL_MOVE := "lethal_move"
const SC_ONESHOT := "oneshot"
const SC_EVASIVE := "evasive"
const SC_FLEE_HEAL := "flee_heal"
const SC_REST := "rest"
const SC_CABIN_MAP := "cabin_map"

## Kind families used by the 1-step evaluator.
const BLOCK_KINDS := {
	"blk": true, "blk_keep": true, "blk_pain_mail": true, "blk_last": true,
	"blk_last_atk": true, "blk_neighbor": true, "blk_from_hp": true, "blk_min_hp": true,
	"blk_siphon": true, "blk_cycle": true, "blk_coin_keep": true, "flee_then_blk": true,
}
const HEAL_KINDS := {
	"heal": true, "heal_full": true, "heal_keep": true, "heal_kills": true,
	"heal_last_loss": true, "heal_both_draw": true, "heal_then_flee": true,
	"heal_poison": true, "heal_swap_keep": true, "lollipop": true,
}
const FLEE_KINDS := {
	"player_flee_keep": true, "heal_then_flee": true, "flee_then_blk": true,
	"blight_flight": true,
}
const FLEE_IDS := {"smoke_bomb": true, "energy_drink": true, "hammock": true, "flying_saucer": true}
const ATTACK_KINDS := {
	"atk": true, "atk_alt_24": true, "atk_neighbor": true, "atk_opposite": true,
	"atk_cleave": true, "atk_cleave_until": true, "atk_both_neighbors": true,
	"atk_exact_keep": true, "atk_next_spin_keep": true, "atk_empty": true,
	"atk_hp_loss": true, "atk_7_hp": true, "atk_discard": true, "atk_last": true,
	"atk_pick_n": true, "atk_move": true, "atk_wrecking": true, "atk_draw_on_defeat": true,
	"atk_zero": true, "chakram": true,
}
const DEFEAT_KINDS := {
	"defeat_hp": true, "defeat_atk": true, "defeat_lost_hp": true,
	"defeat_only_item": true, "defeat_double_hp": true, "defeat_spins": true,
}


static func clean_level(v: Variant) -> String:
	var s := str(v).strip_edges().to_lower()
	if s == "auto" or s == "default" or s == "unset":
		return LEVEL_AUTO
	if LEVELS.has(s):
		return s
	return LEVEL_AUTO


## Effective Help Level for this moment. Player choice wins; otherwise Full in the
## tutorial and Minimal after.
static func effective_level(saved: Variant, tutorial_done: bool) -> String:
	var chosen := clean_level(saved)
	if chosen != LEVEL_AUTO:
		return chosen
	return "minimal" if tutorial_done else "full"


static func next_level(saved: Variant) -> String:
	## Settings cycles Full → Minimal → Off → Full. First click from auto lands on Full.
	var cur := clean_level(saved)
	if cur == LEVEL_AUTO:
		return "full"
	var i: int = LEVELS.find(cur)
	if i < 0:
		return "full"
	return LEVELS[(i + 1) % LEVELS.size()]


static func level_label(level: String) -> String:
	match clean_level(level):
		"full":
			return COPY.text("settings.help_level.full", "Help: Full")
		"minimal":
			return COPY.text("settings.help_level.minimal", "Help: Minimal")
		"off":
			return COPY.text("settings.help_level.off", "Help: Off")
		_:
			## Auto: show the post-tutorial default so the row never says "Auto".
			return COPY.text("settings.help_level.minimal", "Help: Minimal")


## Seconds before stage 1 / stage 2 for this Help Level. Off → never.
static func thresholds(level: String) -> Dictionary:
	var lv := clean_level(level)
	if lv == "off":
		return {"pulse": INF, "hint": INF}
	var scale := 1.0 if lv == "full" else MINIMAL_SCALE
	return {"pulse": IDLE_PULSE_S * scale, "hint": IDLE_HINT_S * scale}


## Which stage is due at `idle_s`. "" / "pulse" / "lamp".
## Pulse fires once the pulse threshold is crossed; lamp once the hint threshold is.
static func due_stage(idle_s: float, level: String) -> String:
	var t: Dictionary = thresholds(level)
	if idle_s >= float(t.hint):
		return "lamp"
	if idle_s >= float(t.pulse):
		return "pulse"
	return ""


## Primary action to pulse (no text). "" when nothing valid.
## snap:
##   scene: fight|rest|cabin|map
##   phase: ready|fighting|…
##   await_first_spin: bool
##   moves_left: int
##   animating / in_tutorial: bool  (suppress)
##   hand: Array of item rows (see hint())
##   facing / incoming: for lethal Move preference
static func primary_action(snap: Dictionary) -> String:
	if bool(snap.get("in_tutorial", false)) or bool(snap.get("animating", false)):
		return ""
	if clean_level(snap.get("help_level", "full")) == "off":
		return ""
	var scene := str(snap.get("scene", ""))
	if scene == "cabin" or scene == "map":
		return "map"
	if scene == "rest":
		return "rope"
	if scene != "fight":
		return ""
	var phase := str(snap.get("phase", ""))
	if bool(snap.get("await_first_spin", false)) and phase == "ready":
		return "spin"
	if phase != "fighting" and phase != "ready":
		return ""
	## Prefer Move when Take is lethal and Moves remain (and Move has not been taught).
	if _lethal_now(snap) and int(snap.get("moves_left", 0)) > 0 and not bool(snap.get("moved", false)):
		return "move"
	var item_id := _best_playable_item_id(snap)
	if item_id != "":
		return "item:" + item_id
	if int(snap.get("moves_left", 0)) > 0:
		return "move"
	if phase == "ready":
		return "spin"
	return ""


## One factual hint for the live board, or {}.
## Returns {id, text, target} when a scenario is true right now.
##
## snap fields used by scenarios:
##   scene, help_level, in_tutorial, animating
##   hp, blk, moves_left
##   blocked, moved, undone, hovered  (ever done successfully on this save)
##   facing: {id, name, hp, atk, immune_attacks, alive}
##   incoming: int  (Take damage after current Block; 0 when not facing)
##   hand: [{id, name, kind, n, playable, card_color}]
static func hint(snap: Dictionary) -> Dictionary:
	if bool(snap.get("in_tutorial", false)) or bool(snap.get("animating", false)):
		return {}
	if clean_level(snap.get("help_level", "full")) == "off":
		return {}
	var scene := str(snap.get("scene", ""))
	if scene == "rest":
		return _hint_rest()
	if scene == "cabin" or scene == "map":
		return _hint_cabin_map()
	if scene != "fight":
		return {}
	## Priority: survival and exact board truths first.
	var h: Dictionary = _hint_full_block(snap)
	if not h.is_empty():
		return h
	h = _hint_lethal_move(snap)
	if not h.is_empty():
		return h
	h = _hint_oneshot(snap)
	if not h.is_empty():
		return h
	h = _hint_evasive(snap)
	if not h.is_empty():
		return h
	h = _hint_flee_heal(snap)
	if not h.is_empty():
		return h
	return {}


static func lamp_prompt() -> String:
	return COPY.text("stuck.lamp.prompt", "Need a hint?")


## --- scenarios ---

static func _hint_full_block(snap: Dictionary) -> Dictionary:
	## Adaptive: once the player has Blocked successfully, stop teaching Block.
	if bool(snap.get("blocked", false)):
		return {}
	var face: Dictionary = snap.get("facing", {})
	if not _facing_alive(face):
		return {}
	var incoming: int = _incoming(snap)
	if incoming <= 0:
		return {}
	var it: Dictionary = _best_full_block_item(snap, incoming)
	if it.is_empty():
		return {}
	var mon: String = str(face.get("name", "Monster"))
	var item_name: String = str(it.get("name", "Block item"))
	var text := COPY.text(
		"stuck.hint.full_block",
		"Your {item} blocks all incoming damage — that Defeats {monster}!"
	).replace("{item}", item_name).replace("{monster}", mon)
	return {"id": SC_FULL_BLOCK, "text": text, "target": "item:" + str(it.get("id", ""))}


static func _hint_lethal_move(snap: Dictionary) -> Dictionary:
	if bool(snap.get("moved", false)):
		return {}
	if not _lethal_now(snap):
		return {}
	var moves: int = int(snap.get("moves_left", 0))
	if moves <= 0:
		return {}
	var text := COPY.text(
		"stuck.hint.lethal_move",
		"Taking this hit is lethal, and you have {n} Move left to rotate away."
	).replace("{n}", str(moves))
	## Grammar: 1 Move left / N Moves left — keep the approved sentence shape for N,
	## and only soft-fix the singular so it stays readable.
	if moves == 1:
		text = COPY.text(
			"stuck.hint.lethal_move_one",
			"Taking this hit is lethal, and you have 1 Move left to rotate away."
		)
	return {"id": SC_LETHAL_MOVE, "text": text, "target": "move"}


static func _hint_oneshot(snap: Dictionary) -> Dictionary:
	var face: Dictionary = snap.get("facing", {})
	if not _facing_alive(face):
		return {}
	if bool(face.get("immune_attacks", false)):
		## One-shot Attack items cannot land; Defeat-style oneshots still can.
		pass
	var it: Dictionary = _best_oneshot_item(snap, face)
	if it.is_empty():
		return {}
	var text := COPY.text(
		"stuck.hint.oneshot",
		"{item} defeats {monster} right now before it can strike."
	).replace("{item}", str(it.get("name", "Item"))).replace("{monster}", str(face.get("name", "Monster")))
	return {"id": SC_ONESHOT, "text": text, "target": "item:" + str(it.get("id", ""))}


static func _hint_evasive(snap: Dictionary) -> Dictionary:
	var face: Dictionary = snap.get("facing", {})
	if not _facing_alive(face) or not bool(face.get("immune_attacks", false)):
		return {}
	## Only when the hand still leans on Attacks (or has nothing better).
	if not _hand_leans_attack(snap):
		return {}
	var text := COPY.text(
		"stuck.hint.evasive",
		"{monster} ignores Attacks — check items that Defeat or Block instead."
	).replace("{monster}", str(face.get("name", "Monster")))
	return {"id": SC_EVASIVE, "text": text, "target": "hand"}


static func _hint_flee_heal(snap: Dictionary) -> Dictionary:
	var hp: int = int(snap.get("hp", 0))
	if hp <= 0:
		return {}
	## Low enough that staying hurts: at or below half, or Take would kill.
	var hp_max: int = maxi(1, int(snap.get("hp_max", 10)))
	var low: bool = hp <= int(ceil(float(hp_max) * 0.5)) or _lethal_now(snap)
	if not low:
		return {}
	var it: Dictionary = _best_flee_or_heal(snap)
	if it.is_empty():
		return {}
	var text := COPY.text(
		"stuck.hint.flee_heal",
		"You're at {hp} HP — {item} keeps you alive here."
	).replace("{hp}", str(hp)).replace("{item}", str(it.get("name", "Heal item")))
	return {"id": SC_FLEE_HEAL, "text": text, "target": "item:" + str(it.get("id", ""))}


static func _hint_rest() -> Dictionary:
	return {
		"id": SC_REST,
		"text": COPY.text(
			"stuck.hint.rest",
			"Climb the rope to keep your items for Grandpa's Will, or enter the portal to go deeper."
		),
		"target": "rope",
	}


static func _hint_cabin_map() -> Dictionary:
	return {
		"id": SC_CABIN_MAP,
		"text": COPY.text(
			"stuck.hint.cabin_map",
			"Click the map on the wall to start your next delve."
		),
		"target": "map",
	}


## --- board math ---

static func _facing_alive(face: Dictionary) -> bool:
	if face.is_empty():
		return false
	if not bool(face.get("alive", true)):
		return false
	return int(face.get("hp", 0)) > 0


static func _incoming(snap: Dictionary) -> int:
	if snap.has("incoming"):
		return maxi(0, int(snap.get("incoming", 0)))
	var face: Dictionary = snap.get("facing", {})
	if not _facing_alive(face):
		return 0
	return maxi(0, int(face.get("atk", 0)) - int(snap.get("blk", 0)))


static func _lethal_now(snap: Dictionary) -> bool:
	var incoming: int = _incoming(snap)
	var hp: int = int(snap.get("hp", 0))
	return incoming > 0 and hp > 0 and incoming >= hp


static func _playable_hand(snap: Dictionary) -> Array:
	var out: Array = []
	for raw in snap.get("hand", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var it: Dictionary = raw
		if not bool(it.get("playable", true)):
			continue
		if str(it.get("id", "")).strip_edges() == "":
			continue
		out.append(it)
	return out


static func _item_block_n(it: Dictionary, snap: Dictionary) -> int:
	var kind := str(it.get("kind", ""))
	if not BLOCK_KINDS.has(kind) and str(it.get("card_color", "")) != "blk":
		return 0
	## Flat Block numbers we can prove without simulating the whole fight.
	if kind in ["blk", "blk_keep", "blk_pain_mail"]:
		return maxi(0, int(it.get("n", 0)))
	if kind == "flee_then_blk":
		return maxi(0, int(it.get("n", 0)))
	## Neighbor / formula Block: only count when the snapshot already resolved it.
	if it.has("block_gain"):
		return maxi(0, int(it.get("block_gain", 0)))
	## Unknown formula — not a proven full-block.
	if kind != "" and not BLOCK_KINDS.has(kind) and str(it.get("card_color", "")) == "blk":
		## card_color blk without a known flat n: use n when present.
		return maxi(0, int(it.get("n", 0)))
	return maxi(0, int(it.get("n", 0))) if BLOCK_KINDS.has(kind) else 0


static func _best_full_block_item(snap: Dictionary, incoming: int) -> Dictionary:
	var best: Dictionary = {}
	var best_n := -1
	for it in _playable_hand(snap):
		var n: int = _item_block_n(it, snap)
		if n <= 0 or n < incoming:
			continue
		## Prefer the smallest Block that still covers (least overkill).
		if best.is_empty() or n < best_n:
			best = it
			best_n = n
	return best


static func _oneshot_defeats(it: Dictionary, face: Dictionary, snap: Dictionary) -> bool:
	if not bool(it.get("playable", true)):
		return false
	var kind := str(it.get("kind", ""))
	var id := str(it.get("id", ""))
	var mhp: int = int(face.get("hp", 0))
	var matk: int = int(face.get("atk", 0))
	var immune: bool = bool(face.get("immune_attacks", false))
	## Flat Attack that kills now.
	if ATTACK_KINDS.has(kind) or kind == "":
		var n: int = int(it.get("n", 0))
		if kind == "atk_alt_24":
			n = int(it.get("n", 2))
		if n <= 0 and it.has("atk"):
			n = int(it.get("atk", 0))
		if n > 0 and n >= mhp and not immune:
			return true
	## Defeat-if conditions that are true right now.
	if kind == "defeat_hp":
		return mhp < int(snap.get("hp", 0))
	if kind == "defeat_atk":
		## Sledgehammer: Defeat an enemy with 6 or more Attack.
		var need: int = int(it.get("n", 6))
		if need <= 0:
			need = 6
		return matk >= need
	if kind == "defeat_lost_hp":
		var lost: int = int(snap.get("hp_lost", 0))
		return mhp > 0 and mhp < lost
	if kind == "defeat_only_item":
		return _playable_hand(snap).size() == 1
	if kind == "defeat_double_hp":
		## Measuring Tape: Defeat when Monster HP is an even double of something — only
		## when the snapshot marks it true.
		return bool(it.get("defeats_now", false))
	if kind == "defeat_spins":
		return int(it.get("n", 0)) > 0 and int(it.get("n", 0)) == mhp
	if DEFEAT_KINDS.has(kind) and bool(it.get("defeats_now", false)):
		return true
	## Sai / dagger-style without kind in tests: n covers hp.
	if id != "" and int(it.get("n", 0)) >= mhp and not immune and not BLOCK_KINDS.has(kind) and not HEAL_KINDS.has(kind):
		if ATTACK_KINDS.has(kind) or str(it.get("card_color", "")) == "atk":
			return true
	return false


static func _best_oneshot_item(snap: Dictionary, face: Dictionary) -> Dictionary:
	for it in _playable_hand(snap):
		if _oneshot_defeats(it, face, snap):
			return it
	return {}


static func _hand_leans_attack(snap: Dictionary) -> bool:
	var attacks := 0
	var other := 0
	for it in _playable_hand(snap):
		var kind := str(it.get("kind", ""))
		if ATTACK_KINDS.has(kind) or str(it.get("card_color", "")) == "atk":
			attacks += 1
		elif BLOCK_KINDS.has(kind) or DEFEAT_KINDS.has(kind) or HEAL_KINDS.has(kind) or FLEE_KINDS.has(kind) or FLEE_IDS.has(str(it.get("id", ""))):
			other += 1
		else:
			other += 1
	## Leans Attack when there is at least one Attack and no clear Defeat/Block/Flee/Heal.
	if attacks <= 0:
		return true
	return other <= 0


static func _best_flee_or_heal(snap: Dictionary) -> Dictionary:
	## Prefer Flee when Take is lethal; otherwise prefer Heal.
	var lethal: bool = _lethal_now(snap)
	var heal: Dictionary = {}
	var flee: Dictionary = {}
	for it in _playable_hand(snap):
		var kind := str(it.get("kind", ""))
		var id := str(it.get("id", ""))
		if FLEE_KINDS.has(kind) or FLEE_IDS.has(id):
			if flee.is_empty():
				flee = it
		elif HEAL_KINDS.has(kind) or str(it.get("card_color", "")) == "heal":
			if heal.is_empty():
				heal = it
	if lethal and not flee.is_empty():
		return flee
	if not heal.is_empty():
		return heal
	return flee


static func _best_playable_item_id(snap: Dictionary) -> String:
	## Pulse prefers a helpful item: full-block, oneshot, flee/heal, else first playable.
	var face: Dictionary = snap.get("facing", {})
	var incoming: int = _incoming(snap)
	if incoming > 0:
		var blk_it: Dictionary = _best_full_block_item(snap, incoming)
		if not blk_it.is_empty() and not bool(snap.get("blocked", false)):
			return str(blk_it.get("id", ""))
	if _facing_alive(face):
		var one: Dictionary = _best_oneshot_item(snap, face)
		if not one.is_empty():
			return str(one.get("id", ""))
	var life: Dictionary = _best_flee_or_heal(snap)
	if not life.is_empty():
		return str(life.get("id", ""))
	var hand: Array = _playable_hand(snap)
	if not hand.is_empty():
		return str(hand[0].get("id", ""))
	return ""
