extends ColorRect
## Playtest commitment OFF-RAMP feedback panel (slice 3).
## 4-page wizard: fun rating → text grid → buy/friend → email + Send / Go deeper.
## Quick / deeper milestones only. Big victory screen is slice 4.

signal send_wanted(payload: Dictionary)
signal action_wanted(action: String) ## keep | deeper | done | skip | tier

const COPY := preload("res://scripts/player_copy.gd")
const FOLLOW := preload("res://scripts/ui/follow_itch.gd")
const UX := preload("res://scripts/ux_style.gd")
const PARCHMENT := preload("res://scripts/ui/parchment_card.gd")
## Polish: shared pop-up look (wood-framed parchment + plank buttons). Colours only, no copy change.
const INK := Color("3a2414")
const INK_SOFT := Color("6b4a2c")
const INK_GOLD := Color("6e4a12")
const OK_INK := Color("3d6b3d")
const ERR_INK := Color("9a3f14")
const C := preload("res://scripts/playtest_commitment.gd")

const COL_BG := Color("100e0ce8")
const COL_PANEL := Color("1a1410f5")
const COL_BORDER := Color("e8c36a")
const COL_TITLE := Color("e8c36a")
const COL_BODY := Color("f4ede3")
const COL_MUTED := Color("b6a78e")
const COL_OK := Color("8dcb8d")
const COL_ERR := Color("e07a3d")
const COL_RATE_ON := Color("f7d58c")
const COL_RATE_OFF := Color("30261a")

const PANEL_W := 720.0
const PAGE_COUNT := 4

var _milestone: String = ""
var _tier: int = C.TIER_NONE
var _ctx: Dictionary = {}
var _rating: int = 0
var _busy: bool = false
var _mode: String = "form" ## form | thanks
var _page: int = 1

var _wrap: CenterContainer
var _panel: PanelContainer
var _form: VBoxContainer
var _thanks: VBoxContainer
var _header: Label
var _line: Label
var _page_host: Control
var _pages: Array = [] ## page 1..4 roots
var _rating_row: HBoxContainer
var _rate_btns: Array = []
var _q_labels: Array = []
var _q_edits: Array = []
var _else_edit: TextEdit ## alias of the 4th grid box (Anything else)
var _status: Label
var _btn_send: Button
var _btn_keep: Button ## hidden; kept for send-first / thanks dismiss wiring
var _btn_deeper: Button
var _btn_done: Button ## hidden on form; optional secondary
var _btn_skip: Button
var _btn_tier: Button
var _btn_back: Button
var _btn_next: Button
var _btn_thanks_ok: Button
var _thanks_body: Label
var _thanks_carrot: Label
var _arm: float = 0.0
var _price: String = "" ## "" | no | 5 | 10 | 15 | 20+
var _friend: String = "" ## "" | yes | maybe | no
var _extra_box: VBoxContainer
var _pick_edit: TextEdit ## unused; kept null-safe for older selftests
var _price_btns: Dictionary = {}
var _friend_btns: Dictionary = {}
var _email_edit: LineEdit
var _thanks_email_row: VBoxContainer
var _thanks_email_edit: LineEdit
var _thanks_email_send: Button
var _thanks_status: Label
var _scroll: ScrollContainer
## Typed answers are never thrown away: Go deeper / I'm done send them first.
var _after_send: String = "" ## action to run once the send comes back
var _sent_sig: String = ""
var _failed_sig: String = ""
var _email_sent: String = ""
var _busy_t: float = 0.0
var _nav_row: HBoxContainer
var _action_row: HBoxContainer

const PRICE_IDS := ["no", "5", "10", "15", "20+"]
const PRICE_FALLBACK := {"no": "No", "5": "$5", "10": "$10", "15": "$15", "20+": "$20 or more"}
const FRIEND_IDS := ["yes", "maybe", "no"]
const FRIEND_FALLBACK := {"yes": "Yes", "maybe": "Maybe", "no": "No"}
## Semantic answer keys (stable for telemetry). Labels come from copy / fallbacks.
const GRID_KEYS := ["most_fun", "confused", "want_more", "else"]
const GRID_LABEL_KEYS := [
	"playtest.offramp.grid.most_fun",
	"playtest.offramp.grid.confused",
	"playtest.offramp.grid.want_more",
	"playtest.offramp.else",
]
const GRID_LABEL_FALLBACKS := ["Most fun", "Confused", "Want more of", "Anything else"]


