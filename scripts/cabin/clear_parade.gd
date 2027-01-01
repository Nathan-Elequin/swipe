extends Node
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const BossWheel := preload("res://scripts/boss_wheel.gd")
const HeldMap := preload("res://scripts/cabin/held_map.gd")
## Dungeon-clear resolve v5: Victory seal Flow flip/slam → proud → jump → wipe → Rope Exit.
## Heavy wood collapse is kept in boss_wheel for reference but not driven on this path.
## sprout_victory faces right and is never mirrored. No player-facing text on the seal.
## No VICTORY_MARKS dance loop — one proud still, then crouch→jump.
## Seal face is its own node (emblem not baked into the wood atlas).

## Gear sheets stay 96 native; hub Sprout is 64 native drawn at hub_sprout_draw_px().
const GEAR_NATIVE := 96.0
## Was hard-coded 1.5 (96px) from the pre–Wave-2 hub. Gameplay hub is ~137px
## (HUB_SPROUT_SCALE 2.145 → hub_sprout_draw_px()). Keep Sprout that size for the
## whole seal / proud / jump — do not pop back to the old 96px overlay.
## Match Rope Exit / hub draw scale so the fall-in handoff does not shrink Sprout.
const SCALE_ROPE := BossWheel.HUB_SPROUT_SCALE

## Relative beats after the seal outro ends (~4.0s).
const T_CHROME_END := 0.20
const POST_PROUD := 0.0
const POST_CROUCH := 0.35
const POST_CROUCH_END := 0.48
const POST_JUMP_UP := 0.62
const POST_FALL_OFF := 1.05
const POST_WIPE := 0.75
const POST_SWAP := 1.10
const POST_WIPE_END := 1.45
const POST_LAND := 1.55
const POST_DONE := 1.70

## Seal beat is fixed ~4.0s (Flow flip + twist + rise + slam + glint).
var T_FOLD_END := 4.0
var T_AURA_START := 3.85
var T_AURA_END := 4.10
var T_AURA_PEAK := 3.975
## Proud starts at seal impact (VICTORY_SEAL_GRIND_START).
var T_PROUD_START := 2.583
var T_CROUCH_START := 4.35
var T_CROUCH_END := 4.48
var T_JUMP_UP_END := 4.62
var T_FALL_OFF_END := 5.05
var T_WIPE_START := 4.75
var T_SWAP := 5.10
var T_WIPE_END := 5.45
var T_LAND := 5.55
var T_DONE := 5.70
var TOTAL := 5.70

## Most "proud/confident" still among sprout_victory_f0..f3 (arms up).
const PROUD_FRAME := 2

## When >= 0, run() advances to that t and holds (deterministic Repot shots).
var freeze_at: float = -1.0

var _layer: CanvasLayer
var _lock: Control
var _hero: Sprite2D
var _gear: Array = []
var _wipe: ColorRect
var _wipe_mat: ShaderMaterial
var _aura: Sprite2D
var _punch_rig: Node2D
var _gold_flash: ColorRect
var _embers: CPUParticles2D
var _clear_burst_fired := false
var _wheel
var _art
var _on_swap: Callable = Callable()
var _swapped := false
var _sfx_fired := false
var _chrome_nodes: Array = []
var _feet0 := Vector2.ZERO
var _hub_x := 0.0
var _vh := 1040.0
var _land_tl := Vector2.ZERO
var _v_exit := 0.0
var _g_fall := 0.0
var _victory: Array = []
var _gear_victory: Array = []
var _rope_exit = null
## Drawn hub scale for 64px Sprout frames (matches boss_wheel.hub_sprout_draw_px()).
var _scale_hub: float = 2.140625
## Endless: fold + arms-up, then stop. No crouch, jump, wipe, or Rope Exit.
var in_place: bool = false
var _collapse_kills: Array[int] = []
var _crack_sfx_fired: Dictionary = {}
var _drop_sfx_fired: Dictionary = {}
var _weighty_shake_fired := false


## Exact gameplay hub Sprout scale (texture px → on-screen px).
static func hub_sprout_scale() -> float:
	return BossWheel.hub_sprout_draw_px() / BossWheel.HUB_SPROUT_NATIVE


## On-screen size of hub Sprout during core gameplay (and this overlay while on hub).
static func hub_sprout_draw_px() -> float:
	return BossWheel.hub_sprout_draw_px()


func set_collapse_kills(kills: Array) -> void:
	_collapse_kills.clear()
	for raw in kills:
		_collapse_kills.append(int(raw))


