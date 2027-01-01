extends PanelContainer
## Direction A parchment keyword card. Replaces the gold capsule, combat-log hint,
## and Rust/Phoenix mini-plate callouts. Public API kept for existing callers.

const KEY_POINTER := preload("res://scripts/keys/key_pointer.gd")
const KeywordDefs := preload("res://scripts/keyword_defs.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const CARD_W := 296.0
const CARD_MIN_H := 96.0
const KEEP_GROW := 16.0
const RAIL_GAP := 24.0
const HOVER_DELAY := 0.8
const OPEN_FADE := 0.12
const CLOSE_FADE := 0.08
## Wave 3 (Nathan, 2026-12-26): the gold blink around a keyword runs three times as fast
## (0.45 s a blink before), and only at the end of a long hover over that keyword. A card
## that opens for any other reason (an item or monster being hovered, a wheel pip, a first
## sighting) opens with no blink at all.
const TEACH_PULSE := 0.15
const TEACH_PULSES := 3
const AURA_TOTAL := TEACH_PULSE * TEACH_PULSES
## A long-hover card is gone this long after the pointer leaves its keyword (must be <= 1 s).
const HOVER_FADE_OUT := 0.2
const PARCHMENT := "res://assets/ui/trophy/parchment_tag.png"
const SEAL_TEX := "res://assets/ui/keyword/kw_card_seal.png"
const STAR_TEX := "res://assets/ui/hud/new_star.png"
const LEADER_DOT := "res://assets/ui/keyword/kw_leader_dot.png"
## Wave 2 Priority 1: keyword tips use GameFonts (Nunito sans).
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")

## Shared across tip instances so only one card shows / one teach runs.
static var _active: WeakRef
static var _teach_queue: Array = []
static var _teach_busy: bool = false
static var _teach_id: String = ""
static var _teach_dismiss_pending: bool = false

var _icon: TextureRect
var _name_lab: Label
var _def: RichTextLabel
var _seal: TextureRect
var _star: TextureRect
var _shadow: NinePatchRect
var _leader: Line2D
var _vbox: VBoxContainer
var _anchor: Control = null
var _anchor_rect := Rect2()
var _kind: String = ""
var _source: String = "" ## monster | item | pip | log | tutorial | cursor
var _pinned: bool = false
var _follow_mouse: bool = false
var _hover_open: bool = false
var _first_sight: bool = false
var _hover_timer: float = -1.0
var _pending_show: Dictionary = {}
var _tween: Tween
var _tutorial_layer: CanvasLayer = null
var _font_title: Font
var _font_body: Font
## Gold teach pulse lives off the card so card modulate.a=0 cannot hide it.
var _teach_halo: Control = null
## The blink at the end of a long keyword hover. `aura_plays` counts them (read by tests).
var _aura_on: bool = false
var aura_plays: int = 0
var _fade_tw: Tween = null
var _fading: bool = false
## When true, this card is one of several in a KeywordStack — do not steal/hide siblings,
## and do not self-dock (the stack owns layout).
var stack_mode: bool = false
var _stack_highlight: bool = false


func setup() -> void:
	visible = false
	z_index = 141
	top_level = true
	## Teach / pin tweens must keep running if the tree pauses.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(CARD_W, CARD_MIN_H)
	_font_title = GAME_FONTS.display()
	_font_body = GAME_FONTS.body()
	if _font_title == null:
		_font_title = ThemeDB.fallback_font
	if _font_body == null:
		_font_body = ThemeDB.fallback_font
	_build_chrome()
	set_process(false)


func _load_font(_path: String) -> Font:
	## Prefer the active GameFonts body; ThemeDB.fallback_font if missing.
	var f: Font = GAME_FONTS.body()
	return f if f != null else ThemeDB.fallback_font


func _build_chrome() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var parch: Texture2D = null
	if ResourceLoader.exists(PARCHMENT):
		parch = load(PARCHMENT) as Texture2D
	_shadow = NinePatchRect.new()
	_shadow.name = "Shadow"
	_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadow.show_behind_parent = true
	_shadow.modulate = Color(0, 0, 0, 0.45)
	_shadow.position = Vector2(0, 4)
	_shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shadow.offset_top = 4
	_shadow.offset_bottom = 4
	if parch:
		_shadow.texture = parch
		_shadow.patch_margin_left = 24
		_shadow.patch_margin_right = 24
		_shadow.patch_margin_top = 24
		_shadow.patch_margin_bottom = 24
	add_child(_shadow)
	var sb := StyleBoxTexture.new()
	if parch:
		sb.texture = parch
		sb.texture_margin_left = 24
		sb.texture_margin_right = 24
		sb.texture_margin_top = 24
		sb.texture_margin_bottom = 24
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 22
	add_theme_stylebox_override("panel", sb)
	_vbox = VBoxContainer.new()
	_vbox.add_theme_constant_override("separation", 10)
	_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vbox)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vbox.add_child(head)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(48, 48)
	_icon.stretch_mode = TextureRect.STRETCH_KEEP
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_icon)
	_name_lab = Label.new()
	_name_lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_lab.add_theme_font_size_override("font_size", 20)
	_name_lab.add_theme_color_override("font_color", Color("4A2F1F"))
	_name_lab.add_theme_constant_override("line_spacing", 6)
	if _font_title:
		_name_lab.add_theme_font_override("font", _font_title)
	_name_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_name_lab)
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color("C9B183")
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vbox.add_child(rule)
	_def = RichTextLabel.new()
	_def.bbcode_enabled = true
	_def.fit_content = true
	_def.scroll_active = false
	_def.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_def.custom_minimum_size = Vector2(CARD_W - 40.0, 0)
	_def.add_theme_font_size_override("normal_font_size", 17)
	_def.add_theme_font_size_override("bold_font_size", 17)
	_def.add_theme_color_override("default_color", Color("4A2F1F"))
	_def.add_theme_constant_override("line_separation", 6)
	if _font_body:
		_def.add_theme_font_override("normal_font", _font_body)
		_def.add_theme_font_override("bold_font", _font_body)
	_def.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vbox.add_child(_def)
	_seal = TextureRect.new()
	_seal.visible = false
	_seal.mouse_filter = Control.MOUSE_FILTER_STOP
	_seal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seal.custom_minimum_size = Vector2(40, 40)
	_seal.stretch_mode = TextureRect.STRETCH_KEEP
	if ResourceLoader.exists(SEAL_TEX):
		_seal.texture = load(SEAL_TEX) as Texture2D
	_seal.gui_input.connect(_on_seal_gui)
	add_child(_seal)
	_star = TextureRect.new()
	_star.visible = false
	_star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_star.custom_minimum_size = Vector2(28, 28)
	_star.stretch_mode = TextureRect.STRETCH_KEEP
	if ResourceLoader.exists(STAR_TEX):
		_star.texture = load(STAR_TEX) as Texture2D
	add_child(_star)
	_leader = Line2D.new()
	_leader.visible = false
	_leader.width = 2.0
	_leader.default_color = Color("E8C36A")
	_leader.texture_mode = Line2D.LINE_TEXTURE_TILE
	if ResourceLoader.exists(LEADER_DOT):
		_leader.texture = load(LEADER_DOT) as Texture2D
	_leader.z_index = -1
	add_child(_leader)
	mouse_entered.connect(_on_card_hover)
	mouse_exited.connect(_on_card_unhover)


