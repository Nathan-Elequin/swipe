extends ScrollContainer
## Fight log. Capsules with nested knock-ons. Hover a row to light up what it named.

signal hover_changed(highlight: Dictionary)

const UX := preload("res://scripts/ux_style.gd")
const KEYWORD_STACK := preload("res://scripts/keyword_stack.gd")
const LOG_WORDS := preload("res://scripts/ui/log_words.gd")

const TAG := {
	"on_click": {"hex": "#E8C36A", "tag": "You"},
	"on_spin": {"hex": "#6EC8E8", "tag": "Spin"},
	"on_item_use": {"hex": "#E07A3D", "tag": "Used"},
	"on_resolve": {"hex": "#F0E6D8", "tag": "Fight"},
	"on_remove_slice": {"hex": "#D19A66", "tag": "Defeated"},
	"on_draft": {"hex": "#8DCB8D", "tag": "Draft"},
	"on_place": {"hex": "#A3BE8C", "tag": "Placed"},
	"on_bribe": {"hex": "#D19A66", "tag": "Bribe"},
	"var": {"hex": "#C9A0FF", "tag": ""},
	"atk": {"hex": "#E06C75", "tag": "Hit"},
	"blk": {"hex": "#6BB3D9", "tag": "Block"},
	"hp": {"hex": "#E8A0A0", "tag": "HP"},
	"discard": {"hex": "#8A8178", "tag": "Gone"},
	"keep": {"hex": "#A3BE8C", "tag": "Kept"},
	"end": {"hex": "#BF616A", "tag": "End"},
}

## Oldest rows drop once the log passes this many lines (capsule headers and
## every nested row count as one line each). The log used to keep every row
## until the run reset, so it kept adding nodes over a run. The plain-text copy
## that F2 feedback reads (`_plain`) is not capped.
const MAX_LINES := 200

var _col: VBoxContainer
var _stack: Array = []
var _line_count: int = 0
var _kw_stack: Control
## Alias of `_kw_stack` so main.gd notify paths that still read `_kw_tip` keep working.
var _kw_tip: Control
var keyword_tips_delay: float = 0.8
var _fitting: bool = false
var _plain: PackedStringArray = PackedStringArray()
var _stick_bottom: bool = true
var _scrolling_us: bool = false


func setup() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	follow_focus = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(_on_leave)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("120f0cb8")
	sb.border_color = Color("3a322b")
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	add_theme_stylebox_override("panel", sb)
	_col = VBoxContainer.new()
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	## Newest row at the bottom, and a short log hugs the bottom edge too: the column
	## fills the panel and packs its rows at the end, so the latest line always sits
	## where the eye lands.
	_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.alignment = BoxContainer.ALIGNMENT_END
	_col.mouse_filter = Control.MOUSE_FILTER_PASS
	_col.add_theme_constant_override("separation", 6)
	add_child(_col)
	resized.connect(_fit_width, CONNECT_DEFERRED)
	var bar: VScrollBar = get_v_scroll_bar()
	if bar != null:
		bar.value_changed.connect(_on_bar_moved)
	_kw_stack = KEYWORD_STACK.new()
	add_child(_kw_stack)
	_kw_stack.setup()
	_kw_tip = _kw_stack
	call_deferred("_mount_hint")
	tree_exiting.connect(_drop_hint)
	visibility_changed.connect(_on_shown_again)
	set_process(false)


## Opening the log again always lands on the newest line.
func _on_shown_again() -> void:
	if not is_visible_in_tree():
		return
	_stick_bottom = true
	_scroll_end()


func clear_all() -> void:
	_stack.clear()
	_plain.clear()
	_line_count = 0
	_stick_bottom = true
	_hide_kw()
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	hover_changed.emit({})


func flush() -> void:
	_stack.clear()


func end_proc() -> void:
	if not _stack.is_empty():
		_stack.pop_back()