func setup() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = COL_BG
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 142
	visible = false
	name = "playtest_offramp"
	add_to_group("playtest_offramp")
	add_to_group("playtest_feedback") ## blocks F2 / Space / M via PlaytestUx.feedback_open
	## Opt-in for key_scan / ModalDim — milestone offramp is a real modal.
	add_to_group("key_modal")
	_build()


func open_offramp(milestone: String, context: Dictionary = {}) -> void:
	_milestone = str(milestone).strip_edges().to_lower()
	if _milestone != C.M_QUICK and _milestone != C.M_DEEPER:
		## Big is slice 4 — never open this panel for it.
		return
	_ctx = context.duplicate(true) if typeof(context) == TYPE_DICTIONARY else {}
	_tier = clampi(int(_ctx.get("tier", C.TIER_NONE)), C.TIER_NONE, C.TIER_BIG)
	_rating = 0
	_price = ""
	_friend = ""
	_after_send = ""
	_sent_sig = ""
	_failed_sig = ""
	_email_sent = ""
	_busy = false
	_mode = "form"
	_page = 1
	_arm = 0.2
	_status.text = ""
	_status.add_theme_color_override("font_color", OK_INK)
	_apply_copy()
	_paint_rating()
	_paint_choices()
	_clear_edits()
	_extra_box.visible = true
	_form.visible = true
	_scroll.visible = true
	_thanks.visible = false
	_scroll.scroll_vertical = 0
	_btn_deeper.visible = _tier < C.TIER_BIG
	_btn_send.disabled = false
	visible = true
	move_to_front()
	## The ranking maker is offered here, at the Cavern, not to every visitor at the start.
	_btn_tier.visible = _milestone == C.M_DEEPER
	_btn_tier.text = COPY.text("playtest.offramp.rank", "Rank the items and monsters")
	_show_page(1)


func close_panel() -> void:
	visible = false
	_busy = false
	_mode = "form"


func show_result(ok: bool, detail: String) -> void:
	_busy = false
	if _mode == "thanks":
		## The goodbye's email box.
		_thanks_status.add_theme_color_override("font_color", OK_INK if ok else ERR_INK)
		_thanks_status.text = detail
		var then_t := _after_send
		_after_send = ""
		if ok:
			_email_sent = _thanks_email_edit.text.strip_edges()
			_thanks_email_send.disabled = true
			if then_t != "":
				action_wanted.emit(then_t)
		else:
			_failed_sig = "email=" + _thanks_email_edit.text.strip_edges()
		return
	var sig := answers_signature()
	var then := _after_send
	_after_send = ""
	if ok:
		_sent_sig = sig
		_failed_sig = ""
		_email_sent = _email_edit.text.strip_edges() if _email_edit else ""
		_btn_send.disabled = true
		if then != "":
			action_wanted.emit(then)
			return
	else:
		_failed_sig = sig
		if then != "":
			## The inbox already put the answers on the clipboard. A second press goes on.
			detail = COPY.text(
				"playtest.offramp.left_failed",
				"Could not send. Your answers are on the clipboard. Press again to go on."
			)
	_status.add_theme_color_override("font_color", OK_INK if ok else ERR_INK)
	_status.text = detail


func show_thanks() -> void:
	_mode = "thanks"
	_busy = false
	_scroll.visible = false
	_form.visible = false
	_thanks.visible = true
	_thanks_status.text = ""
	_thanks_email_send.disabled = false
	## Ask again only if no email went out with the card.
	_thanks_email_row.visible = _email_sent == ""
	_thanks_email_edit.text = ""
	_thanks_body.text = COPY.text(
		"playtest.offramp.thanks",
		"Thank you. Seriously. You can close the tab anytime, and your progress stays in this browser."
	)
	_thanks_carrot.text = COPY.text(
		"playtest.tier.carrot",
		"Reach the Shadow Abyss and you'll help me design part of this game. You can always go deeper later."
	)
	move_to_front()


func current_milestone() -> String:
	return _milestone


func is_form() -> bool:
	return visible and _mode == "form"


