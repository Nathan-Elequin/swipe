extends Node
## Title-time spread warm for Take / item-resolve FX on web (and editor F5).
## Loads ITEM_STRIKE + hit/blood/poof stems into DungeonArt's cache, plays each
## once off-screen via FxOneShot (public API unchanged), then warms ability_slash
## slash_lines compile. Invisible, silent, no CombatFxBudget heavy, no gameplay
## timing changes. No-op after the first successful run.

const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const FX_ONESHOT := preload("res://scripts/fx_oneshot.gd")
const FRAME_METRICS := preload("res://scripts/frame_metrics.gd")

## One or two stems per process frame so the title never hitch-batches.
const STEMS_PER_FRAME := 2
const OFFSCREEN := Vector2(-4200, -4200)

static var finished: bool = false
static var _busy: bool = false

var _slash
var _art


static func maybe_start(host: Node, slash, art) -> void:
	if finished or _busy:
		return
	if host == null:
		return
	# Web Playtest is the target; editor F5 keeps the F8 breadcrumb testable.
	if not OS.has_feature("web") and not OS.has_feature("editor"):
		return
	_busy = true
	var node := new()
	node.name = "WebResolveFxWarm"
	node._slash = slash
	node._art = art
	host.add_child(node)
	node._run()


func _run() -> void:
	FRAME_METRICS.span_begin("web_fx_warm")
	FRAME_METRICS.note_tag("web_fx_warm")
	var stems: PackedStringArray = DUNGEON_ART.resolve_warm_stems()
	var i: int = 0
	while i < stems.size():
		var alive: Array = []
		var batch_end: int = mini(i + STEMS_PER_FRAME, stems.size())
		while i < batch_end:
			var spr: AnimatedSprite2D = _spawn_stem(str(stems[i]))
			if spr != null:
				alive.append(spr)
			i += 1
		if get_tree() != null:
			await get_tree().process_frame
		for spr_v in alive:
			if spr_v is AnimatedSprite2D and is_instance_valid(spr_v):
				## SPI-4 PR2: return to FxOneShot pool instead of freeing.
				FX_ONESHOT.release(spr_v as AnimatedSprite2D)
		if get_tree() != null:
			await get_tree().process_frame
		else:
			break
	if _slash != null and is_instance_valid(_slash) and _slash.has_method("warm_shader_compile"):
		FRAME_METRICS.note_tag("web_fx_warm_slash")
		await _slash.warm_shader_compile()
	FRAME_METRICS.span_end("web_fx_warm")
	finished = true
	_busy = false
	queue_free()


func _spawn_stem(stem: String) -> AnimatedSprite2D:
	FRAME_METRICS.note_tag("web_fx_warm:%s" % stem)
	var frames: Array = DUNGEON_ART.warm_resolve_stem(stem)
	if frames.is_empty():
		return null
	# Prefer live DungeonArt on Main when present (same cache either way).
	if _art != null and is_instance_valid(_art) and _art.has_method("fx_frames"):
		frames = _art.fx_frames(stem)
	if frames.is_empty():
		return null
	var spr: AnimatedSprite2D = FX_ONESHOT.play(self, frames, OFFSCREEN, 4.0, 14.0, false, -40)
	if spr == null:
		return null
	# Off-screen, not alpha-0 — keep a real draw for texture upload.
	spr.modulate = Color(1, 1, 1, 1)
	spr.visible = true
	return spr