func begin_proc(data: Dictionary) -> void:
	var cap := _proc_capsule(data)
	_host().add_child(cap)
	var kids: VBoxContainer = cap.get_meta("kids")
	_stack.append(kids)
	_line_count += 1
	_trim()
	var head: String = str(data.get("title", "")).strip_edges()
	var sub: String = str(data.get("subtitle", "")).strip_edges()
	if sub != "" and head != "":
		_plain.append(_web_safe("%s - %s" % [sub, head]))
	elif head != "":
		_plain.append(_web_safe(head))
	_scroll_end()


func push_line(kind: String, msg: String, highlight: Dictionary = {}) -> void:
	## Players read plain sentences. The plain-text record (`_plain`, read by F2 feedback
	## and the self-tests) keeps the game's own shorthand line.
	var raw: String = _web_safe(msg)
	msg = LOG_WORDS.plain(kind, msg)
	if msg == "":
		_plain.append(raw)
		return
	msg = _web_safe(msg)
	if kind == "on_item_use" and not _stack.is_empty():
		var host: VBoxContainer = _host()
		var titled: String = str(host.get_meta("title", "")).strip_edges().to_lower()
		if titled != "" and titled == _strip_bb(msg).strip_edges().to_lower():
			return
	var row := _leaf_row(kind, msg, highlight)
	_host().add_child(row)
	_line_count += 1
	_trim()
	var info: Dictionary = TAG.get(kind, TAG["var"])
	var tag: String = str(info.get("tag", ""))
	var line: String = ("%s %s" % [tag, _strip_bb(raw)]).strip_edges()
	if line != "":
		_plain.append(line)
	# PR-A #38: new row slides 12px from left + 0.12 fade + 0.2s gold flash on key words.
	_animate_new_row(row, msg)
	_scroll_end()