func _retarget_timings(seal_s: float) -> void:
	T_FOLD_END = seal_s
	## Proud starts at seal impact, not after the seal is gone.
	T_PROUD_START = minf(BossWheel.VICTORY_SEAL_GRIND_START, seal_s)
	T_CROUCH_START = seal_s + POST_CROUCH
	T_CROUCH_END = seal_s + POST_CROUCH_END
	T_JUMP_UP_END = seal_s + POST_JUMP_UP
	T_FALL_OFF_END = seal_s + POST_FALL_OFF
	T_WIPE_START = seal_s + POST_WIPE
	T_SWAP = seal_s + POST_SWAP
	T_WIPE_END = seal_s + POST_WIPE_END
	T_LAND = seal_s + POST_LAND
	T_DONE = seal_s + POST_DONE
	TOTAL = T_DONE
	T_AURA_START = seal_s - 0.15
	T_AURA_END = seal_s + 0.10
	T_AURA_PEAK = (T_AURA_START + T_AURA_END) * 0.5


func run(wheel, art, on_swap: Callable = Callable(), hold_in_place: bool = false) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	in_place = hold_in_place
	_wheel = wheel
	_art = art
	_on_swap = on_swap
	_swapped = false
	_sfx_fired = false
	_crack_sfx_fired.clear()
	_drop_sfx_fired.clear()
	_weighty_shake_fired = false
	## Fixed seal beat (~4.0s Flow outro). Kill count no longer stretches a wood collapse.
	var seal_s: float = BossWheel.VICTORY_SEAL_DURATION
	_retarget_timings(seal_s)
	var t0 := Time.get_ticks_msec()
	_layer = CanvasLayer.new()
	_layer.layer = 40
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)
	## Full-rect click blocker (L4). Pattern matches NestInputLock.
	_lock = Control.new()
	_lock.name = "ResolveInputLock"
	_lock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	_lock.z_index = 2
	_layer.add_child(_lock)
	_lock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vp := get_viewport()
	if vp != null:
		_vh = vp.get_visible_rect().size.y
		_lock.size = vp.get_visible_rect().size
	var hub := Vector2(548, 300)
	if wheel != null and wheel.has_method("rim_global"):
		hub = wheel.rim_global()
	## Wheel must NOT move or resize before the exit starts. fold stays 0.
	if wheel != null:
		wheel.collapse = 0.0
		if wheel.has_method("clear_slay"):
			wheel.clear_slay()
		wheel.fold = 0.0
		wheel.hub_flip = false
		wheel.queue_redraw()
		## Prefer pre-vacate wood-only atlas as the flip's front face.
		var have_atlas: bool = wheel.has_method("has_wood_atlas") and wheel.has_wood_atlas()
		if (not have_atlas) and wheel.has_method("capture_live_wood_atlas"):
			await wheel.capture_live_wood_atlas()
		## Show the victory seal face (own node). Wood collapse is not configured.
		if wheel.has_method("show_victory_seal"):
			var plate: Texture2D = _seal_plate_for_host()
			var seeds: Array = _seed_ids_for_host()
			wheel.show_victory_seal(plate, seeds)
			_retarget_timings(seal_s)
	## Match hub Sprout rect exactly (size + top-left) so handoff does not pop smaller.
	_scale_hub = hub_sprout_scale()
	if wheel != null and wheel.has_method("hub_sprout_rect_local"):
		var sprout_r: Rect2 = wheel.hub_sprout_rect_local()
		_feet0 = wheel.get_global_transform() * sprout_r.position
	else:
		var sz: float = hub_sprout_draw_px()
		_feet0 = (hub + Vector2(-sz * 0.5, -sz * 0.5)).round()
	_hub_x = _feet0.x
	_victory = _sprout_victory(art)
	_gear_victory = _gear_sets(art, wheel, "victory")
	_hero = _make_hero(_first(_victory), _feet0, 4)
	_pin_gear(_feet0, _gear_victory)
	## Overlay owns Sprout now — hide the wheel hub copy (no gap: hero already exists).
	if wheel != null and is_instance_valid(wheel):
		wheel.hub_sprout_on = false
		wheel.hub_parade_hide = true
		wheel.queue_redraw()
	_build_wipe()
	_build_aura(hub)
	_build_clear_burst_fx(hub)
	_rope_exit = _find_rope()
	_cache_chrome()
	## Precompute fall gravity so y hits vh+16 at T_FALL_OFF_END.
	var fall_dt: float = T_FALL_OFF_END - T_JUMP_UP_END
	var y_up: float = _feet0.y - 40.0
	var y_off: float = _vh + 16.0
	## y = y_up + 0.5*g*t^2  →  g = 2*(y_off - y_up) / t^2
	if fall_dt > 0.001:
		_g_fall = 2.0 * (y_off - y_up) / (fall_dt * fall_dt)
	else:
		_g_fall = 4000.0
	_v_exit = _g_fall * fall_dt
	var hold_at := freeze_at
	var end_t := TOTAL - 0.001
	if in_place:
		end_t = T_CROUCH_START - 0.02
	if hold_at >= 0.0:
		end_t = hold_at
	var t := 0.0
	while t < end_t:
		t = float(Time.get_ticks_msec() - t0) / 1000.0
		if t >= end_t:
			t = end_t
		_pose(t)
		if not _clear_burst_fired and t >= T_AURA_PEAK:
			_clear_burst_fired = true
			_fire_clear_burst()
		if hold_at >= 0.0 and t + 0.02 >= hold_at:
			## Keep re-posing while held so a caller _refresh / spin pulse cannot
			## undo fold or restore Spin during a multi-minute Repot freeze.
			var hold_left := 3600.0
			while hold_left > 0.0:
				_pose(hold_at)
				await _wait(0.05)
				hold_left -= 0.05
			break
		await _wait(0.02)
	if hold_at < 0.0:
		## Ensure final pose + swap landed.
		if in_place:
			_pose(T_CROUCH_START - 0.02)
		else:
			_pose(TOTAL)
		var left := end_t - float(Time.get_ticks_msec() - t0) / 1000.0
		if left > 0.02:
			await _wait(left)
		_teardown()
	## freeze_at holds leave the layer up for Repot shots (same as v1).