func show_def_at_cursor(msg: String, id: String = "") -> void:
	if _pinned_blocks(id):
		return
	_follow_mouse = true
	_source = "cursor"
	show_def(msg, null, id, "cursor")


func show_def_at(rect: Rect2, msg: String = "", id: String = "", source: String = "") -> void:
	if _pinned_blocks(id):
		return
	_follow_mouse = false
	_anchor = null
	_anchor_rect = rect
	_source = source if source != "" else "monster"
	var body: String = msg if msg != "" else KeywordDefs.def_of(id)
	_reveal(body, id, false)


func show_def_hover(msg: String, anchor: Control = null, id: String = "", source: String = "") -> void:
	## Chip hover: 0.8s delay before open (callout / tutorial / pip word hover).
	if stack_mode:
		return
	show_def(msg, anchor, id, source, true)


func show_in_stack(id: String, anchor: Control = null, source: String = "") -> void:
	## Instant fill for KeywordStack — no hover delay, no single-active claim.
	stack_mode = true
	_pinned = false
	_follow_mouse = false
	_hover_timer = -1.0
	_pending_show.clear()
	_anchor = _live_control(anchor)
	_source = source if source != "" else _detect_source(_anchor)
	var kid: String = id.strip_edges().to_lower()
	var t: String = KeywordDefs.def_of(kid)
	if t == "" and kid != "":
		t = KeywordDefs.title_of(kid)
	_reveal(t, kid, false)
	modulate.a = 1.0
	## Receive hover so moving from the inspect onto the def does not dismiss it.
	mouse_filter = Control.MOUSE_FILTER_STOP
	## Stack owns docking; stop self-_place.
	set_process(false)


func set_stack_highlight(on: bool) -> void:
	_stack_highlight = on
	## Soft gold wash on the matching card when a chip word is hovered.
	if on:
		self_modulate = Color(1.08, 1.02, 0.85, 1.0)
	else:
		self_modulate = Color.WHITE


func show_def(msg: String, anchor: Control = null, id: String = "", source: String = "", delayed: bool = false) -> void:
	if _def == null:
		return
	if stack_mode and not delayed:
		## Stack cards are filled via show_in_stack; ignore stray single-card opens.
		pass
	if _is_other_pinned():
		return
	var t: String = msg.strip_edges()
	var kid: String = id.strip_edges().to_lower()
	## While pinned, ignore every other keyword until unpin (click elsewhere / Esc).
	if _pinned and kid != "" and kid != _kind:
		return
	if _pinned and kid == "":
		return
	if t == "" and kid != "":
		t = KeywordDefs.def_of(kid)
	if t == "":
		hide_def()
		return
	_follow_mouse = false
	_anchor = _live_control(anchor)
	_source = source if source != "" else _detect_source(_anchor)
	if _pinned and _kind == kid:
		_reveal(t, kid, false)
		return
	## Hover delay unless teach / pin / already open on same id.
	if not _first_sight and not _pinned and visible and _kind == kid:
		_reveal(t, kid, false)
		return
	if delayed and not _first_sight and not _pinned and not visible and not stack_mode:
		_pending_show = {"msg": t, "id": kid, "anchor": _weak_anchor(anchor), "source": _source}
		_hover_timer = HOVER_DELAY
		_stop_hover_aura()
		set_process(true)
		return
	_reveal(t, kid, false)


func pin_def(msg: String, anchor: Control = null, id: String = "", source: String = "") -> void:
	## Plate inspect uses KeywordStack autoshow — pin is editor / legacy single-card only.
	if stack_mode:
		return
	if _pinned and _kind == id.strip_edges().to_lower():
		unpin()
		return
	_claim_active()
	_pinned = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_first_sight = false
	_hover_timer = -1.0
	_pending_show.clear()
	var kid: String = id.strip_edges().to_lower()
	var t: String = msg.strip_edges()
	if t == "" and kid != "":
		t = KeywordDefs.def_of(kid)
	_anchor = _live_control(anchor)
	_source = source if source != "" else _detect_source(_anchor)
	_reveal(t, kid, false)
	_show_seal(true)


