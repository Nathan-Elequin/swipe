extends RefCounted
class_name AwaitUtil
## Safe waits for Tweens that Undo / abort may kill mid-flight.
## Godot 4.7: Tween.kill() means `finished` never emits — raw `await tw.finished`
## hangs forever and can pin a core while more clicks allocate RAM.


## Await a tween until it finishes, is killed, or `max_frames` elapse.
## `host` must be a Node still in the tree (uses its SceneTree).
static func bound_tween(host: Node, tw: Tween, max_frames: int = 600) -> void:
	if host == null or not is_instance_valid(host):
		return
	if tw == null or not is_instance_valid(tw):
		return
	if not tw.is_valid() or not tw.is_running():
		return
	var done := {"v": false}
	tw.finished.connect(func() -> void: done["v"] = true, CONNECT_ONE_SHOT)
	var guard := 0
	while is_instance_valid(tw) and tw.is_valid() and tw.is_running() and not bool(done["v"]):
		# Host can be queue_freed while we wait (Undo, slay, scene swap).
		# Calling get_tree() on a freed Node pauses the debugger.
		if not is_instance_valid(host):
			break
		var tree := host.get_tree()
		if tree == null:
			break
		await tree.process_frame
		guard += 1
		if guard > max_frames:
			break