func _animate_new_row(row: Control, msg: String) -> void:
	if row == null or not is_instance_valid(row):
		return
	var juice := preload("res://scripts/fx/juice_combat.gd")
	if juice.reduce_motion_on(self):
		return
	row.modulate.a = 0.0
	row.position.x = -12.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(row, "modulate:a", 1.0, 0.12)
	tw.tween_property(row, "position:x", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# Gold flash on key combat words.
	var key := false
	var low := msg.to_lower()
	for w in ["defeat", "block", "heal", "poison", "spin", "flee", "slay"]:
		if low.find(w) >= 0:
			key = true
			break
	if key:
		tw.chain().tween_property(row, "modulate", Color(1.15, 1.05, 0.75, 1.0), 0.08)
		tw.tween_property(row, "modulate", Color.WHITE, 0.12)


func dump_plain() -> String:
	return "\n".join(_plain)


## Rows in the log right now (capsule headers plus every nested row).
func line_count() -> int:
	return _line_count


## Drop whole top-level entries, oldest first, until the log is back under
## MAX_LINES. The entry that holds the capsule still being written is kept.
func _trim() -> void:
	while _line_count > MAX_LINES and _col.get_child_count() > 1:
		var oldest: Node = _col.get_child(0)
		if _holds_open_proc(oldest):
			return
		_line_count -= _lines_in(oldest)
		_col.remove_child(oldest)
		oldest.queue_free()


func _lines_in(n: Node) -> int:
	if not n.has_meta("kids"):
		return 1
	var c := 1
	var kids: Variant = n.get_meta("kids")
	if kids is Node and is_instance_valid(kids):
		for ch in (kids as Node).get_children():
			c += _lines_in(ch)
	return c


func _holds_open_proc(n: Node) -> bool:
	for k in _stack:
		if k is Node and is_instance_valid(k) and (k == n or n.is_ancestor_of(k)):
			return true
	return false


func _strip_bb(raw: String) -> String:
	var rx := RegEx.new()
	if rx.compile("\\[/?[^\\]]+\\]") != OK:
		return raw
	return rx.sub(raw, "", true)


func _host() -> VBoxContainer:
	if _stack.is_empty():
		return _col
	var top: Variant = _stack.back()
	if top is VBoxContainer and is_instance_valid(top):
		return top
	_stack.pop_back()
	return _host()


func _proc_capsule(data: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var tier: int = int(data.get("tier", 1))
	var is_item: bool = str(data.get("kind", "")) == "item"
	var item_used: bool = is_item and bool(data.get("used", false))
	var rim: Color = UX.metal(tier) if is_item else Color("e8c36a")
	var ink_s: String = str(data.get("ink", "")).strip_edges()
	if ink_s != "":
		rim = Color(ink_s)
	if is_item and not item_used:
		rim = Color("8a8178")
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1a1410f2")
	sb.border_color = rim
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	p.add_theme_stylebox_override("panel", sb)
	var hl: Dictionary = data.get("highlight", {}) if typeof(data.get("highlight", {})) == TYPE_DICTIONARY else {}
	p.mouse_entered.connect(_on_row_in.bind(hl))
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 4)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(wrap)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(head)
	if is_item:
		var used: bool = bool(data.get("used", false))
		if used:
			head.add_child(_used_stamp())
		var ic: Variant = data.get("icon", null)
		if ic is Texture2D and (ic as Texture2D) != null:
			var pic := TextureRect.new()
			pic.texture = ic as Texture2D
			pic.custom_minimum_size = Vector2(22, 22)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			head.add_child(pic)
		var chip := _item_chip(str(data.get("title", "")), tier)
		var hint: String = str(data.get("hint", "")).strip_edges()
		if hint != "":
			chip.mouse_filter = Control.MOUSE_FILTER_PASS
			chip.mouse_entered.connect(_on_hint.bind(chip, hint, hl))
			chip.mouse_exited.connect(_hide_kw)
		head.add_child(chip)
	else:
		## Wave 2 Batch C-2: monsters + abilities use the same capsule language as items
		## (sprite + metal-rim name chip).
		var mic: Variant = data.get("icon", null)
		if mic is Texture2D and (mic as Texture2D) != null:
			var mpic := TextureRect.new()
			mpic.texture = mic as Texture2D
			mpic.custom_minimum_size = Vector2(22, 22)
			mpic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mpic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			mpic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			mpic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			head.add_child(mpic)
		var owner := str(data.get("subtitle", "")).strip_edges()
		var call_txt: String = str(data.get("title", "")).strip_edges()
		var chip_label: String = call_txt if call_txt != "" else owner
		if owner != "" and call_txt != "" and owner != call_txt:
			chip_label = "%s · %s" % [owner, call_txt]
		var mchip := _item_chip(chip_label if chip_label != "" else "?", tier)
		## Gold rim for ability call names so they still read as monster abilities.
		if call_txt != "":
			var msb: StyleBoxFlat = mchip.get_theme_stylebox("panel") as StyleBoxFlat
			if msb != null:
				msb = msb.duplicate() as StyleBoxFlat
				msb.border_color = Color("e8c36a")
				mchip.add_theme_stylebox_override("panel", msb)
		var mhint: String = str(data.get("hint", "")).strip_edges()
		if mhint != "":
			mchip.mouse_filter = Control.MOUSE_FILTER_PASS
			mchip.mouse_entered.connect(_on_hint.bind(mchip, mhint, hl))
			mchip.mouse_exited.connect(_hide_kw)
		head.add_child(mchip)
		var cause: String = str(data.get("cause", "")).strip_edges()
		if cause != "":
			head.add_child(_cause_stamp(cause))
	var kids := VBoxContainer.new()
	kids.add_theme_constant_override("separation", 3)
	kids.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kids.set_meta("highlight", hl)
	kids.set_meta("title", str(data.get("title", "")))
	wrap.add_child(kids)
	p.set_meta("kids", kids)
	return p


func _used_stamp() -> PanelContainer:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("E07A3D")
	sb.border_color = Color("100e0c")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	chip.add_theme_stylebox_override("panel", sb)
	var lab := Label.new()
	lab.text = "USED"
	lab.add_theme_font_size_override("font_size", 12)
	lab.add_theme_color_override("font_color", Color("100e0c"))
	lab.add_theme_color_override("font_outline_color", Color("f0e6d8"))
	lab.add_theme_constant_override("outline_size", 2)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(lab)
	return chip


func _cause_stamp(cause: String) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var used: bool = cause.to_lower() == "used"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("E07A3D") if used else Color("6EC8E8")
	sb.border_color = Color("100e0c")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	chip.add_theme_stylebox_override("panel", sb)
	var lab := Label.new()
	lab.text = cause.to_upper()
	lab.add_theme_font_size_override("font_size", 11)
	lab.add_theme_color_override("font_color", Color("100e0c"))
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(lab)
	return chip


func _item_chip(name: String, tier: int) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = UX.metal_chip(tier)
	sb.border_color = UX.metal(tier)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	chip.add_theme_stylebox_override("panel", sb)
	var lab := Label.new()
	lab.text = name
	lab.add_theme_font_size_override("font_size", 14)
	lab.add_theme_color_override("font_color", Color("f0e6d8"))
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(lab)
	return chip


func _leaf_row(kind: String, msg: String, highlight: Dictionary) -> HBoxContainer:
	if highlight.is_empty():
		var host: VBoxContainer = _host()
		if host.has_meta("highlight") and typeof(host.get_meta("highlight")) == TYPE_DICTIONARY:
			highlight = host.get_meta("highlight")
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.mouse_entered.connect(_on_row_in.bind(highlight))
	if not _stack.is_empty():
		var arrow := Label.new()
		arrow.text = ">"
		arrow.add_theme_font_size_override("font_size", 13)
		arrow.add_theme_color_override("font_color", Color("8a8178"))
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(arrow)
	var info: Dictionary = TAG.get(kind, TAG["var"])
	var tag: String = str(info.get("tag", ""))
	if tag != "":
		var tlab := Label.new()
		tlab.text = tag
		tlab.add_theme_font_size_override("font_size", 12)
		tlab.add_theme_color_override("font_color", Color(str(info.get("hex", "#C9A0FF"))))
		tlab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tlab)
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("normal_font_size", 13)
	body.add_theme_font_size_override("bold_font_size", 13)
	body.add_theme_color_override("default_color", Color("d8cbb8"))
	body.text = _paint(msg)
	body.meta_underlined = false
	if str(body.text).find("[url=") >= 0:
		body.mouse_filter = Control.MOUSE_FILTER_PASS
		## Word hover highlights the matching card; the line hover opens the stack.
		UxStyle.wire_stack_highlight(body, _kw_stack)
	else:
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_meta("kw_body", body)
	row.mouse_entered.connect(_on_row_kw.bind(body))
	row.add_child(body)
	return row