func show_callout(pack: Dictionary, anchor: Control = null, id: String = "") -> void:
	## Direction A: no mini-plate. Open the shared parchment with this id's def,
	## falling back to the callout body text when the id has no keyword-defs row.
	if pack.is_empty():
		hide_def()
		return
	if _pinned_blocks(id):
		return
	var kid: String = id.strip_edges().to_lower()
	var body: String = KeywordDefs.def_of(kid)
	if body == "":
		body = str(pack.get("body", "")).strip_edges()
		var url_rx := RegEx.new()
		if url_rx.compile("\\[url=[^\\]]+\\]|\\[/url\\]") == OK:
			body = url_rx.sub(body, "", true)
	if body == "":
		body = str(pack.get("value", "")).strip_edges()
	show_def(body, anchor, kid if kid != "" else str(pack.get("title", "")).to_lower(), _detect_source(anchor))


## The pointer left the keyword a long hover opened this card for: fade out and go.
## Always done within HOVER_FADE_OUT (well under a second). Nothing lingers.
func fade_def(dur: float = HOVER_FADE_OUT) -> void:
	if _pinned:
		return
	## Still waiting to open (or mid-blink): just call it off.
	if not visible or dur <= 0.0 or not is_inside_tree():
		hide_def()
		return
	if _fading:
		return
	_hover_timer = -1.0
	_pending_show.clear()
	_stop_hover_aura()
	if _tween:
		_tween.kill()
	_fading = true
	_fade_tw = create_tween()
	_fade_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tw.set_ignore_time_scale(true)
	_fade_tw.tween_property(self, "modulate:a", 0.0, minf(dur, 1.0))
	_fade_tw.tween_callback(hide_def)


func is_fading() -> bool:
	return _fading


## True while this very card is the first-sighting card that waits for the player.
func is_teaching() -> bool:
	return _teach_dismiss_pending and visible and _kind != "" and _kind == _teach_id


func hide_def() -> void:
	if _pinned:
		return
	if _fade_tw != null:
		_fade_tw.kill()
		_fade_tw = null
	_fading = false
	_stop_hover_aura()
	if _teach_dismiss_pending and _kind == _teach_id:
		_finish_teach_dismiss()
	_hover_open = false
	_hover_timer = -1.0
	_pending_show.clear()
	_first_sight = false
	_stack_highlight = false
	self_modulate = Color.WHITE
	visible = false
	_anchor = null
	_kind = ""
	_follow_mouse = false
	_source = ""
	stack_mode = false
	if _seal:
		_seal.visible = false
	if _star:
		_star.visible = false
	if _leader:
		_leader.visible = false
	_hide_teach_halo()
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_release_active()


func unpin() -> void:
	_pinned = false
	if _seal:
		_seal.visible = false
	hide_def()


func is_pinned() -> bool:
	return _pinned


func current_id() -> String:
	return _kind


func card_rect() -> Rect2:
	return get_global_rect()


## First-sighting teach entry point. Queues if another teach is running.
func offer_teach(id: String, anchor: Control = null, source: String = "") -> void:
	if _pinned or _is_other_pinned():
		return
	var kid: String = id.strip_edges().to_lower()
	if kid == "" or _has_seen(kid):
		return
	if not KeywordDefs.player_shows(kid) and kid != "phoenix" and kid != "phoenix_egg":
		return
	for q in _teach_queue:
		if str(q.get("id", "")) == kid:
			return
	if _teach_busy and _teach_id == kid:
		return
	_teach_queue.append({"id": kid, "anchor": _weak_anchor(anchor), "source": source})
	_pump_teach()


func notify_player_action() -> void:
	## Spin / Use / Take / Move / outside click — dismisses an open teach.
	if _teach_dismiss_pending and visible and _kind == _teach_id:
		_finish_teach_dismiss()
		hide_def()


func preview_first_sighting(id: String) -> void:
	## Dev editor: play teach for the selected id without touching the save.
	var kid: String = id.strip_edges().to_lower()
	if kid == "":
		return
	_teach_busy = true
	_teach_id = kid
	_teach_dismiss_pending = true
	_first_sight = true
	_pinned = false
	_source = "item"
	_reveal(KeywordDefs.def_of(kid), kid, true)
	_pulse_then_open_star(true)


func keep_out_rect(vp: Vector2 = Vector2.ZERO) -> Rect2:
	var wheel: Node = _wheel()
	if wheel == null:
		return Rect2()
	var c: Vector2 = Vector2.ZERO
	var r: float = 0.0
	if wheel.has_method("_center") and wheel.has_method("_radius"):
		c = wheel.get_global_transform() * wheel.call("_center")
		r = float(wheel.call("_radius")) + KEEP_GROW
	else:
		var wr: Rect2 = (wheel as Control).get_global_rect()
		c = wr.get_center()
		r = maxf(wr.size.x, wr.size.y) * 0.5 + KEEP_GROW
	return Rect2(c.x - r, c.y - r, r * 2.0, r * 2.0)


func intersects_keep_out(card: Rect2, keep: Rect2) -> bool:
	## Circle keep-out approximated by grown bounding rect (spec §3).
	return card.intersects(keep)