## Payload shape used by Send (selftest + live). Keeps typed answers even on retry.
func build_payload() -> Dictionary:
	var answers := {}
	for i in range(mini(3, _q_edits.size())):
		var edit: TextEdit = _q_edits[i]
		var text := edit.text.strip_edges() if edit else ""
		if text != "":
			answers[str(GRID_KEYS[i])] = text
	var else_text := _else_edit.text.strip_edges() if _else_edit else ""
	var price := _price
	var friend := _friend
	var email := _email_edit.text.strip_edges() if _email_edit else ""
	var note := _compose_note(answers, else_text)
	if price != "":
		note += "\nbuy_price: %s" % price
	if friend != "":
		note += "\ntell_friend: %s" % friend
	if email != "":
		note += "\nemail: %s" % email
	return {
		"type": "offramp",
		"kind": "offramp",
		"title": "offramp %s" % _milestone,
		"note": note,
		"milestone": _milestone,
		"tier": _tier,
		"rating": _rating,
		"answers": answers,
		"else": else_text,
		"why_this_over_others": "",
		"buy_price": price,
		"tell_friend": friend,
		"email": email,
		"anon_id": str(_ctx.get("anon_id", "")),
		"build_id": str(_ctx.get("build_id", "")),
		"run_count": int(_ctx.get("run_count", 0)),
		"biomes_unlocked": int(_ctx.get("biomes_unlocked", 0)),
		"cabinet_count": int(_ctx.get("cabinet_count", 0)),
		"play_seconds": int(_ctx.get("play_seconds", -1)),
		"page": _page,
	}


## Source-contract helpers for selftests.
static func shows_for_milestone(milestone: String) -> bool:
	var id := str(milestone).strip_edges().to_lower()
	return id == C.M_QUICK or id == C.M_DEEPER


## Buy / friend sit on page 3 of every end-of-run wizard (once per milestone card).
static func asks_extra(milestone: String) -> bool:
	var id := str(milestone).strip_edges().to_lower()
	return id == C.M_QUICK or id == C.M_DEEPER


## Everything the player typed or tapped, as one string. Empty when nothing was given.
func answers_signature() -> String:
	var p: Dictionary = build_payload()
	var parts: Array = []
	if int(p.get("rating", 0)) > 0:
		parts.append("r=%d" % int(p.get("rating", 0)))
	var answers: Dictionary = p.get("answers", {})
	for k in answers.keys():
		parts.append("%s=%s" % [k, answers[k]])
	for k in ["else", "buy_price", "tell_friend", "email"]:
		var v := str(p.get(k, ""))
		if v != "":
			parts.append("%s=%s" % [k, v])
	return "\n".join(parts)


## True when there is something typed or tapped that has not gone out yet.
func has_unsent_answers() -> bool:
	var sig := answers_signature()
	return sig != "" and sig != _sent_sig and sig != _failed_sig


## Goodbye email: its own small send.
func build_email_payload() -> Dictionary:
	var email := _thanks_email_edit.text.strip_edges() if _thanks_email_edit else ""
	return {
		"type": "offramp",
		"kind": "offramp",
		"title": "email %s" % _milestone,
		"note": "Tell me when there is more.\nemail: %s" % email,
		"milestone": _milestone,
		"email": email,
		"anon_id": str(_ctx.get("anon_id", "")),
		"build_id": str(_ctx.get("build_id", "")),
	}


static func payload_shape_ok(payload: Dictionary) -> bool:
	if str(payload.get("type", "")) != "offramp":
		return false
	if str(payload.get("kind", "")) != "offramp":
		return false
	if not shows_for_milestone(str(payload.get("milestone", ""))):
		return false
	if not payload.has("tier") or not payload.has("rating"):
		return false
	if typeof(payload.get("answers", null)) != TYPE_DICTIONARY:
		return false
	if not payload.has("else"):
		return false
	for k in ["anon_id", "build_id", "run_count", "biomes_unlocked", "cabinet_count"]:
		if not payload.has(k):
			return false
	return true