func _web_safe(t: String) -> String:
	t = t.replace(" → ", " to ")
	t = t.replace("→", " to ")
	t = t.replace(" — ", " - ")
	t = t.replace("—", "-")
	t = t.replace("–", "-")
	t = t.replace("−", "-")
	t = t.replace("↳", ">")
	return t


func _paint(raw: String) -> String:
	var t: String = _web_safe(raw.strip_edges())
	## Already painted (color chip and/or keyword icon). Calling again must be a no-op.
	if t == "" or t.find("[color") >= 0 or t.find("[img") >= 0 or t.find("[url=kw:") >= 0:
		return t
	t = _color_word(t, "ATK", "#E06C75")
	t = _color_word(t, "BLK", "#6BB3D9")
	t = _color_word(t, "HP", "#E8A0A0")
	t = _color_word(t, "Block", "#6BB3D9")
	t = _color_word(t, "Heal", "#7dba7d")
	var out := ""
	var i := 0
	while i < t.length():
		var ch: String = t.substr(i, 1)
		if ch == "+" or ch == "−" or ch == "-":
			var j := i + 1
			while j < t.length() and t.substr(j, 1).is_valid_int():
				j += 1
			if j > i + 1:
				var num: String = t.substr(i, j - i)
				var col := "#7dba7d" if ch == "+" else "#E06C75"
				out += "[color=%s][b]%s[/b][/color]" % [col, num]
				i = j
				continue
		out += ch
		i += 1
	return _link_kws(out)


