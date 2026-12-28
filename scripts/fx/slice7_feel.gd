extends RefCounted
## Slice 7 feel helpers: dungeon-start focus, Will save glint, Full-Block hover preview.
## Pure rules + timing constants. No scene ownership. Callers respect Reduce Motion / game_speed.

const HOVER := preload("res://scripts/fx/hover_telegraph.gd")
const WILL_VALUE := preload("res://scripts/will_value.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const GAME_SPEED := preload("res://scripts/game_speed.gd")

## Wheel settle beat before opening-hand fan (seconds, game time).
const DUNGEON_FOCUS_S := 0.30
## Target pop lift on hover-focused seats (boss_wheel _lift units).
const TARGET_POP_LIFT := 0.42
## Non-target soften multiply while item hover focus is on.
const NON_TARGET_DIM := 0.58
## Warm wax-seal glint color (Will-eligible save cue).
const WILL_GLINT := Color(1.0, 0.86, 0.55, 0.55)
## Keep-for-rope shimmer tint.
const KEEP_SHIMMER := Color(1.0, 0.92, 0.72, 0.42)


## Wall-clock focus duration under Animation Speed (Reduce Motion → instant).
static func dungeon_focus_s(host: Node, game_speed: float = 1.0) -> float:
	if host != null and JuiceUi.reduce_motion_enabled(host):
		return 0.0
	var speed: float = GAME_SPEED.clean(game_speed)
	if speed <= 0.01:
		speed = 1.0
	return DUNGEON_FOCUS_S / speed


## True when this item would still pay first-time Will points if brought home unused.
static func will_save_eligible(rules: Dictionary, will: Dictionary, id: String, rank: int, used: bool = false) -> bool:
	return WILL_VALUE.pays_if_home(rules, will, id, rank, used)


## Rare = catalog tier / pack rank 3.
static func is_rare_rank(rank: int) -> bool:
	return rank >= 3


## Block hover would fully soak the facing Attack (same math as Minotaur telegraph).
static func full_block_preview(blk_now: int, block_gain: int, face_atk: int, pierce: bool = false) -> bool:
	return HOVER.block_would_be_full(blk_now, block_gain, face_atk, pierce)


## Seats that should pop under item hover: telegraph targets, else facing for attack/block.
static func hover_focus_seats(spec_seats: Array, facing: int, grants_block: bool, deals_attack: bool) -> Array:
	var out: Array = []
	for s in spec_seats:
		var i: int = int(s)
		if i >= 0 and not out.has(i):
			out.append(i)
	if out.is_empty() and facing >= 0 and (grants_block or deals_attack):
		out.append(facing)
	return out