func _build() -> void:
	_wrap = CenterContainer.new()
	_wrap.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wrap)

	_panel = PanelContainer.new()
	var sb := PARCHMENT.paper_style()
	sb.set_content_margin_all(PARCHMENT.PAPER_PAD_PX)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.custom_minimum_size = Vector2(PANEL_W, 0)
	_wrap.add_child(_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(root)

	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(PANEL_W - 8, 520)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_scroll)

	_form = VBoxContainer.new()
	_form.add_theme_constant_override("separation", 12)
	_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_form.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(_form)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 12)
	_form.add_child(head_row)

	_header = Label.new()
	_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_header.add_theme_font_size_override("font_size", 28)
	_header.add_theme_color_override("font_color", INK_GOLD)
	_header.add_theme_color_override("font_outline_color", Color("100e0c"))
	_header.add_theme_constant_override("outline_size", 0)
	head_row.add_child(_header)

	_btn_skip = _chrome_btn(COPY.text("playtest.offramp.skip", "Skip"), func() -> void: _emit_action("skip"), 96)
	head_row.add_child(_btn_skip)

	_line = Label.new()
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_font_size_override("font_size", 15)
	_line.add_theme_color_override("font_color", INK)
	_form.add_child(_line)

	_page_host = VBoxContainer.new()
	_page_host.add_theme_constant_override("separation", 10)
	_page_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_form.add_child(_page_host)

	_pages.clear()
	_pages.append(_build_page_rating())
	_pages.append(_build_page_grid())
	_pages.append(_build_page_buy())
	_pages.append(_build_page_send())
	for p in _pages:
		_page_host.add_child(p)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 14)
	_status.add_theme_color_override("font_color", OK_INK)
	_form.add_child(_status)

	_nav_row = HBoxContainer.new()
	_nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_nav_row.add_theme_constant_override("separation", 10)
	_form.add_child(_nav_row)
	_btn_back = _chrome_btn(COPY.text("playtest.offramp.back", "Back"), func() -> void: _on_back(), 120)
	_btn_next = _chrome_btn(COPY.text("playtest.offramp.next", "Next"), func() -> void: _on_next(), 120)
	_nav_row.add_child(_btn_back)
	_nav_row.add_child(_btn_next)

	_action_row = HBoxContainer.new()
	_action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_action_row.add_theme_constant_override("separation", 10)
	_form.add_child(_action_row)

	_btn_send = _chrome_btn(COPY.text("playtest.offramp.send", "Send"), func() -> void: _on_send(), 120)
	_btn_deeper = _chrome_btn(COPY.text("playtest.offramp.deeper", "Go deeper"), func() -> void: _emit_action("deeper"), 140)
	_btn_done = _chrome_btn(COPY.text("playtest.offramp.done", "I'm done for now"), func() -> void: _emit_action("done"), 180)
	## Keep playing removed from the form; node stays for send-first / thanks wiring.
	_btn_keep = _chrome_btn(COPY.text("playtest.offramp.keep", "Keep playing"), func() -> void: _emit_action("keep"), 150)
	_btn_keep.visible = false
	_btn_done.visible = false
	_action_row.add_child(_btn_send)
	_action_row.add_child(_btn_deeper)
	_action_row.add_child(_btn_done)
	_action_row.add_child(_btn_keep)
	_btn_tier = _chrome_btn(COPY.text("playtest.offramp.rank", "Rank the items and monsters"), func() -> void: _emit_action("tier"), 240)
	_btn_tier.visible = false
	_action_row.add_child(_btn_tier)

	_thanks = VBoxContainer.new()
	_thanks.add_theme_constant_override("separation", 14)
	_thanks.visible = false
	_thanks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_thanks)

	_thanks_body = Label.new()
	_thanks_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_thanks_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_thanks_body.add_theme_font_size_override("font_size", 20)
	_thanks_body.add_theme_color_override("font_color", INK)
	_thanks_body.custom_minimum_size = Vector2(PANEL_W - 48, 0)
	_thanks.add_child(_thanks_body)

	_thanks_carrot = Label.new()
	_thanks_carrot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_thanks_carrot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_thanks_carrot.add_theme_font_size_override("font_size", 15)
	_thanks_carrot.add_theme_color_override("font_color", INK_SOFT)
	_thanks_carrot.custom_minimum_size = Vector2(PANEL_W - 48, 0)
	_thanks.add_child(_thanks_carrot)

	_thanks_email_row = VBoxContainer.new()
	_thanks_email_row.add_theme_constant_override("separation", 8)
	_thanks.add_child(_thanks_email_row)
	_thanks_email_row.add_child(_muted_label("ThanksEmailLabel"))
	var email_send_row := HBoxContainer.new()
	email_send_row.add_theme_constant_override("separation", 10)
	_thanks_email_row.add_child(email_send_row)
	_thanks_email_edit = _email_line()
	_thanks_email_edit.custom_minimum_size = Vector2(PANEL_W - 190, 36)
	email_send_row.add_child(_thanks_email_edit)
	_thanks_email_send = _chrome_btn(COPY.text("playtest.offramp.send", "Send"), func() -> void: _on_thanks_email_send(), 120)
	email_send_row.add_child(_thanks_email_send)
	_thanks_status = Label.new()
	_thanks_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_thanks_status.add_theme_font_size_override("font_size", 14)
	_thanks_status.add_theme_color_override("font_color", OK_INK)
	_thanks_email_row.add_child(_thanks_status)
	var follow: VBoxContainer = FOLLOW.make_row(PANEL_W - 48, INK_SOFT, func() -> void: _emit_action("follow"))
	if follow != null:
		_thanks.add_child(follow)

	var thanks_row := HBoxContainer.new()
	thanks_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_thanks.add_child(thanks_row)
	## Dismiss the goodbye without bringing back "Keep playing" on the form.
	_btn_thanks_ok = _chrome_btn(COPY.text("playtest.offramp.done", "I'm done for now"), func() -> void: _emit_action("keep"), 180)
	thanks_row.add_child(_btn_thanks_ok)

	## Stub so older selftests that poke _pick_edit do not crash.
	_pick_edit = TextEdit.new()
	_pick_edit.visible = false
	_pick_edit.size = Vector2.ZERO
	add_child(_pick_edit)


