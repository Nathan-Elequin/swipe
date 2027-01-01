extends Control
## The small celebration in the middle of a run: the Will's bar is full, so its two
## outlines turn over in front of the wheel. The item turns from a dark shape to its
## colours and flies off to the right; a second later the monster does the same and
## chases it. Takes no clicks and holds nothing up. The cards themselves are explained on
## the unlock screen, in the next rest room or at home.

const JUICE := preload("res://scripts/fx/juice_ui.gd")
const RANKS := preload("res://scripts/ui/rank_colors.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")

const CARD := Vector2(190, 250)
## Wave 2 Batch C-2: threshold celebration seats top-right at the Will, whooshes off right.
const REST := Vector2(1180, 90)
const AWAY_X := 1960.0
## The monster turns over this long after the item.
const BEHIND_S := 1.0
## Mid-run multi-notch teases run shorter so several can play back to back.
const QUICK_SCALE := 0.55

var _playing: bool = false
var _quick: bool = false


func _ready() -> void:
	name = "WillFlip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 115
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func playing() -> bool:
	return _playing


## `item` and `monster` are {name, tex, rank}; either may be {}. Done when both are gone.
## `quick` shortens the tease for mid-run rollover chains (still skippable by rest/defeat).
func play(item: Dictionary, monster: Dictionary, cue: Callable, quick: bool = false) -> void:
	stop()
	_playing = true
	_quick = quick
	var behind: float = BEHIND_S * (QUICK_SCALE if quick else 1.0)
	if JUICE.reduce_motion_enabled(self):
		var x := REST.x - 60.0
		for c in [item, monster]:
			if not c.is_empty():
				var still := _card(c)
				still.position = Vector2(x, REST.y)
				_uncover(still)
				x += CARD.x + 30.0
		cue.call("board_light_chime_5")
		await _wait(1.6 * (QUICK_SCALE if quick else 1.0))
		stop()
		return
	if not item.is_empty():
		_fly(_card(item), Vector2(REST.x, REST.y), "board_whoosh_gold", cue)
	if not monster.is_empty():
		if not item.is_empty():
			await _wait(behind)
		if not _playing or not is_inside_tree():
			return
		await _fly(_card(monster), Vector2(REST.x - 90.0, REST.y + 20.0), "cab_item_whoosh", cue)
	else:
		await _wait(1.9 * (QUICK_SCALE if quick else 1.0))
	stop()


func stop() -> void:
	_playing = false
	for c in get_children():
		remove_child(c)
		c.queue_free()


func _fly(card: Control, at: Vector2, whoosh: String, cue: Callable) -> void:
	var s: float = QUICK_SCALE if _quick else 1.0
	card.position = at + Vector2(0, 40)
	card.modulate.a = 0.0
	card.scale = Vector2(0.7, 0.7)
	var tw := _tween(card)
	tw.tween_property(card, "modulate:a", 1.0, 0.16 * s)
	tw.parallel().tween_property(card, "position", at, 0.24 * s).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(card, "scale", Vector2.ONE, 0.24 * s).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.28 * s)
	## Turn over: thin to an edge, change, widen again.
	tw.tween_property(card, "scale:x", 0.04, 0.13 * s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_uncover(card)
		cue.call("card_place_1")
		cue.call("board_light_chime_5")
	)
	tw.tween_property(card, "scale", Vector2(1.12, 1.12), 0.18 * s).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "scale", Vector2.ONE, 0.10 * s)
	tw.tween_interval(0.42 * s)
	## A step back, then away.
	tw.tween_property(card, "position:x", at.x - 46.0, 0.14 * s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: cue.call(whoosh))
	tw.tween_property(card, "position", Vector2(AWAY_X, at.y - 60.0), 0.46 * s).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(card, "rotation", 0.32, 0.46 * s)
	await _wait(2.12 * s)


func _uncover(card: Control) -> void:
	(card.get_meta("pic") as TextureRect).modulate = Color.WHITE
	(card.get_meta("name") as Label).visible = true
	card.add_theme_stylebox_override("panel", _style(card.get_meta("metal"), false))


func _style(metal: Color, dark: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = metal.darkened(0.45) if dark else metal.darkened(0.66)
	sb.border_color = metal.darkened(0.5) if dark else metal
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 10
	return sb


func _card(c: Dictionary) -> Control:
	var metal: Color = RANKS.metal(int(c.get("rank", 1)))
	var p := Panel.new()
	p.size = CARD
	p.pivot_offset = CARD * 0.5
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _style(metal, true))
	var pic := TextureRect.new()
	pic.texture = c.get("tex", null)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.position = Vector2(15, 50)
	pic.size = Vector2(160, 180)
	## Black on the lighter glow of its card: a shape, no colours yet.
	pic.modulate = Color(0, 0, 0)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(pic)
	var l := Label.new()
	GAME_FONTS.dress_title(l, 22)
	l.text = str(c.get("name", ""))
	l.add_theme_color_override("font_color", Color("f4ede3"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(4, 10)
	l.size = Vector2(CARD.x - 8, 34)
	l.clip_text = true
	l.visible = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	p.set_meta("pic", pic)
	p.set_meta("name", l)
	p.set_meta("metal", metal)
	add_child(p)
	return p


func _tween(on: Node) -> Tween:
	var tw: Tween = on.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_ignore_time_scale(true)
	return tw


func _wait(s: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(s, true, false, true).timeout