func _pose(t: float) -> void:
	if not is_instance_valid(_layer):
		return
	## A2 SFX at seal start — soft A bed at authored level (Reel 2026-11-04).
	if t >= 0.0 and not _sfx_fired:
		_sfx_fired = true
		_play_sting_clear()
	## Victory seal timeline 0→T_FOLD_END. Wheel fold stays 0 (no wood collapse / no resize).
	if _wheel != null and is_instance_valid(_wheel):
		_wheel.fold = 0.0
		if _wheel.has_method("set_victory_seal_t"):
			if t < T_FOLD_END:
				_wheel.set_victory_seal_t(t)
			elif _wheel.has_method("hide_victory_seal") and t >= T_FOLD_END and not _swapped:
				## Seal finished grinding — hide once; Sprout proud continues.
				if _wheel.has_method("has_victory_seal") and _wheel.has_victory_seal():
					_wheel.hide_victory_seal()
					if _wheel.has_method("clear_wood_atlas_hold"):
						_wheel.clear_wood_atlas_hold()
		## Screen shake at seal impact (7 px, 0.38 s) — mostly vertical punch.
		if t >= T_PROUD_START and not _weighty_shake_fired:
			_weighty_shake_fired = true
			if _punch_rig != null and is_instance_valid(_punch_rig):
				JuiceUi.camera_punch(self, _punch_rig, 7.0, 0.38)
	## A1 chrome fade — also force-hide so main's spin pulse / _sync_buttons
	## cannot restore Spin (phase stays ready until the swap).
	_apply_chrome_fade(t)
	## Aura bloom late fold / early proud (0.95–1.20).
	if _aura != null and is_instance_valid(_aura):
		if t < T_AURA_START or t > T_AURA_END:
			_aura.visible = false
		else:
			_aura.visible = true
			var u: float = (t - T_AURA_START) / (T_AURA_END - T_AURA_START)
			## OUT_BACK pop then linear fade.
			var pop: float = clampf(u / 0.35, 0.0, 1.0)
			var back: float = 1.0 + 0.4 * pop * (1.0 - pop) * 4.0
			var fade: float = 1.0 - clampf((u - 0.35) / 0.65, 0.0, 1.0)
			_aura.scale = Vector2.ONE * lerpf(0.4, 1.35, pop) * back
			_aura.modulate = Color(1, 1, 1, fade)
	## Wipe: cover 1.85→2.20 ease-out, uncover 2.20→2.55 linear.
	if _wipe_mat != null:
		var wp := 0.0
		if t >= T_WIPE_START and t < T_SWAP:
			var cu: float = clampf((t - T_WIPE_START) / (T_SWAP - T_WIPE_START), 0.0, 1.0)
			## Ease-out quad: at freeze_at 1.95 (~0.29 of cover) progress ≈ 0.49 — lower half.
			wp = 1.0 - (1.0 - cu) * (1.0 - cu)
		elif t >= T_SWAP:
			var uu: float = clampf((t - T_SWAP) / (T_WIPE_END - T_SWAP), 0.0, 1.0)
			wp = 1.0 + uu
		_wipe_mat.set_shader_parameter("progress", wp)
		if _wipe != null:
			_wipe.visible = t >= T_WIPE_START and wp > 0.001 and wp < 1.999
	## D2 swap at 2.20 — same frame, once.
	if t >= T_SWAP:
		_do_swap(t)
	## Hero pose.
	if _hero == null or not is_instance_valid(_hero):
		return
	_hero.flip_h = false
	_hero.visible = true
	var pos := _feet0
	var sc := Vector2(_scale_hub, _scale_hub)
	var frame_i := 0
	if t < T_PROUD_START:
		## A0 handoff — f0 on hub spot through the fold.
		frame_i = 0
		pos = _feet0
		sc = Vector2(_scale_hub, _scale_hub)
	elif t < T_CROUCH_START:
		## B proud hold — one still, no dance loop.
		frame_i = _proud_frame()
		pos = _feet0
		sc = Vector2(_scale_hub, _scale_hub)
	elif t < T_CROUCH_END:
		## C1 crouch squash on f0.
		frame_i = 0
		var u: float = (t - T_CROUCH_START) / (T_CROUCH_END - T_CROUCH_START)
		u = 1.0 - (1.0 - u) * (1.0 - u)  # OUT_QUAD
		var sy: float = lerpf(1.0, 0.86, u)
		var sx: float = lerpf(1.0, 1.08, u)
		sc = Vector2(_scale_hub * sx, _scale_hub * sy)
		pos = _feet_pivot(_feet0, sc)
	elif t < T_JUMP_UP_END:
		## C2 jump up −40 px, f2 stretch.
		frame_i = mini(2, _victory.size() - 1) if not _victory.is_empty() else 0
		var u: float = (t - T_CROUCH_END) / (T_JUMP_UP_END - T_CROUCH_END)
		u = 1.0 - (1.0 - u) * (1.0 - u)
		pos = Vector2(_feet0.x, lerpf(_feet0.y, _feet0.y - 40.0, u))
		var sy: float = lerpf(1.0, 1.06, u)
		sc = Vector2(_scale_hub, _scale_hub * sy)
	elif t < T_SWAP:
		## C3 fall off bottom (f2). Under wipe.
		## Front-loaded vs pure t² so freeze_at 1.95 lands Sprout in the lower third
		## while still exiting at vh+16 by T_FALL_OFF_END (shot 05 / 06 continuity).
		frame_i = mini(2, _victory.size() - 1) if not _victory.is_empty() else 0
		var fall_dt: float = T_FALL_OFF_END - T_JUMP_UP_END
		var ft: float = clampf(t - T_JUMP_UP_END, 0.0, fall_dt)
		var fu: float = 0.0 if fall_dt <= 0.001 else ft / fall_dt
		## pow 0.65 ≈ lower-third by t=1.95; still off-screen at fu=1.
		var dist: float = pow(fu, 0.65)
		var y_up: float = _feet0.y - 40.0
		var y_off: float = _vh + 16.0
		var y: float = lerpf(y_up, y_off, dist)
		pos = Vector2(_feet0.x, y)
		sc = Vector2(_scale_hub, _scale_hub)
		if _hero != null:
			_hero.z_index = 4
	else:
		## E1 fall-in from top → land. Above wipe. Scale hub→rope (Rope Exit land size).
		frame_i = mini(2, _victory.size() - 1) if not _victory.is_empty() else 0
		if _hero != null:
			_hero.z_index = 12
		var land := _resolve_land()
		## Enter above the viewport; 64px × scale 2.0 ≈ 128 drawn height.
		var y0: float = -64.0 * SCALE_ROPE
		var fall_in_dt: float = T_LAND - T_SWAP
		var u: float = 0.0
		if fall_in_dt > 0.001:
			u = clampf((t - T_SWAP) / fall_in_dt, 0.0, 1.0)
		## OUT_QUAD catch from v_exit.
		var ease_u: float = 1.0 - (1.0 - u) * (1.0 - u)
		pos = Vector2(lerpf(_hub_x, land.x, ease_u), lerpf(y0, land.y, ease_u))
		sc = Vector2(lerpf(_scale_hub, SCALE_ROPE, ease_u), lerpf(_scale_hub, SCALE_ROPE, ease_u))
		if t >= T_LAND:
			## E2 land squash then rebound; handoff on squash frame (option A).
			frame_i = 0
			var lu: float = clampf((t - T_LAND) / (T_DONE - T_LAND), 0.0, 1.0)
			var squash: float = 1.0
			if lu < 0.5:
				squash = lerpf(1.0, 0.88, lu / 0.5)
			else:
				squash = lerpf(0.88, 1.0, (lu - 0.5) / 0.5)
			sc = Vector2(SCALE_ROPE * lerpf(1.0, 1.06, 1.0 - squash), SCALE_ROPE * squash)
			pos = _feet_pivot(land, sc)
			if lu >= 0.85:
				## Overlay hides; rope hero shows (A: squash hides the art pop).
				_hero.visible = false
				for g in _gear:
					if g != null and is_instance_valid(g):
						g.visible = false
				if _rope_exit != null and _rope_exit.has_method("set_hero_hidden"):
					_rope_exit.set_hero_hidden(false)
	## Apply frame + transform.
	if not _victory.is_empty():
		_hero.texture = _victory[clampi(frame_i, 0, _victory.size() - 1)]
	_hero.scale = sc
	_hero.position = pos
	## Gear sheets are 96 native; stretch into the same drawn box as hub Sprout.
	var gear_fi := frame_i
	if t >= T_CROUCH_END and t < T_LAND:
		gear_fi = 2
	if _hero.visible:
		## Drawn hero = 64 * sc; gear scale = drawn / 96 so overlays match the hub rect.
		var gsc := Vector2(
			sc.x * BossWheel.HUB_SPROUT_NATIVE / GEAR_NATIVE,
			sc.y * BossWheel.HUB_SPROUT_NATIVE / GEAR_NATIVE
		)
		_sync_gear(_gear_victory, gear_fi, pos, gsc)
	else:
		for g in _gear:
			if g != null and is_instance_valid(g):
				g.visible = false


