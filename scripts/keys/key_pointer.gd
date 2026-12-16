extends RefCounted
## Where the player is pointing. Normally the mouse. While Tab is stepping through things
## (scripts/keys/key_play.gd), it is the thing Tab is on, so every hover check in the game
## follows the keyboard without knowing about it.

const NONE := Vector2.INF
static var at: Vector2 = NONE


static func active() -> bool:
	return at.is_finite()


static func global(ci: CanvasItem) -> Vector2:
	return at if at.is_finite() else ci.get_global_mouse_position()


static func local(ci: CanvasItem) -> Vector2:
	return ci.get_global_transform().affine_inverse() * at if at.is_finite() else ci.get_local_mouse_position()