func _build_page_rating() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = "PageRating"
	page.add_theme_constant_override("separation", 12)
	var rate_lab := Label.new()
	rate_lab.name = "RatingLabel"
	rate_lab.add_theme_font_size_override("font_size", 22)
	rate_lab.add_theme_color_override("font_color", INK_GOLD)
	rate_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rate_lab.text = COPY.text("playtest.offramp.rating", "How fun was it?")
	page.add_child(rate_lab)

	_rating_row = HBoxContainer.new()
	_rating_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_rating_row.add_theme_constant_override("separation", 6)
	page.add_child(_rating_row)
	_rate_btns.clear()
	for n in range(1, 11):
		var b := Button.new()
		b.text = str(n)
		b.custom_minimum_size = Vector2(52, 48)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.focus_mode = Control.FOCUS_ALL
		b.pressed.connect(_on_rate.bind(n))
		_rating_row.add_child(b)
		_rate_btns.append(b)
	return page


func _build_page_grid() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = "PageGrid"
	page.add_theme_constant_override("separation", 10)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	page.add_child(grid)
	_q_labels.clear()
	_q_edits.clear()
	for i in 4:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 4)
		var ql := Label.new()
		ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ql.add_theme_font_size_override("font_size", 15)
		ql.add_theme_color_override("font_color", INK_SOFT)
		ql.text = GRID_LABEL_FALLBACKS[i]
		cell.add_child(ql)
		_q_labels.append(ql)
		var qe := TextEdit.new()
		qe.custom_minimum_size = Vector2(300, 88)
		qe.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		qe.scroll_fit_content_height = false
		qe.add_theme_font_size_override("font_size", 14)
		qe.add_theme_color_override("font_color", INK)
		_ink_field(qe)
		cell.add_child(qe)
		_q_edits.append(qe)
		grid.add_child(cell)
	_else_edit = _q_edits[3] as TextEdit
	return page


func _build_page_buy() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = "PageBuy"
	page.add_theme_constant_override("separation", 12)
	_extra_box = page
	page.add_child(_muted_label("BuyLabel"))
	var price_row := HBoxContainer.new()
	price_row.alignment = BoxContainer.ALIGNMENT_CENTER
	price_row.add_theme_constant_override("separation", 8)
	page.add_child(price_row)
	_price_btns.clear()
	for id in PRICE_IDS:
		var pb := _choice_btn(_on_price.bind(str(id)), 120 if id == "20+" else 72)
		price_row.add_child(pb)
		_price_btns[id] = pb
	page.add_child(_muted_label("FriendLabel"))
	var friend_row := HBoxContainer.new()
	friend_row.alignment = BoxContainer.ALIGNMENT_CENTER
	friend_row.add_theme_constant_override("separation", 8)
	page.add_child(friend_row)
	_friend_btns.clear()
	for id in FRIEND_IDS:
		var fbtn := _choice_btn(_on_friend.bind(str(id)), 96)
		friend_row.add_child(fbtn)
		_friend_btns[id] = fbtn
	return page


func _build_page_send() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = "PageSend"
	page.add_theme_constant_override("separation", 10)
	page.add_child(_muted_label("EmailLabel"))
	_email_edit = _email_line()
	page.add_child(_email_edit)
	var hint := Label.new()
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", INK_SOFT)
	hint.text = COPY.text(
		"playtest.offramp.send_hint",
		"Send your answers, or go deeper to raise your playtest goal."
	)
	hint.name = "SendHint"
	page.add_child(hint)
	return page