func _feet_pivot(top_left: Vector2, sc: Vector2) -> Vector2:
	## Keep feet planted while scale changes. sprout_victory is 64×64.
	var native := BossWheel.HUB_SPROUT_NATIVE
	var base_drawn := Vector2(native * _scale_hub, native * _scale_hub)
	var new_drawn := Vector2(native * sc.x, native * sc.y)
	var feet: Vector2 = top_left + Vector2(base_drawn.x * 0.5, base_drawn.y)
	return Vector2(feet.x - new_drawn.x * 0.5, feet.y - new_drawn.y)


func _proud_frame() -> int:
	if _victory.is_empty():
		return 0
	return clampi(PROUD_FRAME, 0, _victory.size() - 1)


func _do_swap(t: float) -> void:
	if _swapped:
		return
	_swapped = true
	print("resolve swap t=%.2f" % t)
	if _rope_exit != null:
		_rope_exit.open_instant = true
		if _rope_exit.has_method("set_hero_hidden"):
			## Hide after open_exit resets pose — commit → refresh → open_exit first.
			pass
	## freeze_at holds: still open Rope Exit for shots 06/07, but skip the
	## dungeon-clear save/log so multi-shot Repot sessions don't stack
	## "end dungeon N" rows (RESULT.md note on 2.06/2.40 holds).
	var host = get_parent()
	if host != null and freeze_at >= 0.0:
		host.set("_clear_commit_visual_only", true)
	if _on_swap.is_valid():
		_on_swap.call()
	## After commit/open_exit, hide rope hero until E2 handoff (L5).
	_rope_exit = _find_rope()
	if _rope_exit != null and _rope_exit.has_method("set_hero_hidden"):
		_rope_exit.set_hero_hidden(true)
	_land_tl = _resolve_land()
	if _wheel != null and is_instance_valid(_wheel):
		_wheel.fold = 0.0
		if _wheel.has_method("hide_victory_seal"):
			_wheel.hide_victory_seal()
		if _wheel.has_method("clear_wood_atlas_hold"):
			_wheel.clear_wood_atlas_hold()


