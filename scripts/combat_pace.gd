extends RefCounted
## Per-dungeon familiarity for ability cut-ins, On-Spin chains, and impact beats.
## First occurrence in a dungeon: full clarity timing. Later repeats: snappy fast path.
## Pure RefCounted — no nodes. Respects callers for Reduce Motion / game_speed.

## Repeat path compresses duration to about half (plan: ~45–60%).
const REPEAT_DUR_SCALE := 0.52
## First-time On-Spin inter-source pause (seconds, game time).
const CHAIN_INTER_FIRST_S := 0.20
## Repeat On-Spin inter-source pause.
const CHAIN_INTER_REPEAT_S := 0.08
## First-time causal line travel / hold.
const CAUSAL_TRAVEL_FIRST_S := 0.22
const CAUSAL_HOLD_FIRST_S := 0.16
## Repeat causal line travel / hold.
const CAUSAL_TRAVEL_REPEAT_S := 0.10
const CAUSAL_HOLD_REPEAT_S := 0.06
## Domino-beat anticipation pulse on the source seat before each arc.
const ANTICIPATE_FIRST_S := 0.11
const ANTICIPATE_REPEAT_S := 0.045
## Subtle impact freeze (ms). Disabled under Reduce Motion by the caller.
const IMPACT_FREEZE_MS := 40.0
const IMPACT_FREEZE_MS_MIN := 30.0
const IMPACT_FREEZE_MS_MAX := 50.0
## Heavy hit: Attack at or above this counts as "heavy" for freeze.
const HEAVY_ATK := 6

var _ability_seen: Dictionary = {}
var _chain_seen: Dictionary = {}
var _chain_open: bool = false
var _chain_steps: PackedStringArray = PackedStringArray()
## When announce_slice records a step before its beam, `_log_begin_monster` skips
## the duplicate so two Fairweathers still append two steps.
var _chain_step_armed: bool = false


func reset() -> void:
	_ability_seen.clear()
	_chain_seen.clear()
	_chain_open = false
	_chain_steps = PackedStringArray()
	_chain_step_armed = false


## True when this ability id has already played once in the current dungeon.
func is_ability_familiar(id: String) -> bool:
	var key := str(id).strip_edges()
	return key != "" and bool(_ability_seen.get(key, false))


## Mark an ability as seen. Returns true when this was the first time in the dungeon.
func note_ability(id: String) -> bool:
	var key := str(id).strip_edges()
	if key == "":
		return true
	var first: bool = not bool(_ability_seen.get(key, false))
	_ability_seen[key] = true
	return first


## Duration scale for a slash / follow-up tied to this ability id.
func ability_dur_scale(id: String, base: float = 1.0) -> float:
	var ds: float = 1.0 if base <= 0.0 else base
	if is_ability_familiar(id):
		return ds * REPEAT_DUR_SCALE
	return ds


func begin_chain() -> void:
	_chain_open = true
	_chain_steps = PackedStringArray()
	_chain_step_armed = false


func is_chain_open() -> bool:
	return _chain_open


## Record one On-Spin / trigger step id for the open chain signature.
## `arm_for_log`: announce_slice primes the step before the beam so first/repeat
## timing is correct; `_log_begin_monster` then consumes the arm instead of appending again.
func chain_step(step_id: String, arm_for_log: bool = false) -> void:
	if not _chain_open:
		return
	var key := str(step_id).strip_edges()
	if key == "":
		return
	_chain_steps.append(key)
	_chain_step_armed = arm_for_log


## Used by `_log_begin_monster`: skip when announce_slice already armed this step.
func chain_step_from_log(step_id: String) -> void:
	if not _chain_open:
		return
	var key := str(step_id).strip_edges()
	if key == "":
		return
	if _chain_step_armed and not _chain_steps.is_empty() and _chain_steps[_chain_steps.size() - 1] == key:
		_chain_step_armed = false
		return
	_chain_step_armed = false
	_chain_steps.append(key)


func chain_signature() -> String:
	if _chain_steps.is_empty():
		return ""
	return "|".join(_chain_steps)


## Close the open chain and mark its signature. Returns true on first sight this dungeon.
func finish_chain() -> bool:
	var sig: String = chain_signature()
	_chain_open = false
	_chain_steps = PackedStringArray()
	_chain_step_armed = false
	if sig == "":
		return true
	var first: bool = not bool(_chain_seen.get(sig, false))
	_chain_seen[sig] = true
	return first


func is_chain_familiar(sig: String = "") -> bool:
	var key: String = sig if sig != "" else chain_signature()
	return key != "" and bool(_chain_seen.get(key, false))


## Peek whether the current open chain was already seen this dungeon.
## Matches the full signature or a prefix of a longer seen signature so the
## second Hydra→Fairweather stack goes snappy from the first inter-step pause.
func current_chain_familiar() -> bool:
	var sig: String = chain_signature()
	if sig == "":
		return false
	if bool(_chain_seen.get(sig, false)):
		return true
	var prefix: String = sig + "|"
	for seen in _chain_seen.keys():
		var s: String = str(seen)
		if s.begins_with(prefix) or s == sig:
			return true
	return false


func chain_dur_scale(base: float = 1.0) -> float:
	var ds: float = 1.0 if base <= 0.0 else base
	if current_chain_familiar():
		return ds * REPEAT_DUR_SCALE
	return ds


func inter_source_pause_s() -> float:
	if current_chain_familiar():
		return CHAIN_INTER_REPEAT_S
	return CHAIN_INTER_FIRST_S


func causal_travel_s() -> float:
	if current_chain_familiar():
		return CAUSAL_TRAVEL_REPEAT_S
	return CAUSAL_TRAVEL_FIRST_S


func causal_hold_s() -> float:
	if current_chain_familiar():
		return CAUSAL_HOLD_REPEAT_S
	return CAUSAL_HOLD_FIRST_S


## Brief source-seat anticipation before the arc. 0 under Reduce Motion (caller).
func anticipate_s() -> float:
	if current_chain_familiar():
		return ANTICIPATE_REPEAT_S
	return ANTICIPATE_FIRST_S


## Impact freeze length in seconds. 0 when Reduce Motion is on or kind is empty.
static func impact_freeze_s(kind: String, reduce_motion: bool) -> float:
	if reduce_motion:
		return 0.0
	var k := str(kind).strip_edges().to_lower()
	if k == "":
		return 0.0
	## Exact kill and full block sit at the high end of the 30–50 ms band.
	var ms: float = IMPACT_FREEZE_MS
	match k:
		"exact", "exact_kill", "full_block", "boss_blocked":
			ms = IMPACT_FREEZE_MS_MAX
		"heavy":
			ms = IMPACT_FREEZE_MS
		_:
			ms = IMPACT_FREEZE_MS_MIN
	return clampf(ms, IMPACT_FREEZE_MS_MIN, IMPACT_FREEZE_MS_MAX) / 1000.0


## Classify a monster swing for impact freeze. Empty = no freeze.
static func swing_impact_kind(attack: int, incoming: int, pierce: bool, block_before: int) -> String:
	## Full block: Attack was fully soaked (and there was Block to spend).
	if attack > 0 and not pierce and incoming == 0 and block_before > 0:
		return "full_block"
	if attack >= HEAVY_ATK:
		return "heavy"
	return ""


## Exact-kill helper for item resolves (HP before == damage dealt).
static func exact_kill_kind(hp_before: int, dmg: int) -> String:
	if hp_before > 0 and dmg > 0 and dmg == hp_before:
		return "exact_kill"
	return ""