## Light paper writing fields with brown-ink text, like the feedback box.
func _ink_field(e: Control) -> void:
	var field := StyleBoxFlat.new()
	field.bg_color = Color("f4ead2")
	field.border_color = INK_SOFT
	field.set_border_width_all(2)
	field.set_corner_radius_all(4)
	field.set_content_margin_all(8)
	for st in ["normal", "focus", "read_only"]:
		e.add_theme_stylebox_override(st, field)
	e.add_theme_color_override("caret_color", INK)
	e.add_theme_color_override("font_placeholder_color", INK_SOFT)


func _chrome_btn(label: String, cb: Callable, width: float) -> Button:
	var b := Button.new()
	b.text = label
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	PARCHMENT.dress_button(b, width, false, 16)
	b.pressed.connect(cb)
	return b


func _muted_label(node_name: String) -> Label:
	var l := Label.new()
	l.name = node_name
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", INK_SOFT)
	return l


func _email_line() -> LineEdit:
	var e := LineEdit.new()
	e.custom_minimum_size = Vector2(PANEL_W - 48, 36)
	e.max_length = 120
	e.add_theme_font_size_override("font_size", 14)
	e.add_theme_color_override("font_color", INK)
	_ink_field(e)
	return e


func _choice_btn(cb: Callable, width: float) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(width, 44)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(cb)
	return b


func _set_label(node_name: String, key: String, fallback: String) -> void:
	var l: Label = find_child(node_name, true, false) as Label
	if l:
		l.text = COPY.text(key, fallback)


func _apply_copy() -> void:
	var prefix := "playtest.offramp.%s" % _milestone
	if _milestone == C.M_DEEPER:
		_header.text = COPY.text("%s.header" % prefix, "You reached the Crystal Cavern!")
		_line.text = COPY.text(
			"%s.line" % prefix,
			"You've seen the game open up. Now I can ask about the deeper stuff. Everything is optional."
		)
	else:
		_header.text = COPY.text("%s.header" % prefix, "You finished your first run!")
		_line.text = COPY.text(
			"%s.line" % prefix,
			"Thanks for playing this far. A few quick thoughts would help me a ton. Everything is optional."
		)
	for i in range(4):
		(_q_labels[i] as Label).text = COPY.text(GRID_LABEL_KEYS[i], GRID_LABEL_FALLBACKS[i])
	_btn_send.text = COPY.text("playtest.offramp.send", "Send")
	_btn_keep.text = COPY.text("playtest.offramp.keep", "Keep playing")
	_btn_deeper.text = COPY.text("playtest.offramp.deeper", "Go deeper")
	_btn_done.text = COPY.text("playtest.offramp.done", "I'm done for now")
	_btn_skip.text = COPY.text("playtest.offramp.skip", "Skip")
	_btn_back.text = COPY.text("playtest.offramp.back", "Back")
	_btn_next.text = COPY.text("playtest.offramp.next", "Next")
	var rate_lab: Label = find_child("RatingLabel", true, false) as Label
	if rate_lab:
		rate_lab.text = COPY.text("playtest.offramp.rating", "How fun was it?")
	_set_label("BuyLabel", "playtest.offramp.buy", "Would you buy it?")
	_set_label("FriendLabel", "playtest.offramp.friend", "Recommend to a friend?")
	_set_label("EmailLabel", "playtest.offramp.email", "Want me to tell you when there's more? Leave an email. Optional.")
	_set_label("ThanksEmailLabel", "playtest.offramp.email", "Want me to tell you when there's more? Leave an email. Optional.")
	for id in PRICE_IDS:
		(_price_btns[id] as Button).text = COPY.text("playtest.offramp.buy.%s" % id, str(PRICE_FALLBACK[id]))
	for id in FRIEND_IDS:
		(_friend_btns[id] as Button).text = COPY.text("playtest.offramp.friend.%s" % id, str(FRIEND_FALLBACK[id]))
	_thanks_email_send.text = COPY.text("playtest.offramp.send", "Send")
	_btn_thanks_ok.text = COPY.text("playtest.offramp.done", "I'm done for now")