func _link_kws(t: String) -> String:
	## Same one keyword list as cards and Nib (KeywordDefs.WORDS). A bare "any" stays plain.
	var rx := RegEx.new()
	if rx.compile("(?i)\\b(%s)\\b" % "|".join(KeywordDefs.words())) != OK:
		return t
	var hits: Array = rx.search_all(t)
	var out := t
	for i in range(hits.size() - 1, -1, -1):
		var m: RegExMatch = hits[i]
		## Never rematch stems inside [img]…[/img] paths (kw_attack.png contains "attack").
		if UX.index_inside_bbcode(t, m.get_start(), m.get_end()):
			continue
		var piece: String = m.get_string()
		var id: String = UX.def_id_of(piece)
		if id == "" or piece.strip_edges().to_lower() == "any":
			continue
		var shown_word: String = piece
		if id == "always":
			shown_word = "Always"
		elif id == "unplayable":
			shown_word = "Unplayable"
		var hex: String = UX.UNPLAYABLE if id == "unplayable" else UX.ALWAYS
		var shown: String = UX.chip_bbcode(shown_word, id, hex, false)
		out = out.substr(0, m.get_start()) + shown + out.substr(m.get_end())
	return out


func _color_word(t: String, word: String, hex: String) -> String:
	var needle: String = word
	## Empty needle: String.find("", i) returns i forever and out grows without bound.
	if needle.is_empty():
		return t
	var i: int = 0
	var out := ""
	while true:
		var at: int = t.to_lower().find(needle.to_lower(), i)
		if at < 0:
			out += t.substr(i)
			break
		out += t.substr(i, at - i)
		var shown: String = t.substr(at, needle.length())
		if word == "ATK":
			out += UX.outline_wrap(hex, "[color=%s][b][img=18x18]res://assets/ui/icons/atk_burst_18.png[/img] %s[/b][/color]" % [hex, shown])
		else:
			out += UX.chip(shown, hex)
		var nxt: int = at + needle.length()
		if nxt <= i:
			break
		i = nxt
	return out


func _on_row_in(highlight: Dictionary) -> void:
	hover_changed.emit(highlight)


func _on_row_kw(body: RichTextLabel) -> void:
	## Hovering a log line shows that line's keyword cards (autoshow stack).
	if body == null or _kw_stack == null or not _kw_stack.has_method("show_for_bbcode"):
		return
	var ids: Array = UX.collect_kw_ids(str(body.text))
	if ids.is_empty():
		return
	_kw_stack.show_ids(ids, body, "log", keyword_tips_delay)


func _on_hint(_ctrl: Control, hint: String, highlight: Dictionary) -> void:
	hover_changed.emit(highlight)
	if _kw_stack != null and _kw_stack.has_method("show_for_bbcode"):
		_kw_stack.show_for_bbcode(hint, _ctrl if _ctrl else self, "log")


func _hide_kw() -> void:
	if _kw_stack != null and _kw_stack.has_method("hide_stack"):
		_kw_stack.hide_stack()


func _process(_delta: float) -> void:
	set_process(false)


func _fit_width() -> void:
	if _fitting or _col == null or not is_instance_valid(_col):
		return
	var bar: VScrollBar = get_v_scroll_bar()
	var gutter: float = 24.0
	if bar != null:
		gutter = maxf(bar.size.x + 8.0, 24.0)
	var w: float = maxf(size.x - gutter, 200.0)
	if absf(_col.custom_minimum_size.x - w) < 2.0:
		return
	_fitting = true
	_col.custom_minimum_size.x = w
	_fitting = false


func _on_leave() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if get_global_rect().has_point(get_global_mouse_position()):
		return
	_hide_kw()
	hover_changed.emit({})


