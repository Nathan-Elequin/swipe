extends PanelContainer
## Pick-one-of-two. Sits to the right of the wheel. Does not dim the board.

signal chosen(uid: int)
signal hovered_item(it: Dictionary, card: Control)
signal unhovered_item
signal reroll_wanted

const UX := preload("res://scripts/ux_style.gd")
const RANK_COLORS := preload("res://scripts/ui/rank_colors.gd")
const COPY := preload("res://scripts/player_copy.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const AwaitUtil := preload("res://scripts/await_util.gd")

var _title
var _sub
var _final
var _row: HBoxContainer
var _pips: HBoxContainer
var _hint
var _final_t: float = 0.0
var _aura_t: float = 0.0
var _tier: int = 1
var _loot_left: int = 0
var _loot_total: int = 0
var _sack: Texture2D
var left_it: Dictionary = {}
var right_it: Dictionary = {}
var _busy: bool = false
## A pick made before the game began waiting for one (the deck-draw beat opens the cards
## a moment early). Kept here, or the choice is lost and the fight freezes.
var _early_pick: Array = []
var _reroll: Button


func setup() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = false
	z_index = 20
	custom_minimum_size = Vector2(508, 0)
	_skin_panel(1)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_child(col)
	_title = FitLabelBox.make()
	_title.show_frame = false
	_title.padding = 0
	_title.max_font_size = 20
	_title.min_font_size = 16
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.font_color = Color("e8c36a")
	_title.set_outline(Color("100e0c"), 4)
	_title.custom_minimum_size = Vector2.ZERO
	_title.visible = false
	col.add_child(_title)
	_sub = FitLabelBox.make()
	_sub.show_frame = false
	_sub.padding = 0
	_sub.max_font_size = 14
	_sub.min_font_size = 12
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.font_color = Color("d8cbb8")
	_sub.set_outline(Color("100e0c"), 3)
	_sub.custom_minimum_size = Vector2.ZERO
	_sub.visible = false
	col.add_child(_sub)
	_final = FitLabelBox.make()
	_final.show_frame = false
	_final.padding = 0
	_final.max_font_size = 22
	_final.min_font_size = 16
	_final.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_final.font_color = Color("e8c36a")
	_final.set_outline(Color("100e0c"), 4)
	_final.custom_minimum_size = Vector2(480, 26)
	_final.visible = false
	col.add_child(_final)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 10)
	col.add_child(_row)
	_pips = HBoxContainer.new()
	_pips.alignment = BoxContainer.ALIGNMENT_CENTER
	_pips.add_theme_constant_override("separation", 6)
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_pips)
	if ResourceLoader.exists("res://assets/dungeon/home/loot_sack_dropped.png"):
		_sack = load("res://assets/dungeon/home/loot_sack_dropped.png") as Texture2D
	elif ResourceLoader.exists("res://assets/dungeon/items/bag_of_holding.png"):
		_sack = load("res://assets/dungeon/items/bag_of_holding.png") as Texture2D
	_hint = FitLabelBox.make()
	_hint.show_frame = false
	_hint.padding = 0
	_hint.max_font_size = 13
	_hint.min_font_size = 12
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.font_color = Color("c4a574")
	_hint.set_copy("challenge.pick_hover")
	_hint.custom_minimum_size = Vector2(480, 20)
	col.add_child(_hint)
	_reroll = Button.new()
	_reroll.visible = false
	_reroll.text = "Reroll"
	_reroll.custom_minimum_size = Vector2(220, 36)
	## Same rotate icon as the Rerolls badge by the wheel. Polish batch 4: pixel reroll token first.
	if ResourceLoader.exists("res://assets/dungeon/home/soup/token_reroll.png"):
		_reroll.icon = load("res://assets/dungeon/home/soup/token_reroll.png")
		_reroll.expand_icon = false
		_reroll.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	elif ResourceLoader.exists("res://assets/icons/rotate.svg"):
		_reroll.icon = load("res://assets/icons/rotate.svg")
		_reroll.expand_icon = false
	## Polish batch 4: Reroll on the shared wooden plank. Same size. Look only.
	if ResourceLoader.exists("res://assets/ui/button/btn_plank_normal_half.png"):
		var keep := _reroll.custom_minimum_size
		(load("res://scripts/ui/parchment_card.gd") as GDScript).dress_button(_reroll, 0.0, false, _reroll.get_theme_font_size("font_size"))
		_reroll.custom_minimum_size = keep
		for st in ["normal", "hover", "pressed", "disabled"]:
			var psb := _reroll.get_theme_stylebox(st)
			if psb is StyleBoxTexture:
				psb.texture = load((psb.texture.resource_path as String).replace(".png", "_half.png")) as Texture2D
				psb.texture_margin_left = 8
				psb.texture_margin_right = 8
				psb.texture_margin_top = 8
				psb.texture_margin_bottom = 10
				psb.content_margin_top = 4
				psb.content_margin_bottom = 6
	_reroll.pressed.connect(func() -> void:
		if not _busy:
			reroll_wanted.emit()
	)
	col.add_child(_reroll)
	_skin_panel(1)