func _seal_plate_for_host() -> Texture2D:
	var host = get_parent()
	var pool: String = "b1"
	if host != null and host.has_method("_victory_seal_pool_id"):
		pool = str(host._victory_seal_pool_id())
	elif host != null and host.get("_campaign") != null:
		## Fall back: current biome id from campaign shell when available.
		var camp = host.get("_campaign")
		if camp != null and host.get("CAMPAIGN_SHELL") != null:
			var shell = host.CAMPAIGN_SHELL
			if shell != null and shell.has_method("current_biome_id"):
				pool = str(shell.current_biome_id(camp.rules, camp.state))
	var slug: String = str(HeldMap.POOL_SLUG.get(pool, "verdant_hollow"))
	var path: String = "res://assets/ui/wheel/victory_seal/seal_%s.png" % slug
	if not ResourceLoader.exists(path):
		path = "res://assets/ui/wheel/victory_seal/seal_verdant_hollow.png"
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		## Fallback: decode PNG bytes directly (importer not ready).
		var abs_path: String = ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img := Image.new()
			if img.load(abs_path) == OK:
				tex = ImageTexture.create_from_image(img)
	return tex


func _seed_ids_for_host() -> Array:
	var host = get_parent()
	if host != null and "victory_seed_ids" in host:
		var ids: Array = host.victory_seed_ids
		if ids != null and not ids.is_empty():
			return ids.duplicate()
	## Fallback: empty — seal still shows the plate.
	return []