func _mount_hint() -> void:
	if _kw_stack == null or not is_instance_valid(_kw_stack):
		return
	## Prefer Main so log parchment cards are not clipped by the scroll panel.
	var host: Node = get_tree().root.get_node_or_null("Main") if is_inside_tree() else null
	if host == null:
		host = get_parent()
	if host == null:
		return
	if _kw_stack.get_parent() != host:
		if _kw_stack.get_parent() != null:
			_kw_stack.get_parent().remove_child(_kw_stack)
		host.add_child(_kw_stack)
	_kw_stack.top_level = true
	_kw_stack.z_index = 141


func _drop_hint() -> void:
	if _kw_stack == null or not is_instance_valid(_kw_stack):
		return
	## Tip is often reparented onto Main. During SceneTree / Main teardown a
	## synchronous remove_child aborts ("Parent node is busy…") and can SIGABRT
	## headless selftests after they already printed OK. Defer the detach.
	var stack: Node = _kw_stack
	_kw_stack = null
	_kw_tip = null
	var p: Node = stack.get_parent()
	if p != null and p != self:
		p.remove_child.call_deferred(stack)
	stack.queue_free.call_deferred()


func _on_bar_moved(v: float) -> void:
	if _scrolling_us:
		return
	var bar: VScrollBar = get_v_scroll_bar()
	if bar == null:
		return
	_stick_bottom = v >= (bar.max_value - bar.page - 12.0)


func _set_scroll(px: int) -> void:
	var bar: VScrollBar = get_v_scroll_bar()
	if bar == null:
		return
	_scrolling_us = true
	scroll_vertical = clampi(px, 0, int(ceili(maxf(0.0, bar.max_value - bar.page))))
	_scrolling_us = false
	_stick_bottom = float(scroll_vertical) >= (bar.max_value - bar.page - 12.0)


func _scroll_end() -> void:
	if not _stick_bottom:
		return
	await get_tree().process_frame
	if not is_inside_tree() or not _stick_bottom:
		return
	var bar := get_v_scroll_bar()
	if bar == null:
		return
	var target: int = int(ceili(maxf(0.0, bar.max_value - bar.page)))
	# PR-A #38: scroll uses EASE_OUT tween.
	var juice := preload("res://scripts/fx/juice_combat.gd")
	if juice.reduce_motion_on(self) or abs(scroll_vertical - target) < 2:
		_set_scroll(target)
		return
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		_set_scroll(int(round(v)))
	, float(scroll_vertical), float(target), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## The rows as players see them, oldest first: [{"text", "depth", "head"}]. A capsule's
## title is a head row; its nested rows sit one depth deeper. The defeat screen reads this
## so the fight can be read after the blackout. `max_n` > 0 keeps only the newest rows.
func shown_lines(max_n: int = 0) -> Array:
	var out: Array = []
	if _col != null:
		for c in _col.get_children():
			_collect_shown(c, 0, out)
	if max_n > 0 and out.size() > max_n:
		out = out.slice(out.size() - max_n)
	return out


func _collect_shown(n: Node, depth: int, out: Array) -> void:
	if n == null or n.is_queued_for_deletion():
		return
	if n.has_meta("kids"):
		var kids: Variant = n.get_meta("kids")
		if kids is Node and is_instance_valid(kids):
			var title: String = str((kids as Node).get_meta("title", "")).strip_edges()
			if title != "":
				out.append({"text": title, "depth": depth, "head": true})
			for ch in (kids as Node).get_children():
				_collect_shown(ch, depth + 1, out)
		return
	var parts: PackedStringArray = PackedStringArray()
	for ch in n.get_children():
		if ch is Label:
			var t: String = (ch as Label).text.strip_edges()
			if t != "" and t != ">":
				parts.append(t)
		elif ch is RichTextLabel:
			var b: String = (ch as RichTextLabel).get_parsed_text().strip_edges()
			if b != "":
				parts.append(b)
	if not parts.is_empty():
		out.append({"text": " ".join(parts), "depth": depth, "head": false})