func present(_title_text: String, _sub_text: String, a: Control, b: Control, ia: Dictionary, ib: Dictionary) -> void:
	if _title:
		_title.visible = false
		_title.text = ""
	if _sub:
		_sub.visible = false
		_sub.text = ""
	left_it = ia
	right_it = ib
	_busy = false
	_early_pick.clear()
	var t: int = int(ia.get("pack_tier", ia.get("tier", 1)))
	if t < 1:
		t = int(ib.get("pack_tier", ib.get("tier", 1)))
	_tier = maxi(1, t)
	_skin_panel(_tier)
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	_mount(a, ia)
	if b != null:
		var rule := PickRule.new()
		rule.ink = _metal(_tier)
		_row.add_child(rule)
	_mount(b, ib)
	visible = true
	_aura_t = 0.0
	set_process(true)
	_play_present_juice()


const ITEM_BACK_NAME := "DeckDrawItemBack"

## Deck-draw FX: mount pick-two with faces covered by item-back overlays until each side flips.
## When hide_until_cue is true, modulate stays 0 until the host fades the panel in at the present beat.
func present_for_fx(_title_text: String, _sub_text: String, a: Control, b: Control, ia: Dictionary, ib: Dictionary, hide_until_cue: bool = true) -> void:
	if _title:
		_title.visible = false
		_title.text = ""
	if _sub:
		_sub.visible = false
		_sub.text = ""
	left_it = ia
	right_it = ib
	_busy = true
	_early_pick.clear()
	var t: int = int(ia.get("pack_tier", ia.get("tier", 1)))
	if t < 1:
		t = int(ib.get("pack_tier", ib.get("tier", 1)))
	_tier = maxi(1, t)
	_skin_panel(_tier)
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	_mount(a, ia)
	if b != null:
		var rule := PickRule.new()
		rule.ink = _metal(_tier)
		_row.add_child(rule)
	_mount(b, ib)
	modulate.a = 0.0 if hide_until_cue else 1.0
	visible = true
	_aura_t = 0.0
	set_process(true)
	## Plant backs now so the right slot never reads as an empty dark panel.
	fx_plant_backs()
	if not hide_until_cue:
		fx_fade_in_panel(0.080)


## Cover each draft face with a gold-rim item back. Right back stays until its own flip.
func fx_plant_backs() -> void:
	for c in _row.get_children():
		if not (c is Control) or c is PickRule:
			continue
		if not ("uid" in c):
			continue
		var ctl := c as Control
		if ctl.has_method("set_hover_lift"):
			ctl.set_hover_lift(false)
		if ctl.has_method("set_rest_scale"):
			ctl.set_rest_scale(Vector2.ONE)
		ctl.pivot_offset = ctl.size * 0.5
		ctl.scale = Vector2.ONE
		ctl.set_meta("deck_draw_back", true)
		if ctl.has_meta("deck_draw_flipping"):
			ctl.remove_meta("deck_draw_flipping")
		if ctl.has_meta("deck_draw_flipped"):
			ctl.remove_meta("deck_draw_flipped")
		var back: Control = ctl.get_node_or_null(ITEM_BACK_NAME) as Control
		if back == null:
			back = _make_item_back_overlay(_tier)
			back.name = ITEM_BACK_NAME
			ctl.add_child(back)
		back.visible = true
		back.modulate.a = 1.0
		back.scale = Vector2.ONE
		_fit_item_back(back, ctl)


func _make_item_back_overlay(tier: int) -> Control:
	var back := ItemBackOverlay.new()
	back.setup(tier, _sack)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.z_index = 40
	return back