func _reveal(msg: String, id: String, teach: bool) -> void:
	_claim_active()
	## Coming back onto the keyword while the card was fading out keeps it.
	if _fade_tw != null:
		_fade_tw.kill()
		_fade_tw = null
	_fading = false
	_stop_hover_aura()
	_kind = id
	_name_lab.text = KeywordDefs.title_of(id) if id != "" else ""
	_name_lab.visible = id != ""
	var icon_path: String = KeywordDefs.card_icon_path(id)
	var icon_tex: Texture2D = null
	if ResourceLoader.exists(icon_path):
		icon_tex = load(icon_path) as Texture2D
	if icon_tex != null:
		_icon.texture = icon_tex
		_icon.visible = true
	else:
		var chip_path: String = KeywordDefs.icon_path(id)
		var chip_tex: Texture2D = null
		if ResourceLoader.exists(chip_path):
			chip_tex = load(chip_path) as Texture2D
		if chip_tex != null:
			_icon.texture = chip_tex
			_icon.visible = true
		else:
			_icon.visible = false
	## Nested keywords inside the card body: bold brown, not hoverable.
	_def.clear()
	_def.append_text(_bold_nested_keywords(msg))
	## Fit full definition — never ellipsize or clip.
	_def.fit_content = true
	_def.scroll_active = false
	_def.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	## Teach shows the star after pulses; hover first-sight keeps it if already open.
	_star.visible = (not teach) and _first_sight
	_seal.visible = _pinned and not stack_mode
	_layout_chrome()
	visible = true
	## Teach starts hidden; pulses then fade the card in.
	modulate.a = 0.0 if teach else 1.0
	reset_size()
	if not stack_mode:
		_place()
		set_process(true)
	_hover_open = true


func _bold_nested_keywords(raw: String) -> String:
	var t: String = raw.strip_edges()
	if t == "":
		return ""
	## Strip any accidental urls; bold known keyword stems in brown.
	var rx := RegEx.new()
	if rx.compile("\\[url=[^\\]]+\\]|\\[/url\\]") == OK:
		t = rx.sub(t, "", true)
	var word_rx := RegEx.new()
	if word_rx.compile("(?i)\\b(flee|spin|poison|decay|shroud|always|swap|loaded|unplayable|rust|exhaustion|gaze|petrify|freeze|frozen|curse|toll|hex|marked|defeated|across|move|eject|any)\\b") != OK:
		return t
	var hits: Array = word_rx.search_all(t)
	var out := t
	for i in range(hits.size() - 1, -1, -1):
		var m: RegExMatch = hits[i]
		var w: String = m.get_string()
		out = out.substr(0, m.get_start()) + "[b][color=#7A4E2B]%s[/color][/b]" % w + out.substr(m.get_end())
	return out


func _layout_chrome() -> void:
	if _seal:
		_seal.position = Vector2(-12, -12)
		_seal.size = Vector2(40, 40)
	if _star:
		_star.position = Vector2(CARD_W - 24.0, -4.0)
		_star.size = Vector2(28, 28)


func _process(delta: float) -> void:
	if _hover_timer >= 0.0:
		_hover_timer -= delta
		if _hover_timer <= 0.0:
			_hover_timer = -1.0
			_stop_hover_aura()
			if not _pending_show.is_empty():
				var p: Dictionary = _pending_show.duplicate()
				_pending_show.clear()
				_anchor = _live_control(p.get("anchor"))
				_source = str(p.get("source", ""))
				## First time this keyword is read: the card wears its star, once.
				var pid: String = str(p.get("id", ""))
				var fresh: bool = pid != "" and is_inside_tree() and _cabin() != null and not _has_seen(pid)
				_first_sight = fresh
				_reveal(str(p.get("msg", "")), pid, false)
				_fade_open()
				if fresh:
					_mark_seen(pid)
					_pop_star()
		elif _hover_timer <= AURA_TOTAL and not _pending_show.is_empty():
			## The pointer has rested on the keyword: blink around it, then open.
			_drive_hover_aura(AURA_TOTAL - _hover_timer, _pending_show)
		return
	if not visible:
		set_process(false)
		return
	## KeywordStack owns docking for stack members.
	if stack_mode:
		return
	_place()


func _fade_open() -> void:
	## Do not kill a teach tween mid-chain — use a separate open tween.
	var open_tw: Tween = JuiceUi.scale_open_back(self, self, 0.96, 6.0, maxf(OPEN_FADE, 0.18))
	if open_tw == null:
		modulate.a = 1.0
		scale = Vector2.ONE
		return
	_tween = open_tw