func _apply_chrome_fade(t: float) -> void:
	## Spin must not cover Sprout on a cleared wheel — hide from the first pose frame.
	var chrome_a: float = 1.0 - clampf(t / T_CHROME_END, 0.0, 1.0)
	var hide := t >= 0.0
	for n in _chrome_nodes:
		if n == null or not is_instance_valid(n):
			continue
		var m: Color = n.modulate
		m.a = 0.0 if hide else chrome_a
		n.modulate = m
		## Hard-hide so main's per-frame spin pulse (sets a=1) and
		## _sync_buttons (phase still ready) cannot bring Spin back mid-resolve.
		if hide and n is CanvasItem:
			(n as CanvasItem).visible = false


func _resolve_land() -> Vector2:
	if _rope_exit != null and _rope_exit.has_method("hero_land_global"):
		return _rope_exit.hero_land_global()
	if _land_tl != Vector2.ZERO:
		return _land_tl
	return Vector2(_hub_x, 208.0 * 4.0 / 4.0)


func _play_sting_clear() -> void:
	var host = get_parent()
	if host == null:
		return
	var sfx = host.get("sfx")
	if sfx != null and sfx.has_method("play_event"):
		## Soft A bed (whoosh + shelf chime, peak ≈ −14 dBFS) at authored cue
		## gain — no extra duck (old −10 was for coalesce A and would bury soft A).
		## skip_duck keeps victory music from dipping under the sting.
		sfx.play_event(&"sting.clear", {"skip_duck": true})


func _drive_collapse_sfx(t: float) -> void:
	if _wheel == null or not is_instance_valid(_wheel):
		return
	var host = get_parent()
	var sfx = host.get("sfx") if host != null else null
	var plan: Dictionary = {}
	if _wheel.has_method("_wood_crack_times"):
		var n: int = _wheel.slices.size() if _wheel.slices.size() > 0 else 6
		plan = _wheel._wood_crack_times(n)
	var kills: Array = plan.get("kills", [])
	var multi := kills.size() > 1
	for k in kills.size():
		var row: Dictionary = kills[k]
		var ct: float = float(row.get("t", 0.0))
		var key: String = "k%d" % k
		if t >= ct and not _crack_sfx_fired.has(key):
			_crack_sfx_fired[key] = true
			## Pitch steps up per break in a multi-kill chain.
			var pitch: float = pow(2.0, float(k) / 12.0)
			if sfx != null:
				if sfx.has_method("play_event"):
					sfx.play_event(&"anchor_petrify_crack", {"pitch_mul": pitch, "db_offset": -2.0 if k > 0 else 0.0})
				elif sfx.has_method("play"):
					sfx.play("scratch", -6.0, clampf(pitch, 0.7, 1.4))
			var weighty: bool = bool(row.get("weighty", false))
			## 1-kill: 4px shake + big burst. Multi: smaller per crack; bigger at chain end.
			if weighty and not _weighty_shake_fired:
				_weighty_shake_fired = true
				if _punch_rig != null and is_instance_valid(_punch_rig):
					JuiceUi.camera_punch(self, _punch_rig, 4.0, 0.14)
			elif multi and k == kills.size() - 1 and not _weighty_shake_fired:
				_weighty_shake_fired = true
				if _punch_rig != null and is_instance_valid(_punch_rig):
					JuiceUi.camera_punch(self, _punch_rig, 5.0, 0.16)
			elif multi and _punch_rig != null and is_instance_valid(_punch_rig):
				JuiceUi.camera_punch(self, _punch_rig, 2.0, 0.08)
			## Burst FX at the seat rim (dust + splinters) — local to the wheel.
			if _wheel.has_method("spawn_wood_break_burst"):
				var local_c: Vector2 = _wheel.size * 0.5
				var rad: float = minf(_wheel.size.x, _wheel.size.y) * 0.5
				var mid: float = float(int(row.get("i", 0))) * TAU / 6.0 + _wheel.rot
				if _wheel.has_method("_starts") and not _wheel.slices.is_empty():
					var starts: PackedFloat32Array = _wheel._starts()
					var si: int = int(row.get("i", 0))
					if si >= 0 and si < starts.size():
						mid = starts[si] + (_wheel._span(si) if _wheel.has_method("_span") else TAU / 6.0) * 0.5
				var at: Vector2 = local_c + Vector2.from_angle(mid) * rad * 0.72
				_wheel.spawn_wood_break_burst(at, weighty or (multi and k == kills.size() - 1))
			## Falling wood shortly after each crack.
			var drop_key: String = "d%d" % k
			if not _drop_sfx_fired.has(drop_key):
				_drop_sfx_fired[drop_key] = true
				if sfx != null and sfx.has_method("play"):
					sfx.play("drop", -8.0, clampf(0.9 + float(k) * 0.04, 0.7, 1.4))
	## Follow-through empties: one drop bed when they start.
	var follow_t: float = float(plan.get("follow_t", T_FOLD_END))
	if t >= follow_t and not _drop_sfx_fired.has("follow"):
		_drop_sfx_fired["follow"] = true
		if sfx != null and sfx.has_method("play"):
			sfx.play("drop", -10.0, 0.8)


