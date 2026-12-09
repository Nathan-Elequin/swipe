extends RefCounted
class_name AwaitUtil
## Safe waits for Tweens that Undo / abort may kill mid-flight.
## Godot 4.7: Tween.kill() means `finished` never emits — raw `await tw.finished`
## hangs forever and can pin a core while more clicks allocate RAM.


## Await a tween until it finishes, is killed, or `max_frames` elapse.
## `host` supplies a SceneTree. After each frame the host may already be
## freed (Undo, FX `queue_free`, scene change) — do not call methods on it.
static func bound_tween(host: Node, tw: Tween, max_frames: int = 600) -> void:
	if host == null or not is_instance_valid(host):
		return
	if tw == null or not is_instance_valid(tw):
		return
	if not tw.is_valid() or not tw.is_running():
		return
	var tree: SceneTree = host.get_tree()
	if tree == null:
		tree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var done := {"v": false}
	tw.finished.connect(func() -> void: done["v"] = true, CONNECT_ONE_SHOT)
	var guard := 0
	while (
		is_instance_valid(host)
		and is_instance_valid(tw)
		and tw.is_valid()
		and tw.is_running()
		and not bool(done["v"])
	):
		await tree.process_frame
		guard += 1
		if guard > max_frames:
			break