func _place() -> void:
	if stack_mode:
		return
	reset_size()
	var sz: Vector2 = get_combined_minimum_size()
	sz.x = CARD_W
	sz.y = maxf(sz.y, CARD_MIN_H)
	size = sz
	var vp := Vector2(1680, 1040)
	if is_inside_tree():
		var got: Vector2 = get_viewport_rect().size
		if got.x >= 8.0:
			vp = got
	var keep: Rect2 = keep_out_rect(vp)
	var hotbar: Rect2 = _hotbar_rect()
	var rail_x: float = maxf(keep.end.x if keep.size.x > 0.0 else 0.0, hotbar.end.x if hotbar.size.x > 0.0 else 0.0) + RAIL_GAP
	if rail_x < RAIL_GAP + 8.0:
		rail_x = maxf(vp.x * 0.72, 1252.0)
	var clamp_r := Rect2(24, 24, maxf(vp.x - 48.0, 100.0), maxf(vp.y - 48.0, 100.0))
	var anchor := _anchor_global()
	var pos: Vector2
	if _source == "item" and anchor.size.x > 0.0:
		pos = Vector2(anchor.end.x, anchor.position.y)
		pos.y = clampf(pos.y, clamp_r.position.y, maxf(clamp_r.position.y, clamp_r.end.y - sz.y))
		if pos.x + sz.x > clamp_r.end.x:
			pos.x = maxf(clamp_r.position.x, clamp_r.end.x - sz.x)
	else:
		var candidates: Array = _dock_candidates(anchor, sz, keep, rail_x, vp)
		pos = _first_fit(candidates, sz, keep, clamp_r)
	## A tooltip never covers the thing it explains (the keyword's own box or card).
	if not _follow_mouse and _anchor != null and is_instance_valid(_anchor) and anchor.size.x >= 8.0 and anchor.size.x < vp.x * 0.9:
		pos = preload("res://scripts/ui/tooltip_clamp.gd").keep_off(vp, pos, sz, [anchor], 8.0, 24.0)
	global_position = pos
	size = sz
	_layout_chrome()
	_update_leader(anchor, pos, sz)
	if OS.is_debug_build() and keep.size.x > 0.0:
		var card := Rect2(pos, sz)
		if intersects_keep_out(card, keep):
			push_warning("KeywordTip overlaps wheel keep-out: %s vs %s" % [card, keep])


func _anchor_global() -> Rect2:
	if _follow_mouse:
		var mouse: Vector2 = KEY_POINTER.global(self)
		return Rect2(mouse + Vector2(14, 10), Vector2(12, 12))
	if _anchor != null and is_instance_valid(_anchor) and _anchor.visible:
		var r: Rect2 = _anchor.get_global_rect()
		if r.size.x < 8.0:
			r.size = _anchor.get_combined_minimum_size()
		return r
	if _anchor_rect.size.x > 0.0:
		return _anchor_rect
	var mouse2: Vector2 = KEY_POINTER.global(self)
	return Rect2(mouse2, Vector2(12, 12))


func _dock_candidates(anchor: Rect2, sz: Vector2, keep: Rect2, rail_x: float, vp: Vector2) -> Array:
	var out: Array = []
	match _source:
		"monster":
			out.append(Vector2(anchor.end.x - sz.x, anchor.end.y + 8.0))
			out.append(Vector2(anchor.position.x, anchor.position.y - 8.0 - sz.y))
			out.append(Vector2(rail_x, 24.0))
		"item":
			## Top-left of the parchment hugs the inspect plate's top-right corner.
			out.append(Vector2(anchor.end.x, anchor.position.y))
			out.append(Vector2(anchor.end.x + 12.0, anchor.position.y))
			out.append(Vector2(anchor.position.x, anchor.position.y - 8.0 - sz.y))
			out.append(Vector2(anchor.end.x - sz.x, anchor.position.y - 8.0 - sz.y))
			out.append(Vector2(anchor.position.x - 12.0 - sz.x, anchor.position.y))
			out.append(Vector2(rail_x, clamp(anchor.position.y, 24.0, vp.y - 24.0 - sz.y)))
		"pip":
			out.append(Vector2(rail_x, clampf(anchor.position.y - 40.0, 24.0, maxf(24.0, vp.y - 24.0 - sz.y))))
		"log":
			out.append(Vector2(24.0, anchor.end.y + 6.0))
			out.append(Vector2(24.0, anchor.position.y - 6.0 - sz.y))
		"tutorial":
			out.append(Vector2(anchor.position.x + 124.0, anchor.end.y + 12.0))
			out.append(Vector2(anchor.position.x + 124.0, anchor.position.y - 12.0 - sz.y))
		_:
			out.append(Vector2(anchor.end.x + 8.0, anchor.position.y))
			out.append(Vector2(anchor.position.x - 8.0 - sz.x, anchor.position.y))
			out.append(Vector2(rail_x, 24.0))
	## Always offer the rail as last resort.
	out.append(Vector2(rail_x, 24.0))
	out.append(Vector2(rail_x, clampf(anchor.position.y, 24.0, maxf(24.0, vp.y - 24.0 - sz.y))))
	return out


func _first_fit(candidates: Array, sz: Vector2, keep: Rect2, clamp_r: Rect2) -> Vector2:
	for c in candidates:
		var p: Vector2 = c
		p.x = clampf(p.x, clamp_r.position.x, clamp_r.end.x - sz.x)
		p.y = clampf(p.y, clamp_r.position.y, clamp_r.end.y - sz.y)
		var card := Rect2(p, sz)
		if keep.size.x > 0.0 and intersects_keep_out(card, keep):
			continue
		return p
	## Forced: push to rail right of keep-out.
	var forced := Vector2(keep.end.x + RAIL_GAP if keep.size.x > 0.0 else clamp_r.position.x, clamp_r.position.y)
	forced.x = clampf(forced.x, clamp_r.position.x, clamp_r.end.x - sz.x)
	forced.y = clampf(forced.y, clamp_r.position.y, clamp_r.end.y - sz.y)
	return forced


func _update_leader(anchor: Rect2, pos: Vector2, sz: Vector2) -> void:
	if _leader == null:
		return
	if _source != "pip":
		_leader.visible = false
		return
	_leader.visible = true
	_leader.clear_points()
	var a: Vector2 = Vector2(anchor.end.x, anchor.get_center().y) - pos
	var b: Vector2 = Vector2(0.0, 16.0 + 24.0) ## mid-head of card in local space
	_leader.add_point(a)
	_leader.add_point(b)