func _fit_item_back(back: Control, host: Control) -> void:
	if back == null or host == null:
		return
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.offset_left = 0.0
	back.offset_top = 0.0
	back.offset_right = 0.0
	back.offset_bottom = 0.0
	back.pivot_offset = host.size * 0.5


## Panel backdrop fade (SPEC 740–820 = 80 ms QUAD_OUT). Keeps planted backs visible.
func fx_fade_in_panel(dur: float = 0.080) -> void:
	fx_plant_backs()
	modulate.a = 0.0
	visible = true
	var tw := JuiceUi.process_tween(self, true)
	if tw == null:
		modulate.a = 1.0
		return
	tw.tween_property(self, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Deck-draw FX: open one draft card face-up (0 = left, 1 = right).
## The FX flyer owns the sack-back half (narrows while visible). This only opens the face
## from edge-on after that flyer is gone — never shrinks an overlay over a full-width face.
## Fallback (no prior flyer): whole-card flip with planted back so the slot never goes empty.
func fx_reveal_card(side: int) -> void:
	var cards: Array = []
	for c in _row.get_children():
		if not (c is Control) or c is PickRule:
			continue
		if not ("uid" in c):
			continue
		cards.append(c)
	if side < 0 or side >= cards.size():
		return
	var ctl: Control = cards[side] as Control
	## Idempotent: a side already flipping / flipped must not restart.
	if bool(ctl.get_meta("deck_draw_flipping", false)) or bool(ctl.get_meta("deck_draw_flipped", false)):
		return
	ctl.set_meta("deck_draw_flipping", true)
	if ctl.has_meta("deck_draw_back"):
		ctl.remove_meta("deck_draw_back")
	if ctl.has_method("set_rest_scale"):
		ctl.set_rest_scale(Vector2.ONE)
	ctl.pivot_offset = ctl.size * 0.5
	var back: Control = ctl.get_node_or_null(ITEM_BACK_NAME) as Control
	## Tween is owned by the card so left/right flips cannot kill each other.
	var tw: Tween = ctl.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_ignore_time_scale(true)
	## Flyer path already narrowed the sack. Face-only: drop back, open from edge-on.
	## If a planted back is still up at full width (no flyer), flip the whole card first.
	var need_back_half: bool = back != null and ctl.scale.x > 0.5
	if need_back_half:
		_fit_item_back(back, ctl)
		back.scale = Vector2.ONE
		back.visible = true
		back.modulate.a = 1.0
		ctl.scale = Vector2.ONE
		tw.tween_property(ctl, "scale:x", 0.0, 0.040).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			if is_instance_valid(back):
				back.queue_free()
			if is_instance_valid(ctl):
				ctl.scale = Vector2(0.0, 1.0)
		)
	else:
		if is_instance_valid(back):
			back.queue_free()
		ctl.scale = Vector2(0.0, 1.0)
	## Face half: open from edge-on (40ms so left is face-up by land / right done by ~940).
	tw.tween_property(ctl, "scale", Vector2(1.06, 1.0), 0.040).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctl, "scale", Vector2.ONE, 0.020)
	tw.tween_callback(func() -> void:
		if is_instance_valid(ctl):
			ctl.set_meta("deck_draw_flipped", true)
			if ctl.has_meta("deck_draw_flipping"):
				ctl.remove_meta("deck_draw_flipping")
	)
	await AwaitUtil.bound_tween(self, tw, 90)


## Deck-draw FX: unlock picks after the beat reaches input-ready.
func fx_ready_input() -> void:
	_busy = false
	for c in _row.get_children():
		if not (c is Control) or c is PickRule:
			continue
		if c.has_meta("deck_draw_back"):
			c.remove_meta("deck_draw_back")
		var back: Node = c.get_node_or_null(ITEM_BACK_NAME)
		if back != null:
			back.queue_free()
		if c.has_method("set_rest_scale"):
			c.set_rest_scale(Vector2.ONE)
		if c.has_method("set_hover_lift"):
			c.set_hover_lift(true)
		(c as Control).scale = Vector2.ONE


func card_global_centers() -> Array:
	var out: Array = []
	for c in _row.get_children():
		if not (c is Control) or c is PickRule:
			continue
		if not ("uid" in c):
			continue
		var ctl := c as Control
		out.append(ctl.get_global_rect().get_center())
	return out


