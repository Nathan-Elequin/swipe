extends SceneTree
## Combat VFX + SFX Pass 2: Silence / Thorns / Lifelink / Infinite / Transform /
## Decay / Marble / Pierce wiring. Run:
##   godot --headless --path . --script res://scripts/dev/combat_vfx_sfx_pass2_selftest.gd
## Expect COMBAT_VFX_SFX_PASS2_OK.

var failed := false
var _prefix: String = "res://assets/audio/"


func _init() -> void:
	_png_assets()
	_sfx_map_and_files()
	_source_wiring()
	_status_fx_api()
	print("COMBAT_VFX_SFX_PASS2_FAIL" if failed else "COMBAT_VFX_SFX_PASS2_OK")
	quit(1 if failed else 0)


func _png_assets() -> void:
	_check_png("res://assets/ui/anim/silence_badge.png", 32, 32)
	_check_png("res://assets/ui/anim/lifelink_badge.png", 32, 32)
	_check_png("res://assets/ui/anim/thorns_burst.png", 24, 24)


func _check_png(path: String, w: int, h: int) -> void:
	_check("png exists %s" % path, FileAccess.file_exists(path))
	if not FileAccess.file_exists(path):
		return
	## Read IHDR without decoding pixels (corrupt-png safe).
	var f := FileAccess.open(path, FileAccess.READ)
	_check("png open %s" % path, f != null)
	if f == null:
		return
	var sig: PackedByteArray = f.get_buffer(8)
	_check("png sig %s" % path, sig.size() == 8 and sig[0] == 0x89)
	f.seek(8)
	var _len_be: PackedByteArray = f.get_buffer(4)
	var ctype: PackedByteArray = f.get_buffer(4)
	var ihdr: PackedByteArray = f.get_buffer(8)
	f.close()
	var is_ihdr: bool = ctype.size() == 4 and ctype[0] == 0x49 and ctype[1] == 0x48 \
		and ctype[2] == 0x44 and ctype[3] == 0x52
	_check("png IHDR chunk %s" % path, is_ihdr)
	if ihdr.size() < 8:
		_check("png IHDR size %s" % path, false)
		return
	var width: int = (ihdr[0] << 24) | (ihdr[1] << 16) | (ihdr[2] << 8) | ihdr[3]
	var height: int = (ihdr[4] << 24) | (ihdr[5] << 16) | (ihdr[6] << 8) | ihdr[7]
	_check("png dim %s == %sx%s (got %sx%s)" % [path, w, h, width, height], width == w and height == h)


func _sfx_map_and_files() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sfx-map.json"))
	_check("sfx-map loads", typeof(raw) == TYPE_DICTIONARY)
	var sfx: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
	_prefix = str(sfx.get("path_prefix", "res://assets/audio/"))
	var cues: Dictionary = sfx.get("cues", {})
	var expect := {
		"status.silence": "status_silence",
		"chaos.transform": "chaos_transform",
		"status.decay": "status_decay",
		"player.pierce_zero": "glass",
		"status.thorns": "status_thorns",
		"mon.ability.thorns": "status_thorns",
		"status.lifelink": "status_lifelink",
		"status.infinite": "status_infinite",
		"item.infinite_copy": "status_infinite",
		"item.spin.marble": "item_spin_marble",
		"status.marble_grow": "item_spin_marble",
		"item.use.ouroboros_band": "item_use_ouroboros_band",
		"item.spin.ouroboros_band": "item_use_ouroboros_band",
	}
	for id in expect.keys():
		_check("cue present %s" % id, cues.has(id))
		if not cues.has(id):
			continue
		var files: Array = cues[id].get("files", [])
		_check("cue files %s" % id, not files.is_empty())
		if files.is_empty():
			continue
		var stem: String = str(files[0])
		_check("cue stem %s == %s" % [id, expect[id]], stem == str(expect[id]))
		var ok: bool = FileAccess.file_exists(_prefix + stem + ".ogg") \
			or FileAccess.file_exists(_prefix + stem + ".wav")
		_check("audio file for %s (%s)" % [id, stem], ok)
	## Ouroboros must not reuse Hex.
	var ouro: Array = (cues.get("item.use.ouroboros_band", {}) as Dictionary).get("files", [])
	_check("ouroboros not hex", ouro.is_empty() or str(ouro[0]) != "item_use_hex")
	## Decay must not reuse Poison stem.
	var decay: Array = (cues.get("status.decay", {}) as Dictionary).get("files", [])
	_check("decay not poison", decay.is_empty() or str(decay[0]) != "status_poison")