func _detect_source(anchor: Control) -> String:
	if anchor == null:
		return "cursor"
	if str(anchor.get("plate_kind")) == "item" or str(anchor.get("edit_kind")) == "item":
		return "item"
	if str(anchor.get("plate_kind")) == "monster" or str(anchor.get("edit_kind")) == "monster":
		return "monster"
	var n: Node = anchor
	while n != null:
		var nm: String = n.get_class()
		var sn: String = str(n.name).to_lower()
		var path: String = str(n.get_script().resource_path) if n.get_script() else ""
		if path.ends_with("combat_log.gd") or sn.find("combatlog") >= 0 or sn.find("combat_log") >= 0:
			return "log"
		if path.ends_with("tutorial_guide.gd") or sn.find("tutorial") >= 0:
			return "tutorial"
		if path.ends_with("hover_panel.gd"):
			var pk: String = str(n.get("edit_kind"))
			if pk == "item":
				return "item"
			if pk == "monster":
				return "monster"
		n = n.get_parent()
	return "monster"


func _wheel() -> Node:
	## Main.wheel is the monster Array — keep-out needs the BossWheel Control (wheel_view).
	if not is_inside_tree():
		return null
	var main: Node = get_tree().root.get_node_or_null("Main")
	if main != null:
		var wv: Variant = main.get("wheel_view")
		if wv is Node:
			return wv as Node
	## Fallback: locate boss_wheel.gd by script path (node is often unnamed).
	var stack: Array = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var scr: Script = n.get_script()
		if scr != null and str(scr.resource_path).ends_with("boss_wheel.gd"):
			return n
		for c in n.get_children():
			stack.append(c)
	return null


func _hotbar_rect() -> Rect2:
	var main: Node = get_tree().root.get_node_or_null("Main") if is_inside_tree() else null
	if main == null:
		return Rect2()
	for key in ["hotbar", "item_bar", "hand_row"]:
		var n: Variant = main.get(key) if key in main else null
		if n is Control and (n as Control).visible:
			return (n as Control).get_global_rect()
	return Rect2()


func _has_seen(id: String) -> bool:
	var cabin: Node = _cabin()
	if cabin != null and cabin.has_method("has_seen_keyword"):
		return bool(cabin.call("has_seen_keyword", id))
	return false


func _mark_seen(id: String) -> void:
	var cabin: Node = _cabin()
	if cabin != null and cabin.has_method("mark_keyword_seen"):
		cabin.call("mark_keyword_seen", id)


func _cabin() -> Node:
	var main: Node = get_tree().root.get_node_or_null("Main") if is_inside_tree() else null
	if main != null and main.get("home_cabin") != null:
		return main.get("home_cabin")
	return null


func _pump_teach() -> void:
	if _teach_busy or _teach_queue.is_empty():
		return
	if not is_inside_tree() or not is_instance_valid(self):
		return
	var job: Dictionary = _teach_queue.pop_front()
	var kid: String = str(job.get("id", ""))
	if kid == "" or _has_seen(kid):
		call_deferred("_pump_teach")
		return
	_teach_busy = true
	_teach_id = kid
	_teach_dismiss_pending = true
	_first_sight = true
	_pinned = false
	## The hover Control may have been freed (inspect rebuild, Spin, scene swap)
	## before this deferred pump. Typed `_anchor: Control` cannot take a dead Object.
	_anchor = _live_control(job.get("anchor"))
	_source = str(job.get("source", ""))
	if _source == "":
		_source = _detect_source(_anchor)
	_reveal(KeywordDefs.def_of(kid), kid, true)
	_pulse_then_open_star()


func _weak_anchor(anchor: Variant) -> Variant:
	var live: Control = _live_control(anchor)
	return weakref(live) if live != null else null


func _live_control(v: Variant) -> Control:
	if v is WeakRef:
		v = (v as WeakRef).get_ref()
	if v == null or not is_instance_valid(v) or not (v is Control):
		return null
	return v as Control


## The blink at the end of a long hover over a keyword. `t` runs 0..AURA_TOTAL.
func _drive_hover_aura(t: float, pending: Dictionary) -> void:
	if not is_inside_tree() or JuiceUi.reduce_motion_enabled(self):
		return
	if not _aura_on:
		_aura_on = true
		aura_plays += 1
		## The ring looks for the keyword's word inside the box being hovered.
		_anchor = _live_control(pending.get("anchor"))
		_kind = str(pending.get("id", ""))
		var halo0: Control = _ensure_teach_halo()
		halo0.visible = true
	_sync_teach_halo_rect()
	if _teach_halo != null and is_instance_valid(_teach_halo):
		var phase: float = fposmod(t, TEACH_PULSE) / TEACH_PULSE
		_teach_halo.modulate = Color("E8C36A", sin(phase * PI))


func _stop_hover_aura() -> void:
	if not _aura_on:
		return
	_aura_on = false
	_hide_teach_halo()
	if not visible:
		_kind = ""


func aura_showing() -> bool:
	return _teach_halo != null and is_instance_valid(_teach_halo) and _teach_halo.visible and (_aura_on or _teach_halo.modulate.a > 0.01)