func _play_present_juice() -> void:
	## #73 — panel x +24→0; cards flip scale.x 0→1 + overshoot; metal glint.
	## Animate only this panel's children/modulate — never move the wheel.
	if JuiceUi.reduce_motion_enabled(self):
		modulate.a = 0.0
		var tw_rm := JuiceUi.process_tween(self)
		if tw_rm != null:
			tw_rm.tween_property(self, "modulate:a", 1.0, 0.12)
		return
	## Fade in without touching position:x — main._place_delve_draft() owns panel placement.
	modulate.a = 0.0
	var tw := JuiceUi.process_tween(self)
	if tw != null:
		tw.tween_property(self, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	## Flip in row card children (uid); skip PickRule divider.
	var delay := 0.0
	for c in _row.get_children():
		if not (c is Control) or c is PickRule:
			continue
		if not ("uid" in c):
			continue
		var ctl := c as Control
		ctl.pivot_offset = ctl.size * 0.5
		ctl.scale = Vector2(0.0, 1.0)
		var twc := JuiceUi.process_tween(self)
		if twc != null:
			twc.tween_interval(delay)
			twc.tween_property(ctl, "scale", Vector2(1.06, 1.0), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			twc.tween_property(ctl, "scale", Vector2.ONE, 0.06)
		delay += 0.08
	## Metal glint sweep across panel (child only — no layout size change).
	var glint := ColorRect.new()
	glint.name = "DraftGlint"
	glint.color = _metal(_tier)
	glint.color.a = 0.45
	glint.size = Vector2(36, maxf(8.0, size.y))
	glint.position = Vector2(-40, 0)
	glint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## A panel stretches its own children to fill it, so the sweep runs inside a
	## clipped holder: a thin gleam across the cards, never a slab beside them.
	var pane := Control.new()
	pane.clip_contents = true
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.z_index = 30
	add_child(pane)
	pane.add_child(glint)
	glint.size.y = 600.0
	var twg := JuiceUi.process_tween(self)
	if twg != null:
		twg.tween_property(glint, "position:x", size.x + 20.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		twg.tween_callback(func() -> void:
			if is_instance_valid(pane):
				pane.queue_free()
		)


func set_loot_pips(remaining: int, total: int) -> void:
	_loot_left = maxi(0, remaining)
	_loot_total = maxi(_loot_left, total)
	if _pips == null:
		return
	for c in _pips.get_children():
		_pips.remove_child(c)
		c.queue_free()
	if _loot_total <= 0:
		_pips.visible = false
		return
	_pips.visible = true
	var show_n: int = mini(_loot_total, 12)
	for i in show_n:
		var pic := TextureRect.new()
		pic.custom_minimum_size = Vector2(28, 28)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = TEXTURE_FILTER_NEAREST
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.texture = _sack
		if i >= _loot_left:
			pic.modulate = Color(0.35, 0.32, 0.28, 0.55)
		_pips.add_child(pic)


func set_reroll(on: bool, label: String) -> void:
	if _reroll == null:
		return
	_reroll.visible = on
	_reroll.text = label


func set_final_item(on: bool) -> void:
	if _final == null:
		return
	# Final Item lives on the Take-row capsule, not on this overlay.
	_final.visible = false
	_final.modulate = Color.WHITE
	if on:
		_final_t = 0.0
		set_process(false)


func _process(delta: float) -> void:
	if not visible:
		set_process(false)
		return
	_aura_t += delta
	_skin_panel(_tier)
	if _final == null or not _final.visible:
		return
	_final_t += delta * 6.0
	var pulse: float = 0.72 + 0.28 * (0.5 + 0.5 * sin(_final_t))
	_final.modulate = Color(1.0, pulse, 0.45, 1.0)


func _metal(tier: int) -> Color:
	return RANK_COLORS.metal(tier)


func _skin_panel(tier: int) -> void:
	var metal: Color = _metal(tier)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1a1410f2")
	sb.border_color = metal
	var breath: float = 0.5 + 0.5 * sin(_aura_t * 2.4)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 14
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(metal.r, metal.g, metal.b, 0.34 + breath * 0.22)
	sb.shadow_size = 14 + int(breath * 8.0)
	sb.shadow_offset = Vector2.ZERO
	add_theme_stylebox_override("panel", sb)
	if _row:
		for c in _row.get_children():
			if c is PickRule:
				(c as PickRule).ink = metal
				c.queue_redraw()
	if _title:
		_title.font_color = metal.lightened(0.12)
	if _hint:
		_hint.font_color = metal


func draft_cards() -> Array:
	var out: Array = []
	if _row == null:
		return out
	for c in _row.get_children():
		out.append(c)
	return out


func _choose(uid: int) -> void:
	_busy = true
	if chosen.get_connections().is_empty():
		_early_pick = [uid]
	else:
		chosen.emit(uid)


## The pick made before anyone was listening, as [uid], or empty. Handed over once.
func take_early_pick() -> Array:
	var out := _early_pick
	_early_pick = []
	return out


func pick_card_id(id: String) -> bool:
	if _busy or not visible:
		return false
	var want: String = id.strip_edges()
	for it in [left_it, right_it]:
		if str(it.get("card_id", "")) != want:
			continue
		_choose(int(it.get("uid", 0)))
		return true
	return false


func play_pick_stamps(chosen_uid: int) -> void:
	## Chosen card gets the wax press. Leftovers get the grey X.
	## Does not change pick rules. Overlay only — not the gate door.
	if not visible or _row == null:
		return
	for c in _row.get_children():
		if c == null or not is_instance_valid(c):
			continue
		if not c.has_method("play_draft_pick_seal"):
			continue
		var card_uid: int = int(c.uid)
		if card_uid == chosen_uid:
			c.play_draft_pick_seal()
		elif c.has_method("show_draft_leftbehind"):
			c.show_draft_leftbehind()
	if get_tree() != null:
		await get_tree().create_timer(0.28).timeout


func take_card(uid: int) -> Control:
	if _row == null:
		return null
	for c in _row.get_children():
		if c == null or not is_instance_valid(c):
			continue
		if not ("uid" in c):
			continue
		if int(c.uid) != uid:
			continue
		var card: Control = c as Control
		if card.has_method("lock_flight_look"):
			card.lock_flight_look()
		card.set_meta("loot_from", card.global_position)
		card.set_meta("loot_size", card.size)
		_row.remove_child(card)
		return card
	return null


func hide_draft() -> void:
	visible = false
	_early_pick.clear()
	scale = Vector2.ONE
	left_it = {}
	right_it = {}
	set_reroll(false, "")
	set_final_item(false)
	set_loot_pips(0, 0)
	set_process(false)
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()


func _mount(card: Control, it: Dictionary) -> void:
	if card == null:
		return
	_row.add_child(card)
	if card.has_signal("picked"):
		card.picked.connect(func() -> void:
			if _busy:
				return
			_choose(int(it.get("uid", 0)))
		)
	if card.has_signal("hovered"):
		card.hovered.connect(func() -> void:
			hovered_item.emit(it, card)
		)
	if card.has_signal("unhovered"):
		card.unhovered.connect(func() -> void:
			unhovered_item.emit()
		)


class PickRule extends Control:
	var ink: Color = Color("f0e6d8")

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(22, 0)
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _draw() -> void:
		var x: float = size.x * 0.5
		var top := Vector2(x, 2.0)
		var bot := Vector2(x, maxf(8.0, size.y - 2.0))
		draw_line(top, bot, Color("100e0c"), 12.0, true)
		draw_line(top, bot, ink, 6.0, true)


## Gold-rim item-card back that covers a draft face until that side's flip.
class ItemBackOverlay extends Control:
	const _OUTLINE := Color("100e0c")
	const _BACK_FILL := Color("1a1410")
	const _METAL := preload("res://scripts/ui/rank_colors.gd").METALS
	var _tier: int = 1
	var _sack: Texture2D

	func setup(tier: int, sack: Texture2D = null) -> void:
		_tier = clampi(tier, 1, 3)
		_sack = sack
		if _sack == null and ResourceLoader.exists("res://assets/dungeon/home/loot_sack_dropped.png"):
			_sack = load("res://assets/dungeon/home/loot_sack_dropped.png")
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, _BACK_FILL, true)
		draw_rect(r, _OUTLINE, false, 2.0)
		var metal: Color = _METAL[clampi(_tier, 1, 3) - 1]
		draw_rect(r.grow(-2.0), metal, false, 4.0)
		if _sack != null:
			var icon := Vector2(64, 64)
			draw_texture_rect(_sack, Rect2((size - icon) * 0.5, icon), false)