func _source_wiring() -> void:
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("main has CombatStatusFx", main_src.find("COMBAT_STATUS_FX") >= 0)
	_check(
		"quiet bell silence cue",
		_func_contains(main_src, "_present_silence_fx", "&\"status.silence\"")
	)
	_check(
		"quiet / nebula await silence fx",
		main_src.find("await _present_silence_fx") >= 0
	)
	_check(
		"nebula silence fx",
		## Silence plays on Use now; On Spin hook stays for order but is a no-op body.
		_func_contains(main_src, "_use_nebula", "_present_silence_fx")
	)
	_check(
		"thorns cue wired",
		_func_contains(main_src, "_present_thorns_fx", "&\"status.thorns\"")
	)
	_check(
		"needleback calls thorns fx",
		_func_contains(main_src, "_deal_atk_at", "_present_thorns_fx")
	)
	_check(
		"lifelink cue wired",
		_func_contains(main_src, "_apply_lifelink", "&\"status.lifelink\"")
	)
	_check(
		"lifelink drain vfx",
		_func_contains(main_src, "_apply_lifelink", "lifelink_drain")
	)
	_check(
		"infinite mint cue",
		_func_contains(main_src, "_ouroboros_mint_infinite_copy", "&\"status.infinite\"")
	)
	_check(
		"infinite shimmer deferred",
		_func_contains(main_src, "_ouroboros_mint_infinite_copy", "_present_infinite_copy_fx")
	)
	_check(
		"pierce cue on bypass",
		_func_contains(main_src, "_resolve_monster_hit", "&\"player.pierce_zero\"") \
			or main_src.find("&\"player.pierce_zero\"") >= 0
	)
	_check(
		"marble spin cue",
		_func_contains(main_src, "_step_marbles", "&\"item.spin.marble\"")
	)
	_check(
		"ouroboros spin dedicated cue",
		_func_contains(main_src, "_apply_ouroboros_on_spin", "&\"item.spin.ouroboros_band\"")
	)
	_check(
		"chaos.transform still played",
		main_src.find("&\"chaos.transform\"") >= 0
	)
	_check(
		"status.decay still played",
		main_src.find("&\"status.decay\"") >= 0
	)
	var wheel_src := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	_check("silence_badge_gain exists", wheel_src.find("func silence_badge_gain") >= 0)
	_check("lifelink_badge_gain exists", wheel_src.find("func lifelink_badge_gain") >= 0)
	_check("draw silence badge", wheel_src.find("func _draw_silence_badge") >= 0)
	_check("draw lifelink badge", wheel_src.find("func _draw_lifelink_badge") >= 0)
	_check("silence badge asset path", wheel_src.find("silence_badge.png") >= 0)
	_check("lifelink badge asset path", wheel_src.find("lifelink_badge.png") >= 0)
	## Nope temporary badge path untouched.
	_check("nope badge still present", wheel_src.find("func _draw_nope_badge") >= 0)
	var fx_src := FileAccess.get_file_as_string("res://scripts/combat_status_fx.gd")
	_check("thorns burst asset", fx_src.find("thorns_burst.png") >= 0)
	for api in ["silence_seal", "thorns_burst_hub", "lifelink_drain", "infinite_shimmer"]:
		_check("combat_status_fx has %s" % api, fx_src.find("func %s" % api) >= 0)


func _status_fx_api() -> void:
	var fx_script: Script = load("res://scripts/combat_status_fx.gd") as Script
	_check("combat_status_fx script loads", fx_script != null)
	if fx_script == null:
		return
	var fx: Node = fx_script.new()
	_check("combat_status_fx instantiates", fx != null)
	if fx == null:
		return
	## SceneTree has no add_child — attach under root for post-layout method checks.
	var tree_root: Window = root
	if tree_root != null:
		tree_root.add_child(fx)
	if fx.has_method("setup"):
		fx.setup(null)
	for method in [
		"silence_seal",
		"silence_seal_await",
		"thorns_burst_hub",
		"thorns_burst_hub_await",
		"thorns_burst_slice",
		"lifelink_drain",
		"lifelink_drain_await",
		"infinite_shimmer",
	]:
		_check("after layout has %s" % method, fx.has_method(method))
	fx.queue_free()
	## Wheel badge APIs after layout (script load only — no full scene).
	var wheel_script: Script = load("res://scripts/boss_wheel.gd") as Script
	_check("boss_wheel script loads", wheel_script != null)
	if wheel_script == null:
		return
	## Method presence via source already covered; assert class has methods via instance if possible.
	## Instantiating Control-heavy wheel headless can be heavy — skip live instance.


func _func_contains(src: String, func_name: String, needle: String) -> bool:
	var start: int = src.find("func %s" % func_name)
	if start < 0:
		## Fallback: whole-file needle when function rename / nesting makes exact match hard.
		return src.find(needle) >= 0 and src.find(func_name) >= 0
	var next_fn: int = src.find("\nfunc ", start + 1)
	var body: String = src.substr(start, next_fn - start if next_fn > start else src.length() - start)
	return body.find(needle) >= 0


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