func _pulse_then_open_star(with_aura: bool = false) -> void:
	## The card fades in with its new_star. No gold blink here: that belongs to a long
	## hover over a keyword and nothing else (Wave 3). `with_aura` is for the keyword
	## editor's preview, which shows the blink on request.
	## Tweens use TWEEN_PAUSE_PROCESS so they run while the tree is paused.
	if _tween:
		_tween.kill()
	if not is_inside_tree():
		## Wait to be put on screen; asking again with call_deferred would never end.
		if not tree_entered.is_connected(_pulse_then_open_star):
			tree_entered.connect(_pulse_then_open_star, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		return
	modulate.a = 0.0
	visible = true
	_star.visible = false
	if not with_aura:
		_hide_teach_halo()
		_fade_open()
		_pop_star()
		return
	var halo: Control = _ensure_teach_halo()
	_sync_teach_halo_rect()
	halo.visible = true
	halo.modulate = Color("E8C36A", 0.0)
	_tween = JuiceUi.sine_alpha_pulses(self, halo, TEACH_PULSES, TEACH_PULSE)
	if _tween == null:
		_hide_teach_halo()
		call_deferred("_fade_open")
		call_deferred("_pop_star")
		return
	_tween.tween_callback(_hide_teach_halo)
	_tween.tween_callback(_fade_open)
	_tween.tween_callback(_pop_star)


func _halo_host() -> Node:
	## Prefer Main so the halo paints with the fight HUD, not under card alpha.
	## Never parent under this card — card modulate.a=0 would hide the pulse.
	if not is_inside_tree():
		return null
	var main: Node = get_tree().root.get_node_or_null("Main")
	if main != null:
		return main
	var p: Node = get_parent()
	if p == null:
		return null
	## Window/Viewport is a poor Control host in headless; use a sibling layer.
	var existing: Node = p.get_node_or_null("KeywordTeachHaloHost")
	if existing != null:
		return existing
	var host := Control.new()
	host.name = "KeywordTeachHaloHost"
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.z_index = 142
	host.process_mode = Node.PROCESS_MODE_ALWAYS
	p.add_child(host)
	return host


func _chip_pulse_rect() -> Rect2:
	## Spec §4: pulses play on the chip or wheel pip being taught.
	var r := Rect2()
	## Wave 1: when the anchor is a whole hover box, ring the keyword word inside it,
	## not the entire box (that stretched a 16 px halo into a huge pixel smear).
	var word_r: Rect2 = Rect2()
	if _anchor != null and is_instance_valid(_anchor) and _anchor.visible:
		var ar: Rect2 = _anchor.get_global_rect()
		## has_meta first — get_meta(…, null) still errors in 4.7 when the key is absent.
		if _anchor.has_meta("kw_word_host"):
			var host: Variant = _anchor.get_meta("kw_word_host")
			if host is Control and is_instance_valid(host):
				word_r = _keyword_word_rect(host as Control, _kind)
		elif ar.size.x > 140.0 or ar.size.y > 64.0:
			word_r = _keyword_word_rect(_anchor, _kind)
	if word_r.size.x > 1.0:
		r = word_r
	elif _anchor != null and is_instance_valid(_anchor) and _anchor.visible:
		r = _anchor.get_global_rect()
		if r.size.x < 8.0:
			r.size = _anchor.get_combined_minimum_size()
		if r.size.x > 140.0 or r.size.y > 64.0:
			## No word found: a small ring on the box's top-right corner, where the
			## keyword cards dock, never a halo over the whole box.
			r = Rect2(Vector2(r.end.x - 44.0, r.position.y + 4.0), Vector2(40.0, 26.0))
	elif _anchor_rect.size.x > 0.0:
		r = _anchor_rect
	else:
		## Preview / no chip: a chip-sized pad beside the docked card.
		var card := get_global_rect()
		if card.size.x < 8.0:
			card = Rect2(Vector2(200, 200), Vector2(CARD_W, CARD_MIN_H))
		r = Rect2(card.position + Vector2(-56, 8), Vector2(48, 32))
	## Ring margins (a few px) and a readable minimum.
	r = r.grow(4.0 if word_r.size.x > 1.0 else 8.0)
	if r.size.x < 36.0 or r.size.y < 28.0:
		var c: Vector2 = r.get_center()
		var w: float = maxf(r.size.x, 36.0)
		var h: float = maxf(r.size.y, 28.0)
		r = Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h))
	return r


