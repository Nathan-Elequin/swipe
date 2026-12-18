extends SceneTree
## Nitrous Toxide Moves-badge poison droplet — headless layout + lifecycle checks.
## Run: godot --headless --path . --script res://scripts/dev/nitrous_drop_selftest.gd

const NITROUS_DROP := preload("res://scripts/fx/nitrous_drop.gd")
const MOVE_ARROW := preload("res://scripts/ui/move_arrow.gd")
const BOSS_WHEEL := preload("res://scripts/boss_wheel.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var code := 0
	code = maxi(code, await _check_source_locks())
	code = maxi(code, await _check_lifecycle_and_layout())
	if code != 0:
		print("nitrous_drop_selftest: FAIL")
		quit(code)
		return
	print("nitrous_drop_selftest: OK")
	quit(0)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return failed
	print("  FAIL ", name)
	return true


func _check_source_locks() -> int:
	var failed := false
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var drop_src := FileAccess.get_file_as_string("res://scripts/fx/nitrous_drop.gd")
	failed = _check(failed, "nitrous_drop.gd exists", drop_src != "") or failed
	failed = _check(
		failed,
		"enter wipe helper removed",
		main_src.find("func _maybe_speed_demon_enter") < 0
	) or failed
	failed = _check(
		failed,
		"spin wires droplet appear",
		main_src.find("await _nitrous_drop_appear") >= 0
	) or failed
	failed = _check(
		failed,
		"spin resolves droplet into poison",
		main_src.find("await nitrous_drop.resolve_to") >= 0
	) or failed
	failed = _check(
		failed,
		"no Enter wipe text left in the game code",
		## Card text lives only in the catalog now (checked just below), so the game code
		## must simply not carry the old Enter wording.
		main_src.find("When I Enter, lose all your") < 0
	) or failed
	failed = _check(
		failed,
		"droplet never writes Engine.time_scale",
		drop_src.find("Engine.time_scale =") < 0
	) or failed
	failed = _check(
		failed,
		"droplet reuses poison_badge_drip frames",
		drop_src.find("poison_badge_drip_f0.png") >= 0
	) or failed
	failed = _check(
		failed,
		"resolve tween_method has no trailing comma after lambda close",
		## Bad: comma alone on its own line after the lambda body. Good: trailing comma on the last statement.
		drop_src.find("\n\t\t,\n\t\t0.0") < 0
		and drop_src.find("scale = Vector2.ONE.lerp(Vector2(1.25, 1.25), t),") >= 0
	) or failed
	## Catalog ability matches.
	var cat_txt := FileAccess.get_file_as_string("res://data/catalog.json")
	failed = _check(
		failed,
		"catalog ability has no Enter Moves wipe",
		cat_txt.find("\"id\": \"speed_demon\"") >= 0
		and cat_txt.find("When I Enter, lose all your Moves.") < 0
		and cat_txt.find("On Spin, you and I both Gain Poison equal to your Moves, then you Gain 2 Moves.") >= 0
	) or failed
	return 1 if failed else 0


class HostStub extends Node:
	var wheel_view = null
	var btn_move_left = null
	var moves_left: int = 0
	var player_poison: int = 0
	var reduce_motion: bool = true
	var nitrous_drop = null


func _check_lifecycle_and_layout() -> int:
	var failed := false
	var host := HostStub.new()
	host.name = "NitrousDropSelftestHost"
	host.reduce_motion = true
	root.add_child(host)
	await process_frame
	await process_frame

	var wheel = BOSS_WHEEL.new()
	wheel.name = "WheelView"
	wheel.position = Vector2(520, 120)
	wheel.size = Vector2(640, 640)
	wheel.scale = Vector2.ONE
	wheel.slices = [
		{"kind": "monster", "card_id": "speed_demon", "hp": 7, "atk": 9, "name": "Speed Demon"},
	]
	host.add_child(wheel)
	host.wheel_view = wheel

	var arrow = MOVE_ARROW.new()
	arrow.name = "MoveLeft"
	arrow.pointing = -1
	arrow.position = Vector2(0, 0)
	arrow.size = Vector2(1680, 1040)
	host.add_child(arrow)
	host.btn_move_left = arrow
	## Place the Moves badge left of the wheel, matching fight layout intent.
	arrow.set_guide(Vector2(420, 440), 200.0, 2, true, 48.0, PI * 0.28, 0.35)
	arrow.visible = true

	var drop = NITROUS_DROP.new()
	host.add_child(drop)
	drop.setup(host)
	host.nitrous_drop = drop

	await process_frame
	await process_frame

	var wheel_before: Rect2 = wheel.get_global_rect()
	var wheel_pos_before: Vector2 = wheel.position
	var wheel_size_before: Vector2 = wheel.size
	var badge_c: Vector2 = arrow.count_global_pos()
	failed = _check(failed, "moves badge center is finite", badge_c.is_finite() and badge_c != Vector2.ZERO) or failed

	## Appear when Nitrous fires (after +2): pending amount = remaining Moves.
	host.moves_left = 2
	await drop.appear_below_moves(badge_c, host.moves_left, true)
	await process_frame
	await process_frame
	failed = _check(failed, "droplet appears after Nitrous", drop.is_active() and drop.visible) or failed
	failed = _check(failed, "number matches pending Moves→Poison", drop.pending_amount() == 2) or failed

	## Updates live as Moves are spent.
	host.moves_left = 1
	drop.set_amount(host.moves_left)
	await process_frame
	failed = _check(failed, "number updates when Moves change", drop.pending_amount() == 1) or failed

	## Layout: no overlap with Moves number rect or wheel; wheel unchanged.
	var moves_rect: Rect2 = arrow.count_global_rect()
	var drop_rect: Rect2 = drop.global_icon_rect()
	failed = _check(
		failed,
		"droplet does not overlap Moves number rect",
		not drop_rect.intersects(moves_rect)
	) or failed
	failed = _check(
		failed,
		"droplet does not overlap wheel rect",
		not drop_rect.intersects(wheel.get_global_rect())
	) or failed
	failed = _check(
		failed,
		"wheel rect unchanged after appear",
		wheel.get_global_rect() == wheel_before
		and wheel.position == wheel_pos_before
		and wheel.size == wheel_size_before
	) or failed

	## Resolve on next Spin poison apply → clear.
	await drop.resolve_to(wheel.hub_center_global() if wheel.has_method("hub_center_global") else Vector2(840, 440))
	await process_frame
	await process_frame
	failed = _check(failed, "clears after poison resolve", not drop.is_active() and not drop.visible) or failed
	failed = _check(
		failed,
		"wheel rect unchanged after resolve",
		wheel.get_global_rect() == wheel_before
		and wheel.position == wheel_pos_before
		and wheel.size == wheel_size_before
	) or failed

	## Reappear then combat-end clear.
	host.moves_left = 2
	await drop.appear_below_moves(badge_c, 2, true)
	await process_frame
	failed = _check(failed, "reappears for next threat", drop.is_active()) or failed
	drop.clear_immediate()
	await process_frame
	failed = _check(failed, "clears on combat end", not drop.is_active() and not drop.visible) or failed

	## Amount 0 fades out.
	host.moves_left = 2
	await drop.appear_below_moves(badge_c, 2, true)
	await drop.set_amount(0)
	await process_frame
	await process_frame
	failed = _check(failed, "fades when pending amount hits 0", not drop.is_active()) or failed

	drop.queue_free()
	arrow.queue_free()
	wheel.queue_free()
	host.queue_free()
	return 1 if failed else 0