func _find_rope():
	var host = get_parent()
	if host == null:
		return null
	return host.get("rope_exit")


func _cache_chrome() -> void:
	_chrome_nodes.clear()
	var host = get_parent()
	if host == null:
		return
	for key in ["btn_spin", "btn_move_left", "btn_move_right", "move_count", "take_arc", "hub_cue"]:
		var n = host.get(key)
		if n != null:
			_chrome_nodes.append(n)


func _build_wipe() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float progress = 0.0;
uniform float soft = 0.08;
uniform sampler2D noise_tex : repeat_enable, filter_nearest;
void fragment() {
	float n = texture(noise_tex, UV * vec2(6.0, 4.0)).r * 0.18;
	float h = 1.0 - UV.y + n;
	float lead = progress;
	float trail = progress - 1.0;
	float a = smoothstep(lead + soft, lead - soft, h) * smoothstep(trail - soft, trail + soft, h);
	COLOR = vec4(0.0, 0.0, 0.0, a);
}
"""
	_wipe_mat = ShaderMaterial.new()
	_wipe_mat.shader = sh
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.08
	var ntex := NoiseTexture2D.new()
	ntex.width = 128
	ntex.height = 128
	ntex.seamless = true
	ntex.noise = noise
	## Nearest filter for chunky dissolve teeth (pixel art).
	_wipe_mat.set_shader_parameter("noise_tex", ntex)
	_wipe_mat.set_shader_parameter("progress", 0.0)
	_wipe_mat.set_shader_parameter("soft", 0.08)
	_wipe = ColorRect.new()
	_wipe.name = "ResolveWipe"
	_wipe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wipe.z_index = 10
	_wipe.material = _wipe_mat
	_wipe.color = Color(0, 0, 0, 1)
	_wipe.visible = false
	_layer.add_child(_wipe)
	if get_viewport() != null:
		_wipe.size = get_viewport().get_visible_rect().size


func _build_aura(hub: Vector2) -> void:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color("e8c36a", 0.85), Color("e8c36a", 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 64
	gtex.height = 64
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	_aura = Sprite2D.new()
	_aura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_aura.centered = true
	_aura.z_index = 3
	_aura.texture = gtex
	## Hinge = bottom of wheel ≈ hub + (0, radius*0.9). Approximate from hub.
	_aura.position = hub + Vector2(0, 160)
	_aura.visible = false
	_aura.modulate = Color(1, 1, 1, 0)
	_layer.add_child(_aura)


func _build_clear_burst_fx(hub: Vector2) -> void:
	_punch_rig = Node2D.new()
	_punch_rig.name = "OverlayPunchRig"
	_layer.add_child(_punch_rig)
	## Reparent overlay sprites so camera punch hits the layer stack, not the wheel.
	var kids: Array = _layer.get_children()
	for child in kids:
		if child == _punch_rig or child == _lock:
			continue
		_layer.remove_child(child)
		_punch_rig.add_child(child)
	_gold_flash = ColorRect.new()
	_gold_flash.name = "ClearGoldFlash"
	_gold_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gold_flash.color = Color("e8c36a")
	_gold_flash.modulate.a = 0.0
	_gold_flash.z_index = 11
	if get_viewport() != null:
		_gold_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_gold_flash.size = get_viewport().get_visible_rect().size
	_punch_rig.add_child(_gold_flash)
	_embers = CPUParticles2D.new()
	_embers.name = "ClearEmbers"
	_embers.texture = _make_ember_dot()
	_embers.position = hub + Vector2(0, -40)
	_embers.z_index = 9
	_embers.emitting = true
	_embers.amount = 24
	_embers.lifetime = 1.6
	_embers.preprocess = 0.4
	_embers.direction = Vector2(0, 1)
	_embers.spread = 48.0
	_embers.gravity = Vector2(0, 120)
	_embers.initial_velocity_min = 40.0
	_embers.initial_velocity_max = 90.0
	_embers.scale_amount_min = 1.0
	_embers.scale_amount_max = 2.2
	_embers.color = Color("ffb84a", 0.85)
	_punch_rig.add_child(_embers)


func _make_ember_dot() -> Texture2D:
	var img := Image.create(5, 5, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 5:
		for x in 5:
			if Vector2(x, y).distance_to(Vector2(2, 2)) <= 2.2:
				img.set_pixel(x, y, Color.WHITE)
	return ImageTexture.create_from_image(img)


func _fire_clear_burst() -> void:
	_clear_burst_async()


func _clear_burst_async() -> void:
	## No gold flash / punch_scale — those shrank Sprout and flashed brown-gold (#1082).
	## Sprout stays at hub_sprout_draw_px() for the whole parade.
	if JuiceUi.reduce_motion_enabled(self):
		if _hero != null and is_instance_valid(_hero):
			_hero.scale = Vector2(_scale_hub, _scale_hub)
		return
	var tree := get_tree()
	if tree != null:
		await tree.process_frame
		await tree.process_frame
	if not is_instance_valid(_layer):
		return
	if _hero != null and is_instance_valid(_hero):
		_hero.scale = Vector2(_scale_hub, _scale_hub)
	## Soft aura-only beat; collapse owns the real shakes per kill.


func _teardown() -> void:
	## Restore chrome alpha/visibility (rest phase hides them anyway; ready
	## paths re-show via _sync_buttons).
	for n in _chrome_nodes:
		if n != null and is_instance_valid(n):
			var m: Color = n.modulate
			m.a = 1.0
			n.modulate = m
	if is_instance_valid(_layer):
		_layer.queue_free()
		_layer = null


func _sprout_victory(art) -> Array:
	if art != null and art.has_method("sprout_anim"):
		return art.sprout_anim("victory")
	return []


func _gear_sets(art, wheel, anim: String) -> Array:
	var out: Array = []
	if art == null or wheel == null or not art.has_method("hero_run_gear"):
		return out
	var worn: Dictionary = wheel.hub_gear
	var head := str(worn.get("head", ""))
	var pieces: Array = []
	if str(worn.get("belt", "")) == "rope":
		pieces.append("rope")
	if str(worn.get("eyes", "")) == "goggles":
		pieces.append("goggles")
	if head == "cap" or head == "helm":
		pieces.append(head)
	for piece in pieces:
		var frames: Array = art.hero_run_gear(str(piece), anim)
		if not frames.is_empty():
			out.append(frames)
	return out


func _pin_gear(pos: Vector2, sets: Array) -> void:
	for frames in sets:
		if typeof(frames) != TYPE_ARRAY or frames.is_empty():
			continue
		var sp := _make_raw(frames[0], pos, 5)
		sp.scale = Vector2.ONE
		_gear.append(sp)


func _sync_gear(sets: Array, frame_i: int, pos: Vector2, sc: Vector2) -> void:
	var n: int = mini(_gear.size(), sets.size())
	for i in n:
		var frames: Array = sets[i]
		var sp: Sprite2D = _gear[i]
		if frames.is_empty():
			continue
		sp.visible = true
		sp.flip_h = false
		sp.position = pos
		sp.scale = sc
		sp.texture = frames[clampi(frame_i, 0, frames.size() - 1)]
		sp.z_index = 5 if _hero == null else _hero.z_index + 1


func _first(frames: Array) -> Texture2D:
	if frames.is_empty():
		return null
	return frames[0]


func _make_hero(tex: Texture2D, pos: Vector2, z: int) -> Sprite2D:
	var sp := _make_raw(tex, pos, z)
	## sprout_victory is 64×64; scale matches boss_wheel hub_sprout_draw_px().
	sp.scale = Vector2(_scale_hub, _scale_hub)
	return sp


func _make_raw(tex: Texture2D, pos: Vector2, z: int) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.centered = false
	sp.flip_h = false
	sp.z_index = z
	sp.position = pos
	sp.texture = tex
	sp.visible = tex != null
	_layer.add_child(sp)
	return sp


func _wait(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var tree := get_tree()
	if tree == null:
		return
	# Idle frames, not physics. HTML5 physics timers can stall and never fire,
	# which left the dungeon clear waiting forever on an empty wheel.
	var left := seconds
	while left > 0.0:
		await tree.process_frame
		var dt := get_process_delta_time()
		if dt <= 0.0:
			dt = 0.016
		left -= dt