func _clear_edits() -> void:
	for edit in _q_edits:
		(edit as TextEdit).text = ""
	if _email_edit:
		_email_edit.text = ""
	if _pick_edit:
		_pick_edit.text = ""


func _show_page(n: int) -> void:
	_page = clampi(n, 1, PAGE_COUNT)
	for i in range(_pages.size()):
		(_pages[i] as Control).visible = (i + 1) == _page
	var on_last := _page >= PAGE_COUNT
	_nav_row.visible = not on_last
	_btn_back.visible = _page > 1
	_btn_next.visible = _page < PAGE_COUNT
	_action_row.visible = on_last
	_btn_send.visible = on_last
	_btn_deeper.visible = on_last and _tier < C.TIER_BIG
	_btn_tier.visible = on_last and _milestone == C.M_DEEPER
	_btn_keep.visible = false
	_btn_done.visible = false
	_scroll.scroll_vertical = 0


func _on_back() -> void:
	if _page > 1:
		_show_page(_page - 1)


func _on_next() -> void:
	if _page < PAGE_COUNT:
		_show_page(_page + 1)


func _paint_choices() -> void:
	for id in _price_btns.keys():
		_paint_choice(_price_btns[id] as Button, str(id) == _price)
	for id in _friend_btns.keys():
		_paint_choice(_friend_btns[id] as Button, str(id) == _friend)


func _paint_choice(b: Button, on: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("e8c36a") if on else Color("f4ead2")
	sb.border_color = INK_SOFT
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_color_override("font_color", INK)


func _on_price(id: String) -> void:
	## A second tap on the same answer clears it.
	_price = "" if _price == id else id
	_paint_choices()


func _on_friend(id: String) -> void:
	_friend = "" if _friend == id else id
	_paint_choices()


func _on_thanks_email_send() -> void:
	if _busy or _mode != "thanks":
		return
	if _thanks_email_edit.text.strip_edges() == "":
		return
	_busy = true
	_thanks_status.text = ""
	send_wanted.emit(build_email_payload())


func _paint_rating() -> void:
	for i in range(_rate_btns.size()):
		var b: Button = _rate_btns[i]
		var on: bool = (i + 1) == _rating
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("e8c36a") if on else Color("f4ead2")
		sb.border_color = INK_SOFT
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 6
		sb.content_margin_right = 6
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.add_theme_color_override("font_color", INK)
		b.add_theme_font_size_override("font_size", 18)


func _on_rate(n: int) -> void:
	_rating = clampi(n, 1, 10)
	_paint_rating()


func _on_send() -> void:
	if _busy or _mode != "form":
		return
	_busy = true
	_status.text = ""
	send_wanted.emit(build_payload())


func _emit_action(action: String) -> void:
	if _arm > 0.0 and action == "skip":
		return
	if _busy and action != "skip":
		return
	## Go deeper / I'm done / Keep never throw away typed answers: send them first,
	## then go on once the send comes back (see show_result).
	if _mode == "form" and (action == "keep" or action == "done" or action == "deeper") and has_unsent_answers():
		_busy = true
		_after_send = str(action)
		_status.add_theme_color_override("font_color", OK_INK)
		_status.text = COPY.text("playtest.offramp.sending", "Sending your answers first.")
		send_wanted.emit(build_payload())
		return
	## Same on the goodbye: a typed email goes out before dismiss.
	if _mode == "thanks" and action == "keep" and _thanks_email_row.visible:
		var email := _thanks_email_edit.text.strip_edges()
		if email != "" and email != _email_sent and "email=" + email != _failed_sig:
			_busy = true
			_after_send = "keep"
			send_wanted.emit(build_email_payload())
			return
	action_wanted.emit(str(action))


func _compose_note(answers: Dictionary, else_text: String) -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Off-ramp (%s) rating=%s" % [_milestone, str(_rating) if _rating > 0 else "—"])
	for k in answers.keys():
		lines.append("%s: %s" % [k, answers[k]])
	if else_text != "":
		lines.append("else: %s" % else_text)
	return "\n".join(lines)


func _process(delta: float) -> void:
	if not visible:
		return
	if _arm > 0.0:
		_arm -= delta
	## A send that never answers must not lock the card.
	if _busy:
		_busy_t += delta
		if _busy_t > 20.0:
			_busy = false
			_after_send = ""
	else:
		_busy_t = 0.0


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _mode == "thanks":
			_emit_action("keep")
		else:
			_emit_action("skip")
		get_viewport().set_input_as_handled()