## The on-screen rect of a keyword's word inside a hover box's text, or an empty rect.
func _keyword_word_rect(box: Control, kid: String) -> Rect2:
	if kid == "":
		return Rect2()
	var tag: String = "[url=kw:%s" % kid
	var strip := RegEx.create_from_string("\\[[^\\]]*\\]")
	var stack: Array = [box]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is RichTextLabel) or not (n as RichTextLabel).is_visible_in_tree():
			continue
		var rtl: RichTextLabel = n
		var bb: String = rtl.text
		var parsed: String = rtl.get_parsed_text()
		var word: String = ""
		var idx: int = -1
		var at: int = bb.find(tag)
		if at >= 0:
			var open_end: int = bb.find("]", at)
			var close: int = bb.find("[/url]", open_end)
			if open_end < 0 or close < 0:
				continue
			word = strip.sub(bb.substr(open_end + 1, close - open_end - 1), "", true).strip_edges()
			idx = parsed.find(word) if word != "" else -1
		else:
			## Card ability lines carry the keyword as plain words (no link tag).
			var title: String = KeywordDefs.title_of(kid).strip_edges()
			if title != "":
				idx = parsed.findn(title)
				if idx >= 0:
					word = parsed.substr(idx, title.length())
		if idx < 0:
			continue
		var line: int = rtl.get_character_line(idx)
		var rng: Vector2i = rtl.get_line_range(line)
		var font: Font = rtl.get_theme_font("normal_font")
		var fs: int = rtl.get_theme_font_size("normal_font_size")
		if font == null:
			continue
		var pre_w: float = font.get_string_size(parsed.substr(rng.x, maxi(0, idx - rng.x)), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var word_w: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var line_w: float = float(rtl.get_line_width(line))
		var x0: float = 0.0
		if rtl.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER or bb.begins_with("[center]"):
			x0 = maxf(0.0, (rtl.size.x - line_w) * 0.5)
		elif rtl.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT or bb.begins_with("[right]"):
			x0 = maxf(0.0, rtl.size.x - line_w)
		var local := Rect2(Vector2(x0 + pre_w, rtl.get_line_offset(line)), Vector2(word_w, float(rtl.get_line_height(line))))
		var xf: Transform2D = rtl.get_global_transform()
		return Rect2(xf * local.position, local.size * xf.get_scale())
	return Rect2()


func _sync_teach_halo_rect() -> void:
	if _teach_halo == null or not is_instance_valid(_teach_halo):
		return
	var r: Rect2 = _chip_pulse_rect()
	_teach_halo.global_position = r.position
	_teach_halo.size = r.size


func _hide_teach_halo() -> void:
	if _teach_halo == null or not is_instance_valid(_teach_halo):
		return
	_teach_halo.visible = false
	_teach_halo.modulate.a = 0.0


func _free_teach_halo() -> void:
	if _teach_halo != null and is_instance_valid(_teach_halo):
		_teach_halo.queue_free()
	_teach_halo = null


func _ensure_teach_halo() -> Control:
	## Drop a leftover child halo from older builds (would inherit card alpha).
	var legacy: Node = get_node_or_null("TeachHalo")
	if legacy != null:
		remove_child(legacy)
		legacy.queue_free()
	if _teach_halo != null and is_instance_valid(_teach_halo):
		var host: Node = _halo_host()
		if host != null and _teach_halo.get_parent() != host:
			_teach_halo.reparent(host)
		_sync_teach_halo_rect()
		return _teach_halo
	## Wave 1: a clean, thin, rounded gold ring drawn in code (anti-aliased), instead of
	## the 16 px pixel halo texture stretched over the box.
	var halo := Panel.new()
	halo.name = "TeachHalo"
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.top_level = true
	halo.z_index = 142
	halo.process_mode = Node.PROCESS_MODE_ALWAYS
	halo.modulate = Color("E8C36A", 0.0)
	halo.visible = false
	var ring := StyleBoxFlat.new()
	ring.bg_color = Color(1, 1, 1, 0.08)
	ring.border_color = Color.WHITE
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(9)
	ring.shadow_color = Color(1, 1, 1, 0.25)
	ring.shadow_size = 3
	ring.anti_aliasing = true
	halo.add_theme_stylebox_override("panel", ring)
	var host2: Node = _halo_host()
	if host2 != null:
		host2.add_child(halo)
	else:
		add_child(halo)
	_teach_halo = halo
	if not tree_exiting.is_connected(_free_teach_halo):
		tree_exiting.connect(_free_teach_halo)
	_sync_teach_halo_rect()
	return halo


func _pop_star() -> void:
	if _star == null:
		return
	_star.visible = true
	_star.scale = Vector2.ZERO
	_star.pivot_offset = Vector2(14, 14)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_star, "scale", Vector2(1.2, 1.2), 0.15)
	tw.tween_property(_star, "scale", Vector2.ONE, 0.10)


func _finish_teach_dismiss() -> void:
	if _teach_id != "":
		_mark_seen(_teach_id)
	_teach_dismiss_pending = false
	_teach_busy = false
	_teach_id = ""
	_first_sight = false
	if _star:
		_star.visible = false
	_hide_teach_halo()
	call_deferred("_pump_teach")


func _claim_active() -> void:
	## Stack members share the screen — never hide sibling parchment cards.
	if stack_mode:
		return
	var prev: Object = _active.get_ref() if _active != null else null
	if prev != null and prev != self and prev.has_method("hide_def"):
		if bool(prev.get("_pinned")):
			prev.call("unpin")
		else:
			prev.set("_pinned", false)
			prev.call("hide_def")
	_active = weakref(self)


func _release_active() -> void:
	var cur: Object = _active.get_ref() if _active != null else null
	if cur == self:
		_active = null


func _is_other_pinned() -> bool:
	var cur: Object = _active.get_ref() if _active != null else null
	if cur != null and cur != self and bool(cur.get("_pinned")):
		return true
	return false


func _pinned_blocks(id: String) -> bool:
	if not _pinned:
		return false
	var kid: String = id.strip_edges().to_lower()
	return kid != _kind


func _on_card_hover() -> void:
	_hover_open = true


func _on_card_unhover() -> void:
	if _pinned or _teach_dismiss_pending:
		return
	## Close shortly after leaving both chip and card — chip unhover already calls hide_def.
	if stack_mode and is_inside_tree():
		var main: Node = get_tree().root.get_node_or_null("Main")
		if main != null and main.has_method("_on_item_unhovered"):
			main.call_deferred("_on_item_unhovered")


func _on_seal_gui(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		unpin()


func _show_seal(on: bool) -> void:
	if _seal == null:
		return
	_seal.visible = on
	if on:
		_seal.scale = Vector2.ZERO
		_seal.pivot_offset = Vector2(20, 20)
		var tw := create_tween()
		tw.tween_property(_seal, "scale", Vector2(1.15, 1.15), 0.08)
		tw.tween_property(_seal, "scale", Vector2.ONE, 0.04)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _pinned:
			unpin()
			get_viewport().set_input_as_handled()
		elif _teach_dismiss_pending:
			notify_player_action()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _pinned and not get_global_rect().has_point(event.position):
			unpin()
		elif _teach_dismiss_pending and not get_global_rect().has_point(event.position):
			notify_player_action()
