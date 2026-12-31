extends RefCounted
## Live-node casts for Matchup.
## Godot 4 errors if a previously-freed Object is passed as a typed Control/Node/Button,
## and `x is Control` also errors on a freed ref. Validity first, then type.

static func control(raw: Variant) -> Control:
	if raw == null or typeof(raw) != TYPE_OBJECT:
		return null
	if not is_instance_valid(raw):
		return null
	if raw is Control:
		return raw as Control
	return null


static func node(raw: Variant) -> Node:
	if raw == null or typeof(raw) != TYPE_OBJECT:
		return null
	if not is_instance_valid(raw):
		return null
	if raw is Node:
		return raw as Node
	return null


static func canvas_item(raw: Variant) -> CanvasItem:
	if raw == null or typeof(raw) != TYPE_OBJECT:
		return null
	if not is_instance_valid(raw):
		return null
	if raw is CanvasItem:
		return raw as CanvasItem
	return null


static func button(raw: Variant) -> Button:
	if raw == null or typeof(raw) != TYPE_OBJECT:
		return null
	if not is_instance_valid(raw):
		return null
	if raw is Button:
		return raw as Button
	return null


static func object(raw: Variant) -> Object:
	if raw == null or typeof(raw) != TYPE_OBJECT:
		return null
	if not is_instance_valid(raw):
		return null
	return raw as Object
