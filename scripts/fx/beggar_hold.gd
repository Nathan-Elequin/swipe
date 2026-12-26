extends RefCounted
## Beggar holding the item he stole: where the item sits in his hands, how big it is
## drawn, and which pose frames to use. Pure; the wheel seat (boss_wheel.gd) and the
## fight portrait (combat_stage.gd) both draw from this one table.
##
## Pixel's hand-off plugs in here:
##   1. Pose frames: save `beggar_wheel_hold_f0.png` .. `f3.png` (48x48, same canvas
##      and foot line as `beggar_wheel_idle_f*`) under `assets/dungeon/anim/wheel/`.
##      Nothing else to wire: until they exist the idle frames are used.
##   2. Hand anchors: edit HAND_ANCHORS below, one entry per pose frame.

## Wheel-entry key that carries the stolen item's whole dictionary.
const KEY := "beggar_stolen_item"

## Pose strip, `%s` = monster id, `%d` = frame. Missing frames fall back to idle.
const HOLD_FRAME_PATH := "res://assets/dungeon/anim/wheel/%s_wheel_hold_f%d.png"
const HOLD_FRAME_COUNT := 4

## Native sprite canvas the anchors are written against.
const SPRITE_PX := 48.0

## Per-frame hand anchor for f0..f3: where the CENTRE of the held item goes, as an
## (x, y) OFFSET IN SPRITE PIXELS FROM THE CENTRE of the 48x48 canvas (24, 24).
## +x is right and +y is down, in the PNG as drawn (the game mirrors it with the
## sprite). To use absolute canvas coordinates instead, subtract (24, 24).
## Default: centre-front of the body, and 1px up on f2 to ride the idle bob.
const HAND_ANCHORS: Array[Vector2] = [Vector2(0, 11), Vector2(0, 11), Vector2(0, 10), Vector2(0, 11)]

## Side of the held item's square, in sprite pixels (nearest-neighbour).
const HELD_PX := 15.0


## The item this wheel entry holds, or {} (not a Beggar, or empty-handed).
static func item_of(m: Variant) -> Dictionary:
	if typeof(m) != TYPE_DICTIONARY:
		return {}
	var it: Variant = (m as Dictionary).get(KEY, null)
	if typeof(it) != TYPE_DICTIONARY:
		return {}
	return it


static func holding(m: Variant) -> bool:
	return not item_of(m).is_empty()


## Table key for a monster's held-item pose strip in boss_wheel's frame table.
static func frames_key(card_id: String) -> String:
	return "%s#hold" % card_id


static func anchor(frame_i: int) -> Vector2:
	if HAND_ANCHORS.is_empty():
		return Vector2.ZERO
	return HAND_ANCHORS[posmod(frame_i, HAND_ANCHORS.size())]


## Hand anchor in absolute canvas pixels: (24, 24) + the frame's offset.
static func anchor_px(frame_i: int) -> Vector2:
	return Vector2(SPRITE_PX, SPRITE_PX) * 0.5 + anchor(frame_i)


## Where to draw the held item, given the rect the WHOLE 48x48 frame is drawn in.
## `flip_h` mirrors the anchor for callers that flip the sprite without a transform.
static func held_rect(frame_rect: Rect2, frame_i: int, flip_h: bool = false) -> Rect2:
	var k := Vector2(frame_rect.size.x / SPRITE_PX, frame_rect.size.y / SPRITE_PX)
	var at: Vector2 = anchor_px(frame_i)
	if flip_h:
		at.x = SPRITE_PX - at.x
	var side := Vector2(HELD_PX, HELD_PX) * k
	return Rect2(frame_rect.position + at * k - side * 0.5, side)
