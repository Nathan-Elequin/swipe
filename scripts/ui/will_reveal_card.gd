extends "res://scripts/ui/parchment_card.gd"
## Unlock Reveal (Wave 3 Batch 3, Nathan's locked design).
## Items and monsters: Grandpa's Will fills to this notch on one long scroll (a stretch per
## area, in that area's colour), then summons the new cards out of a small heirloom chest
## as card backs. The player turns them over one at a time, item then monster: the item
## with a swirl and a sparkle into its real in-game card, the monster with a heavy hit as
## it steps forward into its live idle. Each pair is put away beside its counter before
## the next comes out, so the screen never holds more than two cards.
## Biomes: Portal Ignition Cinemascope with a "Stirring Next" forecast strip (unchanged).
## Mechanics / unlock math stay in will_rules + main. This screen draws.
##
## A click, Space or Enter does the next thing: turn the next card, bring out the next
## pair, go to the next page, close. Esc turns everything over at once.

signal card_hovered(kind: String, card_id: String, slot: Control)
signal card_unhovered

const COPY := preload("res://scripts/player_copy.gd")
const JUICE := preload("res://scripts/fx/juice_ui.gd")
const VIS := preload("res://scripts/cabin/portal_visuals.gd")
const STRIP := preload("res://scripts/ui/will_strip.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const RANKS := preload("res://scripts/ui/rank_colors.gd")
const HEARTS := preload("res://scripts/ui/hearts.gd")
const STYLE := preload("res://scripts/ui/unlock_reveal_style.gd")
const MODEL := preload("res://scripts/ui/unlock_reveal_model.gd")
const BAR := preload("res://scripts/ui/unlock_reveal_bar.gd")
const SFX := preload("res://scripts/ui/unlock_reveal_sfx.gd")
const UNLOCK_VIEW := preload("res://scripts/ui/unlock_reveal_view.gd")
const STAT_ICON := preload("res://scripts/ui/unlock_stat_icon.gd")
const BURST := "res://assets/ui/icons/atk_burst_single_s24_2x.png"
const CHEST_SHUT := "res://assets/dungeon/home/props/trunk.png"
const SKULL := "res://assets/icons/skull.svg"
const LEGIBLE := preload("res://scripts/ui/text_legibility.gd")

const VIEW := Vector2(1680, 1040)
## The real item card, a little larger than in a fight; the monster card larger still.
const ITEM_SIZE := Vector2(300, 470)
const MON_SIZE := Vector2(420, 520)
## Old name, kept for anything that still asks how big a reveal card is.
const TILE := ITEM_SIZE
const CHIP := Vector2(48, 48)
const BAR_AT := Vector2(120, 84)
const CHEST_AT := Vector2(840, 262)
const CHEST_SIZE := Vector2(132, 86)
const STAGE_Y := 566.0
const PAIR_X := [600.0, 1090.0]
const LONE_X := 840.0
const FILL_S := 0.9
const SWIRL_S := 0.6
const RUMBLE_S := 0.34
const REST_S := 0.4
const HEAD_PX := 42
## Native UnlockRevealView design size — fitted into the Will content rect below.
const UNLOCK_VIEW_NATIVE := Vector2(1680, 1040)
## Foot message / Got it stay below this band; unlock view must not cover them.
const WILL_FOOT_Y := 820.0
const WILL_BTN_Y := 910.0
const WILL_CONTENT_PAD := 12.0

var _back: Backdrop
var _row: Control
var _heads: Control
var _fx: BurstFx
var _banner: TextureRect
var _seal: TextureRect
var _btn: Button
var _stirring: Control
var _portal_frame: Control
var _bar: Control
var _chest: Chest
var _prompt: Label
var _sfx: Node
var _unlock_view = null
var _showing: int = 0
var _revealing: bool = false
## Every card of this page, in the order they are turned over.
var _slots: Array = []
var _pages: Array = []
var _page_i: int = 0
var _awaiting_next: bool = false
var _want_next: bool = false
var _cue: Callable = Callable()
var _area: Dictionary = {}
var _where: String = ""
var _progress: Dictionary = {}
var _page_cards: Array = []
var _stirring_cards: Array = []
## Cards turned over so far on this page.
var _flipped: int = 0
## The pair on the table (-1 before the first is summoned).
var _pair_now: int = -1
## True while a summon, a flip or a put-away is playing: clicks wait for it.
var _busy: bool = false
## Bumped whenever the sequence is cut short, so a step in flight stops touching things.
var _step_gen: int = 0
var _tweens: Array = []
## How many times the chest has brought cards out since the page opened.
var summons: int = 0
## The game's sound node (main sets it): the bar's ticks use the game's own Will cues.
var sfx_node: Node = null:
	set(v):
		sfx_node = v
		if _sfx != null:
			_sfx.game_sfx = v
		if _unlock_view != null:
			_unlock_view.sfx_node = v


func setup() -> void:
	if _built:
		return
	build_card("WillRevealCard", VIEW)
	add_to_group("key_modal")
	_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.get_child(0).visible = false
	_back = Backdrop.new()
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_STOP
	_back.gui_input.connect(_on_dim_input)
	add_child(_back)
	move_child(_back, 1)
	_sfx = SFX.new()
	_sfx.name = "RevealSfx"
	_sfx.game_sfx = sfx_node
	add_child(_sfx)
	var stage := Control.new()
	stage.name = "Stage"
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(stage)
	_banner = TextureRect.new()
	_banner.name = "AreaPicture"
	_banner.position = Vector2(140, 120)
	_banner.size = Vector2(1400, 520)
	_banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate = Color(0.85, 0.85, 0.85)
	stage.add_child(_banner)
	_portal_frame = PortalFrame.new()
	_portal_frame.name = "PortalFrame"
	_portal_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portal_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portal_frame.visible = false
	stage.add_child(_portal_frame)
	_title.get_parent().remove_child(_title)
	stage.add_child(_title)
	GAME_FONTS.dress_card_title(_title, 58)
	_title.add_theme_color_override("font_color", Color("ffe2a0"))
	_title.add_theme_color_override("font_outline_color", Color("1a0c06"))
	_title.add_theme_constant_override("outline_size", 12)
	_title.position = Vector2(90, 48)
	_title.size = Vector2(1500, 88)
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar = BAR.new()
	_bar.position = BAR_AT
	_bar.visible = false
	stage.add_child(_bar)
	_chest = Chest.new()
	_chest.name = "HeirloomChest"
	_chest.position = CHEST_AT - CHEST_SIZE * 0.5
	_chest.visible = false
	stage.add_child(_chest)
	_unlock_view = UNLOCK_VIEW.new()
	_unlock_view.name = "UnlockRevealView"
	## Positioned by `_fit_unlock_view_in_will()` — never full-bleed over Will chrome.
	_unlock_view.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_unlock_view.visible = false
	_unlock_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unlock_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_unlock_view.sfx_node = sfx_node
	_unlock_view.card_hovered.connect(_on_view_card_hovered)
	_unlock_view.card_unhovered.connect(func(): card_unhovered.emit())
	_unlock_view.dismiss_requested.connect(_hurry_or_close)
	stage.add_child(_unlock_view)
	_heads = Control.new()
	_heads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_heads)
	_row = Control.new()
	_row.name = "Cards"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_row)
	_stirring = Control.new()
	_stirring.name = "StirringNext"
	_stirring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stirring.visible = false
	stage.add_child(_stirring)
	_seal = TextureRect.new()
	_seal.texture = STRIP.gold_seal()
	_seal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_seal.size = Vector2(132, 132)
	_seal.pivot_offset = _seal.size * 0.5
	_seal.position = Vector2(VIEW.x * 0.5 - 66, 150)
	_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_seal)
	_fx = BurstFx.new()
	_fx.size = VIEW
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_fx)
	_prompt = Label.new()
	_prompt.name = "Prompt"
	GAME_FONTS.dress_body(_prompt, 20, true)
	_prompt.add_theme_color_override("font_color", Color("ffe2a0"))
	_prompt.add_theme_color_override("font_outline_color", Color("1a0c06"))
	_prompt.add_theme_constant_override("outline_size", 6)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.size = Vector2(520, 28)
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.visible = false
	stage.add_child(_prompt)
	_foot.get_parent().remove_child(_foot)
	stage.add_child(_foot)
	GAME_FONTS.dress_body(_foot, 22, true)
	_foot.add_theme_color_override("font_color", LEG.LIGHT_INK)
	_foot.position = Vector2(140, WILL_FOOT_Y)
	_foot.size = Vector2(1400, 72)
	_foot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foot.z_index = 30
	_btn = Button.new()
	_btn.focus_mode = Control.FOCUS_NONE
	dress_button(_btn, 260.0, true, 26)
	_btn.pressed.connect(_hurry_or_close)
	_btn.position = Vector2((VIEW.x - 260.0) * 0.5, WILL_BTN_Y)
	_btn.size = Vector2(260, 64)
	_btn.z_index = 31
	stage.add_child(_btn)
	## Will chrome above the fitted unlock panels.
	_title.z_index = 30
	_bar.z_index = 30


## `cards`: [{kind, id, name, line, tex, rank, hp, atk, node, call, frames}]. An item's
## `node` is its real in-game card; a monster's `frames` its idle animation.
## `area` is {name, slug} on a gold notch. `progress` may include `stirring` (upcoming
## monsters) and `timeline` (scripts/ui/unlock_reveal_model.gd, for the Will bar).
func play(cards: Array, area: Dictionary, where: String, cue: Callable, progress: Dictionary = {}) -> void:
	setup()
	_showing += 1
	_step_gen += 1
	_busy = false
	var mine: int = _showing
	_area = area
	_where = where
	_cue = cue
	_progress = progress
	_stirring_cards = progress.get("stirring", []) if typeof(progress.get("stirring", null)) == TYPE_ARRAY else []
	_pages = _pages_of(cards, area)
	_page_i = 0
	_want_next = false
	_awaiting_next = false
	_sfx.forget()
	var gold: bool = not area.is_empty()
	_back.gold = gold
	_back.portal = false
	if gold:
		var look: Dictionary = VIS.resolve(str(area.get("slug", "")))
		var path := str(look.get("path", ""))
		_banner.texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
		_banner.self_modulate = look.get("tint", Color.WHITE)
		if _portal_frame is PortalFrame:
			(_portal_frame as PortalFrame).tint = look.get("tint", Color("e8b84a"))
	_btn.text = COPY.text("will.reveal.close", "Got it")
	var still: bool = JUICE.reduce_motion_enabled(self)
	show_card()
	cue.call("cab_scroll")
	for i in _pages.size():
		if not is_open() or mine != _showing:
			return
		_page_i = i
		await _play_page(_pages[i], still, cue, mine, i > 0)
		if not is_open() or mine != _showing:
			return
		if i < _pages.size() - 1:
			if still:
				continue
			_awaiting_next = true
			_want_next = false
			_btn.visible = true
			_btn.text = COPY.text("will.reveal.next", "Next")
			_tween().tween_property(_foot, "modulate:a", 1.0, 0.25)
			while is_open() and mine == _showing and not _want_next:
				await get_tree().process_frame
			_awaiting_next = false
			if not is_open() or mine != _showing:
				return
	_btn.text = COPY.text("will.reveal.close", "Got it")
	_btn.visible = true
	_revealing = false


func _pages_of(cards: Array, area: Dictionary) -> Array:
	var items: Array = []
	var monsters: Array = []
	for c in cards:
		if str(c.get("kind", "item")) == "monster":
			monsters.append(c)
		else:
			items.append(c)
	var pages: Array = []
	## One unlocks page: every item and monster of the notch, turned over in turn.
	if not items.is_empty() or not monsters.is_empty():
		pages.append({"kind": "unlocks", "items": items, "monsters": monsters, "cards": items + monsters})
	if not area.is_empty():
		pages.append({"kind": "locations", "cards": [], "items": [], "monsters": []})
	if pages.is_empty():
		pages.append({"kind": "unlocks", "items": [], "monsters": [], "cards": []})
	return pages


func page_kind() -> String:
	if _pages.is_empty() or _page_i < 0 or _page_i >= _pages.size():
		return ""
	return str(_pages[_page_i].get("kind", ""))


func page_count() -> int:
	return _pages.size()


func awaiting_next() -> bool:
	return _awaiting_next and is_open()


func next_page() -> void:
	if revealing():
		_finish_reveal()
		return
	if _page_i < _pages.size() - 1:
		_want_next = true
		return
	_hurry_or_close()


func _play_page(page: Dictionary, still: bool, cue: Callable, mine: int, later: bool) -> void:
	var kind: String = str(page.get("kind", "unlocks"))
	_page_cards = page.get("cards", [])
	var gold_page: bool = kind == "locations"
	_banner.visible = gold_page
	_seal.visible = false
	_stirring.visible = false
	_portal_frame.visible = gold_page
	_back.gold = gold_page or not _area.is_empty()
	_back.portal = gold_page
	_bar.visible = not gold_page
	_chest.visible = not gold_page and not _page_cards.is_empty()
	_prompt.visible = false
	card_unhovered.emit()
	if gold_page:
		_title.text = COPY.fill("will.reveal.area", {"area": str(_area.get("name", ""))}, "{area} is open!")
		_title.position = Vector2(90, 48)
		_title.size = Vector2(1500, 88)
		GAME_FONTS.dress_card_title(_title, 58)
	else:
		_title.text = COPY.text("will.reveal.title", "Grandpa's Will fills — new heirlooms await")
		_title.position = Vector2(90, 14)
		_title.size = Vector2(1500, 66)
		GAME_FONTS.dress_card_title(_title, 46)
	_set_progress_foot()
	_lay_out(page)
	_revealing = not still
	_foot.modulate.a = 1.0 if still else 0.0
	_btn.visible = still
	_btn.text = COPY.text("will.reveal.close", "Got it") if _page_i >= _pages.size() - 1 else COPY.text("will.reveal.next", "Next")
	if later:
		cue.call("cab_item_whoosh")
		cue.call("cab_scroll")
	if gold_page:
		await _celebrate_area(still, cue, mine)
		if still:
			_finish_reveal()
		return
	if still:
		_finish_reveal()
		return
	await _open_unlocks(mine)
	if _live(mine):
		_finish_reveal()


## The Will bar grows to this notch, then the shared view reveals the page (trunk + stage).
func _open_unlocks(mine: int) -> void:
	_busy = true
	var gen: int = _step_gen
	await _intro(gen, mine)
	if _step_ok(gen, mine):
		_busy = false
		_btn.visible = true
		_flipped = _slots.size()
		summons = maxi(summons, 1)
		_sync_prompt()
	while _live(mine) and _flipped < _slots.size():
		await get_tree().process_frame


func _intro(gen: int, mine: int) -> void:
	await _wait(0.35)
	if not _step_ok(gen, mine):
		return
	await _bar.fill_to(float(_timeline().get("n", 0)), FILL_S, _on_bar_tick, _on_bar_checkpoint)
	if not _step_ok(gen, mine):
		return
	_sfx.cue("bar_land")
	## Shared view already started its rise/emerge sequence in set_entries.
	if _unlock_view != null and _unlock_view.visible:
		_chest.open_up(true)
		summons = maxi(summons, 1)
		_sfx.cue("summon")
		## Wait for the first page's flip cadence (or skip under reduce-motion).
		await _wait(0.55 if not JUICE.reduce_motion_enabled(self) else 0.05)
		if not _step_ok(gen, mine):
			return
		## Mark proxy slots flipped so hurry/close paths settle.
		for s in _slots:
			s.flipped = true
			s.visible = true
		_flipped = _slots.size()
	elif not _slots.is_empty():
		await _summon_pair(0, gen, mine)


func _on_bar_tick(i: int) -> void:
	_sfx.cue("bar_tick", 1.0 + 0.05 * float(mini(i - 1, 12)))


func _on_bar_checkpoint(_pool: String) -> void:
	_sfx.cue("bar_checkpoint")


## What the bar shows. A caller that sends no `timeline` still gets the count and the
## next-area line, just without the area stretches.
func _timeline() -> Dictionary:
	var tl: Variant = _progress.get("timeline", null)
	if typeof(tl) == TYPE_DICTIONARY and not (tl as Dictionary).is_empty():
		return tl
	var items := 0
	var monsters := 0
	for c in _page_cards:
		if str(c.get("kind", "item")) == "monster":
			monsters += 1
		else:
			items += 1
	var left: int = int(_progress.get("left", -1))
	return {
		"segments": [],
		"total": int(_progress.get("total", 0)),
		"n": int(_progress.get("n", 0)),
		"left": left,
		"area": str(_progress.get("area", "")),
		"final": left < 0,
		"items_before": 0,
		"monsters_before": 0,
		"items_total": items,
		"monsters_total": monsters,
	}


func _set_progress_foot() -> void:
	var bits: PackedStringArray = []
	if _where.strip_edges() != "":
		bits.append(_where)
	var n: int = int(_progress.get("n", 0))
	var total: int = int(_progress.get("total", 0))
	if total > 0:
		bits.append(COPY.fill("will.reveal.progress", {"n": n, "total": total}, "Unlock {n} of {total}."))
	## The unlocks page says how far the next area is on the Will bar itself; the area
	## page has no bar, so it keeps the line down here.
	if page_kind() == "locations":
		var line: String = BAR.callout_of(_timeline())
		if line != "":
			bits.append(line)
	set_foot("  ".join(bits))


func _live(mine: int) -> bool:
	return is_open() and mine == _showing and _revealing


func _step_ok(gen: int, mine: int) -> bool:
	return gen == _step_gen and _live(mine)


## --- One step at a time. ---

## The next thing a click does on the unlocks page: bring out the next pair, or turn the
## next card. Ignored while the last step is still playing, so hammering the button can
## neither skip a card nor turn one twice.
func _step() -> void:
	if _busy or _flipped >= _slots.size() or not revealing():
		return
	_busy = true
	var gen: int = _step_gen
	var mine: int = _showing
	var s: Slot = _slots[_flipped]
	_sync_prompt()
	if s.pair != _pair_now:
		await _settle_pair(_pair_now, gen, mine)
		if not _step_ok(gen, mine):
			return
		await _summon_pair(s.pair, gen, mine)
		if not _step_ok(gen, mine):
			return
		_busy = false
		_sync_prompt()
		return
	_sfx.cue("click")
	if s.kind == "monster":
		await _flip_monster(s, gen, mine)
	else:
		await _flip_item(s, gen, mine)
	if not _step_ok(gen, mine):
		return
	_flipped += 1
	_busy = false
	_sync_prompt()


func _pair_slots(p: int) -> Array:
	var out: Array = []
	for s in _slots:
		if s.pair == p:
			out.append(s)
	return out


func _seat_of(s: Slot) -> Vector2:
	var group: Array = _pair_slots(s.pair)
	var x: float = LONE_X
	if group.size() >= 2:
		x = PAIR_X[1] if s.kind == "monster" else PAIR_X[0]
	return Vector2(x, STAGE_Y) - s.full_size * 0.5


## Where a card is kept once it has been looked at: a small tile beside its counter.
func _tray_of(s: Slot) -> Vector2:
	var y: float = BAR_AT.y + BAR.PAPER_H + 4.0
	var gap: float = CHIP.x + 8.0
	if s.kind == "monster":
		return Vector2(BAR_AT.x + BAR.SIZE.x - BAR.ROLL_W - 18.0 - BAR.BADGE_SIZE.x - 14.0 - CHIP.x - gap * s.index, y)
	return Vector2(BAR_AT.x + BAR.ROLL_W + 18.0 + BAR.BADGE_SIZE.x + 14.0 + gap * s.index, y)


## Grandpa's Will summons: sparks run from the bar's tip down to the chest, the lid
## jumps open and the pair's card backs fly out to the table.
func _summon_pair(p: int, gen: int, mine: int) -> void:
	_pair_now = p
	var group: Array = _pair_slots(p)
	_fx.stream(_bar.position + _bar.tip_local(), CHEST_AT, BAR.GOLD_HOT, 14)
	await _wait(0.3)
	if not _step_ok(gen, mine):
		return
	_chest.open_up(true)
	_fx.burst(CHEST_AT, BAR.GOLD, 14)
	_sfx.cue("summon")
	summons += 1
	for s in group:
		var seat: Vector2 = _seat_of(s)
		s.visible = true
		s.position = CHEST_AT - s.full_size * 0.5
		s.scale = Vector2(0.1, 0.1)
		s.rotation = -0.35 if s.kind == "item" else 0.35
		s.modulate.a = 0.0
		var tw: Tween = _tween()
		tw.tween_property(s, "modulate:a", 1.0, 0.12)
		tw.parallel().tween_property(s, "position", seat, 0.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "scale", Vector2.ONE, 0.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "rotation", 0.0, 0.36)
		_cue.call("cab_item_whoosh")
		await _wait(0.18)
		if not _step_ok(gen, mine):
			return
	await _wait(0.36)


## The pair that has been looked at goes back toward the Will: each card shrinks into a
## small tile beside its counter, where it can still be pointed at.
func _settle_pair(p: int, gen: int, mine: int) -> void:
	if p < 0:
		return
	card_unhovered.emit()
	var group: Array = _pair_slots(p)
	_sfx.cue("settle")
	for s in group:
		s.busy = true
		var at: Vector2 = _tray_of(s)
		var k: float = CHIP.y / s.full_size.y
		var tw: Tween = _tween()
		tw.tween_property(s, "position", at + CHIP * 0.5 - s.full_size * 0.5, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.parallel().tween_property(s, "scale", Vector2(k, k), 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await _wait(0.32)
	if not _step_ok(gen, mine):
		return
	for s in group:
		s.become_chip(_tray_of(s))
	_chest.shut()


## An item: the swirl gathers over the card back, then it turns over in a burst of
## sparkles into the real in-game card.
func _flip_item(s: Slot, gen: int, mine: int) -> void:
	s.busy = true
	var col: Color = RANKS.metal(s.rank)
	var c: Vector2 = s.position + s.full_size * 0.5
	_sfx.cue("swirl")
	_fx.swirl(c, col, SWIRL_S)
	var wind: Tween = _tween()
	wind.tween_method(s.wind_up, 0.0, 1.0, SWIRL_S)
	await _wait(SWIRL_S)
	if not _step_ok(gen, mine):
		return
	wind.kill()
	_sfx.cue("sparkle")
	_fx.burst(c, col, 24 + s.rank * 10)
	_fx.sparkle(c, col)
	if s.rank >= 3:
		_cue.call("board_land_gold")
	await _turn(s, 0.09, gen, mine)
	if not _step_ok(gen, mine):
		return
	await _wait(REST_S)
	s.busy = false


## A monster: the shape strains at its card, then one heavy hit turns it over and the
## monster steps forward, alive.
func _flip_monster(s: Slot, gen: int, mine: int) -> void:
	s.busy = true
	var col: Color = Color("c41e1e") if s.rank >= 3 else RANKS.metal(s.rank)
	var c: Vector2 = s.position + s.full_size * 0.5
	var wind: Tween = _tween()
	wind.tween_method(s.wind_up, 0.0, 1.0, RUMBLE_S)
	await _wait(RUMBLE_S)
	if not _step_ok(gen, mine):
		return
	wind.kill()
	_sfx.cue("impact")
	_fx.burst(c, col, 36 + s.rank * 14)
	_fx.ring(c, col)
	JUICE.shake_offset(self, _row, 7.0 + 3.0 * s.rank, 0.22)
	if s.rank >= 3:
		_cue.call("board_land_gold")
	await _turn(s, 0.06, gen, mine)
	if not _step_ok(gen, mine):
		return
	s.step_forward()
	await _wait(0.2)
	if not _step_ok(gen, mine):
		return
	_sfx.cue("step")
	await _wait(REST_S)
	s.busy = false


## Thin to an edge, change sides, widen again. The counter goes up as the face shows.
func _turn(s: Slot, edge_s: float, gen: int, mine: int) -> void:
	s.rotation = 0.0
	s.scale = Vector2(1.08, 1.08)
	var tw: Tween = _tween()
	tw.tween_property(s, "scale:x", 0.04, edge_s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(edge_s)
	if not _step_ok(gen, mine):
		return
	s.show_face()
	_count_up(s)
	_cue.call("card_place_1")
	var back: Tween = _tween()
	back.tween_property(s, "scale", Vector2(1.08, 1.08), 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	back.tween_property(s, "scale", Vector2.ONE, 0.12)
	await _wait(0.26)


func _count_up(s: Slot) -> void:
	var badge = _bar.monster_badge if s.kind == "monster" else _bar.item_badge
	badge.bump()
	_sfx.cue("count", 1.0 + 0.08 * float(s.index))


## The words under the table, and which card back is lit: always the next thing a click does.
func _sync_prompt() -> void:
	for s in _slots:
		s.set_active(false)
	if page_kind() != "unlocks" or not revealing() or _busy or _flipped >= _slots.size():
		_prompt.visible = false
		return
	var s: Slot = _slots[_flipped]
	if s.pair == _pair_now:
		s.set_active(true)
		_prompt.text = COPY.text("will.reveal.prompt_flip", "Click the card to turn it over")
		_prompt.position = Vector2(_seat_of(s).x + s.full_size.x * 0.5 - _prompt.size.x * 0.5, STAGE_Y + MON_SIZE.y * 0.5 + 4.0)
		_btn.text = COPY.text("will.reveal.flip", "Reveal")
	else:
		_prompt.text = COPY.text("will.reveal.prompt_more", "Click to bring out the next cards")
		_prompt.position = Vector2(LONE_X - _prompt.size.x * 0.5, STAGE_Y + MON_SIZE.y * 0.5 + 4.0)
		_btn.text = COPY.text("will.reveal.more", "More")
	_prompt.visible = true
	_btn.visible = true


## Everything at once, with no motion: every card face up, the earlier pairs put away,
## the last pair on the table, the bar and both counters where they end. Used by Reduce
## motion, by Esc, and by anything that hurries the screen.
func _snap_all() -> void:
	_snap_to(_slots.size())


## Jump straight to "`k` cards are face up" with no motion: the pair that holds the next
## card is on the table, earlier pairs are put away, later ones are still in the chest.
## The Review Reel and the tests use it to stand on one state of the screen.
func skip_to(k: int) -> void:
	if page_kind() != "unlocks" or not is_open():
		return
	if k >= _slots.size():
		if revealing():
			_finish_reveal()
		return
	## UnlockRevealView owns the faces when embedded — snap it and mirror `_flipped`.
	if _unlock_view != null and _unlock_view.visible:
		_step_gen += 1
		_busy = false
		_unlock_view.snap_revealed(maxi(0, k))
		_flipped = maxi(0, k)
		summons = maxi(summons, 1 if k > 0 else summons)
		var tl_uv: Dictionary = _timeline()
		var items_uv := 0
		var monsters_uv := 0
		for i in mini(k, _slots.size()):
			if _slots[i].kind == "monster":
				monsters_uv += 1
			else:
				items_uv += 1
		_bar.set_fill(float(tl_uv.get("n", 0)))
		_bar.item_badge.set_value(int(tl_uv.get("items_before", 0)) + items_uv)
		_bar.monster_badge.set_value(int(tl_uv.get("monsters_before", 0)) + monsters_uv)
		## Proxies stay hidden; keep their flipped flags in sync for older accessors.
		for i2 in _slots.size():
			_slots[i2].flipped = i2 < k
			_slots[i2].visible = false
		_row.visible = false
		_btn.visible = true
		_sync_prompt()
		return
	_snap_to(maxi(0, k))
	_btn.visible = true
	_sync_prompt()


func _snap_to(k: int) -> void:
	_step_gen += 1
	_busy = false
	for tw in _tweens:
		if tw != null and (tw as Tween).is_valid():
			(tw as Tween).kill()
	_tweens.clear()
	var tl: Dictionary = _timeline()
	_bar.set_fill(float(tl.get("n", 0)))
	var now_pair: int = -1
	if k < _slots.size():
		now_pair = _slots[k].pair
	else:
		for s in _slots:
			now_pair = maxi(now_pair, s.pair)
	var items := 0
	var monsters := 0
	for i in _slots.size():
		var s: Slot = _slots[i]
		var up: bool = i < k
		if up and s.kind == "monster":
			monsters += 1
		elif up:
			items += 1
		s.busy = false
		s.set_active(false)
		s.modulate.a = 1.0
		s.visible = s.pair <= now_pair
		s.shown(up)
		if s.pair < now_pair:
			s.become_chip(_tray_of(s))
		else:
			s.rest_at(_seat_of(s))
	_pair_now = now_pair
	_flipped = mini(k, _slots.size())
	summons = maxi(summons, now_pair + 1)
	_bar.item_badge.set_value(int(tl.get("items_before", 0)) + items)
	_bar.monster_badge.set_value(int(tl.get("monsters_before", 0)) + monsters)
	if not _slots.is_empty():
		_chest.open_up(false)
	_prompt.visible = false


func _finish_reveal() -> void:
	_revealing = false
	_busy = false
	if page_kind() == "locations":
		_banner.visible = true
		_seal.visible = true
		_stirring.visible = not _stirring_cards.is_empty()
		_portal_frame.visible = true
	else:
		if _unlock_view != null and _unlock_view.visible:
			_unlock_view._reveal_all_immediate()
			_unlock_view._size_trunk()
			_unlock_view.call("_layout_item_arc")
			_unlock_view.call("_layout_monster_row")
			_fit_unlock_view_in_will()
			_raise_will_chrome()
			## Proxies stay hidden — UnlockRevealView owns the faces.
			for s in _slots:
				s.flipped = true
				s.visible = false
			_row.visible = false
			_flipped = _slots.size()
			summons = maxi(summons, 1)
			var tl: Dictionary = _timeline()
			_bar.set_fill(float(tl.get("n", 0)))
			_bar.item_badge.set_value(int(tl.get("items_before", 0)) + _slots.filter(func(s): return s.kind == "item").size())
			_bar.monster_badge.set_value(int(tl.get("monsters_before", 0)) + _slots.filter(func(s): return s.kind == "monster").size())
		else:
			_snap_all()
		if not _banner.visible:
			_seal.visible = false
	_btn.text = COPY.text("will.reveal.close", "Got it") if _page_i >= _pages.size() - 1 else COPY.text("will.reveal.next", "Next")
	_btn.visible = true
	_raise_will_chrome()
	_tween().tween_property(_foot, "modulate:a", 1.0, 0.25)


func revealing() -> bool:
	return _revealing and is_open()


## How many cards are face up, and how many this page holds.
func flipped_count() -> int:
	return _flipped


func card_count() -> int:
	return _slots.size()


func step_busy() -> bool:
	if _busy:
		return true
	if _unlock_view != null and _unlock_view.visible and _unlock_view.has_method("is_busy") and bool(_unlock_view.is_busy()):
		return true
	return false


## Mirror UnlockRevealView face-up progress onto Will `_flipped` / badges / proxies.
func _sync_progress_from_unlock_view() -> void:
	if _unlock_view == null:
		return
	var n: int = int(_unlock_view.revealed_count()) if _unlock_view.has_method("revealed_count") else 0
	_flipped = clampi(n, 0, _slots.size())
	if _flipped > 0:
		summons = maxi(summons, 1)
	var tl: Dictionary = _timeline()
	var items := 0
	var monsters := 0
	for i in _flipped:
		if i < _slots.size() and _slots[i].kind == "monster":
			monsters += 1
		elif i < _slots.size():
			items += 1
	_bar.item_badge.set_value(int(tl.get("items_before", 0)) + items)
	_bar.monster_badge.set_value(int(tl.get("monsters_before", 0)) + monsters)
	for i2 in _slots.size():
		_slots[i2].flipped = i2 < _flipped


## Do the next thing: finish / page the shared view, then the next Will page, then close.
func _hurry_or_close() -> void:
	if not is_open():
		return
	if revealing():
		if page_kind() == "unlocks" and _unlock_view != null and _unlock_view.visible:
			## First: finish current view page reveals; then advance internal pages; then finish.
			if _unlock_view.next_page_or_dismiss():
				_sfx.cue("click")
				_sync_progress_from_unlock_view()
				return
			_finish_reveal()
		elif page_kind() == "unlocks":
			_step()
		else:
			_finish_reveal()
	elif _awaiting_next:
		_want_next = true
	else:
		close_card()


func close_card() -> void:
	_revealing = false
	_awaiting_next = false
	_want_next = true
	_step_gen += 1
	_busy = false
	if _prompt != null:
		_prompt.visible = false
	if visible:
		card_unhovered.emit()
	super.close_card()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_hurry_or_close()


func _input(event: InputEvent) -> void:
	if not visible or _closing or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel"):
		if revealing():
			_finish_reveal()
		else:
			_hurry_or_close()
	elif event.is_action_pressed("ui_accept") or event.keycode == KEY_SPACE:
		_hurry_or_close()


func _on_slot_pointed(_s: Slot, on: bool) -> void:
	if not is_open() or not on:
		return
	## Hover still ticks. The face already has the words, so no fight inspect plate.
	_sfx.cue("hover")


func _on_slot_pressed(s: Slot) -> void:
	if s.flipped:
		return
	_hurry_or_close()


func _celebrate_area(still: bool, cue: Callable, mine: int) -> void:
	var slug: String = str(_area.get("slug", ""))
	if slug != "":
		cue.call("music:%s_victory" % slug)
	else:
		cue.call("music:between_dungeons")
	cue.call("board_land_gold")
	_fx.burst(VIEW * 0.5, RANKS.BOSS, 56)
	_fx.burst(Vector2(VIEW.x * 0.35, 380), Color("e8b84a"), 28)
	_fx.burst(Vector2(VIEW.x * 0.65, 380), Color("fff3d0"), 28)
	await _stamp(still, cue, mine)
	if _live(mine) or still:
		_finish_reveal()


func _stamp(still: bool, cue: Callable, mine: int) -> void:
	if still:
		_seal.visible = true
		cue.call("board_lever_clunk")
		return
	await _wait(0.35)
	if not is_open() or mine != _showing:
		return
	_seal.visible = true
	cue.call("board_lever_clunk")
	_seal.scale = Vector2(2.4, 2.4)
	_seal.modulate.a = 0.0
	var tw: Tween = _tween()
	tw.tween_property(_seal, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_seal, "modulate:a", 1.0, 0.12)
	await _wait(0.22)
	if not is_open() or mine != _showing:
		return
	cue.call("cab_seal_stamp")
	_fx.burst(_seal.position + _seal.size * 0.5, RANKS.BOSS, 40)
	await _wait(0.4)


func _tween() -> Tween:
	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_ignore_time_scale(true)
	_tweens = _tweens.filter(func(t): return t != null and (t as Tween).is_valid())
	_tweens.append(tw)
	return tw


func _wait(s: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(s, true, false, true).timeout


## Build either the unlocks page or the Portal Ignition biome page. `page` is a page from
## `_pages_of`; a bare list of cards is taken as an unlocks page of those cards.
func _lay_out(page: Variant) -> void:
	for host in [_row, _heads, _stirring]:
		for c in host.get_children():
			host.remove_child(c)
			c.queue_free()
	_slots = []
	_flipped = 0
	_pair_now = -1
	summons = 0
	var items: Array = []
	var monsters: Array = []
	var kind := "unlocks"
	if typeof(page) == TYPE_DICTIONARY:
		kind = str((page as Dictionary).get("kind", "unlocks"))
		items = (page as Dictionary).get("items", [])
		monsters = (page as Dictionary).get("monsters", [])
	elif typeof(page) == TYPE_ARRAY:
		for c in page:
			if str(c.get("kind", "item")) == "monster":
				monsters.append(c)
			else:
				items.append(c)
	if kind == "locations":
		_lay_biome()
		return
	_lay_unlocks(items, monsters)


## Two-panel Heirloom Trunk + Spotlight Stage via the shared UnlockRevealView.
## Items rise from the trunk; monsters emerge under spotlights. Paginated ~3/side.
## The view is fitted INSIDE the Will card content band (below bar, above foot/Got it).
func _lay_unlocks(items: Array, monsters: Array) -> void:
	_row.scale = Vector2.ONE
	_row.position = Vector2.ZERO
	_banner.visible = false
	_portal_frame.visible = false
	_chest.visible = false
	var skull: Texture2D = load(SKULL) as Texture2D if ResourceLoader.exists(SKULL) else null
	_bar.show_timeline(_timeline(), STYLE.trunk_texture(), skull)
	_bar.visible = true
	if _unlock_view != null:
		if not _unlock_view._built:
			_unlock_view.build()
		## Will chrome owns title / Got it — hide the view's duplicates.
		if _unlock_view.title_box != null:
			_unlock_view.title_box.visible = false
		if _unlock_view.dismiss_btn != null:
			_unlock_view.dismiss_btn.visible = false
		if _unlock_view.will_bar != null:
			_unlock_view.will_bar.visible = false ## this screen already shows `_bar`
		_fit_unlock_view_in_will()
		_unlock_view.visible = true
		_unlock_view.set_entries(items, monsters)
		call_deferred("_fit_unlock_view_in_will")
		## Hide the legacy center-flip row — shared view owns the presentation.
		_row.visible = false
		for ch in _row.get_children():
			(ch as CanvasItem).visible = false
		## Mirror slots for older accessors (card_count / flipped_count).
		_slots.clear()
		for step in MODEL.flip_order(items.size(), monsters.size()):
			var is_monster: bool = str(step["kind"]) == "monster"
			var c: Dictionary = (monsters if is_monster else items)[int(step["i"])]
			var proxy := Slot.new()
			proxy.build(c, str(step["kind"]), int(step["i"]), int(step["pair"]))
			proxy.visible = false
			_row.add_child(proxy)
			_slots.append(proxy)
		## Point `_chest` at the view trunk art for selftests that still look for a chest.
		_sync_chest_to_unlock_view()
		## Keep message + Got it above panels and clickable.
		_raise_will_chrome()
	else:
		_chest.shut()
		for step2 in MODEL.flip_order(items.size(), monsters.size()):
			var is_m: bool = str(step2["kind"]) == "monster"
			var c2: Dictionary = (monsters if is_m else items)[int(step2["i"])]
			var s := Slot.new()
			_row.add_child(s)
			s.build(c2, str(step2["kind"]), int(step2["i"]), int(step2["pair"]))
			s.visible = false
			s.pointed.connect(_on_slot_pointed)
			s.pressed.connect(_on_slot_pressed)
			_slots.append(s)


## Fit UnlockRevealView into the band below the Will bar and above the foot / Got it.
## Does not change bucket / Pool 1 full-screen layout — only this Will embedding.
func _fit_unlock_view_in_will() -> void:
	if _unlock_view == null:
		return
	var top: float = BAR_AT.y + BAR.SIZE.y + WILL_CONTENT_PAD ## ~268
	var bottom: float = WILL_FOOT_Y - WILL_CONTENT_PAD ## ~808
	var left: float = 40.0
	var right: float = VIEW.x - 40.0
	var avail := Vector2(right - left, maxf(120.0, bottom - top))
	var sx: float = avail.x / UNLOCK_VIEW_NATIVE.x
	var sy: float = avail.y / UNLOCK_VIEW_NATIVE.y
	var sc: float = minf(sx, sy)
	## Prefer a clean half-scale when it fits; otherwise use fit-scale.
	if sc >= 0.5:
		sc = 0.5
	_unlock_view.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_unlock_view.anchor_right = 0.0
	_unlock_view.anchor_bottom = 0.0
	_unlock_view.size = UNLOCK_VIEW_NATIVE
	_unlock_view.custom_minimum_size = UNLOCK_VIEW_NATIVE
	_unlock_view.scale = Vector2(sc, sc)
	_unlock_view.position = Vector2(
		left + (avail.x - UNLOCK_VIEW_NATIVE.x * sc) * 0.5,
		top + (avail.y - UNLOCK_VIEW_NATIVE.y * sc) * 0.5
	)
	_unlock_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_unlock_view.z_index = 0
	_unlock_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sync_chest_to_unlock_view()


func _sync_chest_to_unlock_view() -> void:
	if _unlock_view == null or _chest == null:
		return
	if _unlock_view._trunk_art != null and is_instance_valid(_unlock_view._trunk_art):
		_chest.global_position = _unlock_view._trunk_art.global_position
		_chest.size = _unlock_view._trunk_art.size * _unlock_view.scale
		_chest.visible = false
		_chest.open_up(false)


func _raise_will_chrome() -> void:
	## Title, Will bar, foot message, and Got it stay above the fitted panels.
	if _title != null:
		_title.z_index = 30
		_title.visible = true
	if _bar != null:
		_bar.z_index = 30
		_bar.visible = true
	if _foot != null:
		_foot.z_index = 30
		## Move to end of stage so draw order wins over panels.
		var stage: Node = _foot.get_parent()
		if stage != null:
			stage.move_child(_foot, -1)
	if _btn != null:
		_btn.z_index = 31
		var stage2: Node = _btn.get_parent()
		if stage2 != null:
			stage2.move_child(_btn, -1)


func _on_view_card_hovered(kind: String, card_id: String, slot: Control) -> void:
	## Will hover: main may leave this disconnected (Ability already on face). Emit anyway.
	card_hovered.emit(kind, card_id, slot)


func _lay_biome() -> void:
	_row.scale = Vector2.ONE
	_row.position = Vector2.ZERO
	if _unlock_view != null:
		_unlock_view.visible = false
		_unlock_view.scale = Vector2.ONE
		_unlock_view.position = Vector2.ZERO
	_banner.visible = true
	_banner.position = Vector2(140, 130)
	_banner.size = Vector2(1400, 500)
	_portal_frame.visible = true
	_seal.position = Vector2(VIEW.x * 0.5 - 66, 160)
	## Stirring Next — honest global unlock-track forecast (not biome-local).
	_stirring.visible = true
	_stirring.position = Vector2(120, 660)
	_stirring.size = Vector2(1440, 140)
	var head := Label.new()
	GAME_FONTS.dress_card_title(head, 32)
	head.text = STYLE.stirring_title()
	head.add_theme_color_override("font_color", Color("ffe2a0"))
	head.add_theme_color_override("font_outline_color", Color("1a0c06"))
	head.add_theme_constant_override("outline_size", 8)
	head.position = Vector2(0, 0)
	head.size = Vector2(400, 40)
	_stirring.add_child(head)
	var hint := Label.new()
	GAME_FONTS.dress_body(hint, 16, true)
	hint.text = STYLE.stirring_hint()
	hint.add_theme_color_override("font_color", STYLE.STIRRING_INK)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.position = Vector2(420, 6)
	hint.size = Vector2(1000, 36)
	_stirring.add_child(hint)
	var row := HBoxContainer.new()
	row.position = Vector2(0, 48)
	row.size = Vector2(1440, 88)
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_stirring.add_child(row)
	if _stirring_cards.is_empty():
		var empty := Label.new()
		GAME_FONTS.dress_body(empty, 18, true)
		empty.text = COPY.text("will.reveal.stirring_empty", "Nothing stirring yet.")
		empty.add_theme_color_override("font_color", STYLE.STIRRING_INK)
		row.add_child(empty)
	else:
		for c in _stirring_cards:
			row.add_child(_stirring_chip(c))


func _stirring_chip(c: Dictionary) -> Control:
	var wrap := PanelContainer.new()
	wrap.custom_minimum_size = Vector2(120, 84)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1a1218")
	sb.border_color = RANKS.metal(clampi(int(c.get("rank", 1)), 1, 3))
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	wrap.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	wrap.add_child(col)
	var pic := TextureRect.new()
	pic.texture = c.get("tex", null) as Texture2D
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.custom_minimum_size = Vector2(48, 48)
	pic.modulate = Color(0.15, 0.12, 0.1, 1.0) ## silhouette — upcoming, not revealed
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(pic)
	var nm := Label.new()
	nm.text = str(c.get("name", "?"))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.clip_text = true
	GAME_FONTS.dress_body(nm, 12, true)
	nm.add_theme_color_override("font_color", Color("e6d7c4"))
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(nm)
	return wrap




## One unlock card. Face down it is a card back: its rarity or rank, and a small picture
## (an item) or a breathing dark shape (a monster). Face up it is the real thing: the
## item's own in-game card, or the monster alive with its HP and Attack under it. Once it
## has been looked at it shrinks to a small tile beside its counter.
class Slot extends Control:
	signal pointed(slot: Control, on: bool)
	signal pressed(slot: Control)

	var kind: String = "item"
	var rank: int = 1
	var card_id: String = ""
	## Which item (or monster) of the notch this is, and which pair it comes out with.
	var index: int = 0
	var pair: int = 0
	var flipped: bool = false
	var chipped: bool = false
	var busy: bool = false
	var full_size: Vector2 = ITEM_SIZE
	## The card back. (Older tests know it as the crate.)
	var _crate: Control
	var _face: Control
	var _chip: Control
	var _catch: Control
	## The picture on the back: the item's small sprite, or the monster's dark shape.
	var _shade: AnimSprite
	## The monster, alive, on the face.
	var _sprite: AnimSprite
	## The item's real in-game card.
	var _real: Control
	var hp_icon: StatIcon
	var atk_icon: StatIcon
	var _active: bool = false
	var _hot: bool = false
	var _clock: float = 0.0
	var _step_tw: Tween

	func build(c: Dictionary, p_kind: String, p_index: int = 0, p_pair: int = 0) -> void:
		kind = p_kind
		rank = clampi(int(c.get("rank", 1)), 1, 3)
		card_id = str(c.get("id", ""))
		index = p_index
		pair = p_pair
		full_size = MON_SIZE if kind == "monster" else ITEM_SIZE
		size = full_size
		custom_minimum_size = full_size
		pivot_offset = full_size * 0.5
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_ALWAYS
		_crate = _monster_back(c) if kind == "monster" else _item_back(c)
		_crate.name = "CardBack"
		add_child(_crate)
		_face = _monster_face(c) if kind == "monster" else _item_face(c)
		_face.name = "CardFace"
		_face.visible = false
		add_child(_face)
		_chip = _make_chip(c)
		_chip.name = "Chip"
		_chip.visible = false
		add_child(_chip)
		_catch = Control.new()
		_catch.name = "Pointer"
		_catch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_catch.mouse_filter = Control.MOUSE_FILTER_STOP
		_catch.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_catch.mouse_entered.connect(_on_in)
		_catch.mouse_exited.connect(_on_out)
		_catch.gui_input.connect(_on_gui)
		add_child(_catch)

	## Boss cards wear red; everything else its rank's metal.
	func rim() -> Color:
		if kind == "monster" and STYLE.is_boss_id(card_id, rank):
			return Color("c41e1e")
		return RANKS.metal(rank)

	func rank_name() -> String:
		return STYLE.monster_rank_name(rank) if kind == "monster" else STYLE.item_rank_name(rank)

	func _frames_of(c: Dictionary) -> Array:
		var out: Array = []
		var raw: Variant = c.get("frames", null)
		if typeof(raw) == TYPE_ARRAY:
			for f in raw:
				if f is Texture2D:
					out.append(f)
		if out.is_empty() and c.get("tex", null) is Texture2D:
			out.append(c["tex"])
		return out

	func _back_panel(bg: Color) -> Panel:
		var p := Panel.new()
		p.size = full_size
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = rim()
		sb.set_border_width_all(6)
		sb.set_corner_radius_all(14)
		sb.shadow_color = Color(0, 0, 0, 0.55)
		sb.shadow_size = 12
		sb.shadow_offset = Vector2(0, 6)
		p.add_theme_stylebox_override("panel", sb)
		return p

	func _badge_strip(y: float) -> CenterContainer:
		var top := CenterContainer.new()
		top.position = Vector2(0, y)
		top.size = Vector2(full_size.x, 34)
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(STYLE.rarity_badge("monster" if kind == "monster" else "item", rank))
		return top

	func _wax(p: Control) -> void:
		if not ResourceLoader.exists(STRIP.SEAL):
			return
		var seal := TextureRect.new()
		seal.texture = load(STRIP.SEAL) as Texture2D
		seal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		seal.size = Vector2(44, 44)
		seal.position = Vector2(full_size.x * 0.5 - 22.0, full_size.y - 68.0)
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(seal)

	func _spot(col: Color, r: Rect2, strength: float) -> TextureRect:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(col, strength), Color(col, 0.0)])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		var t := TextureRect.new()
		t.texture = gt
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.position = r.position
		t.size = r.size
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return t

	## An item face down: its rarity's colour and badge, and its small picture in a medal.
	func _item_back(c: Dictionary) -> Control:
		var p := _back_panel(Color("21160f"))
		var art := BackArt.new()
		art.col = rim()
		art.size = full_size
		art.medal = 70.0
		p.add_child(art)
		p.add_child(_badge_strip(26.0))
		_shade = AnimSprite.new()
		_shade.frames = _frames_of(c)
		_shade.size = Vector2(88, 88)
		_shade.position = full_size * 0.5 - Vector2(44, 44)
		p.add_child(_shade)
		_wax(p)
		return p

	## A monster face down: its rank, and its shape breathing in the dark.
	func _monster_back(c: Dictionary) -> Control:
		var p := _back_panel(Color("100e16"))
		var art := BackArt.new()
		art.col = rim()
		art.size = full_size
		p.add_child(art)
		p.add_child(_spot(rim().lightened(0.25), Rect2(-10, 50, full_size.x + 20, full_size.y - 110), 0.85))
		p.add_child(_badge_strip(26.0))
		_shade = AnimSprite.new()
		_shade.frames = _frames_of(c)
		_shade.tint = Color(0.03, 0.02, 0.05)
		_shade.breathe = true
		_shade.size = Vector2(full_size.x - 120, full_size.y - 230)
		_shade.position = Vector2(60, 100)
		p.add_child(_shade)
		_wax(p)
		return p

	## An item face up: its own in-game card, a little larger. With no real card to show
	## (a caller that sent none) a plain card with the same words stands in.
	func _item_face(c: Dictionary) -> Control:
		var node: Variant = c.get("node", null)
		if not (node is Control) or not is_instance_valid(node):
			return _plain_item_face(c)
		_real = node
		var holder := Control.new()
		holder.size = full_size
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _real.get_parent() != null:
			_real.get_parent().remove_child(_real)
		holder.add_child(_real)
		_fit_real.call_deferred()
		return holder

	func _fit_real() -> void:
		if _real == null or not is_instance_valid(_real):
			return
		var need: Vector2 = _real.get_combined_minimum_size()
		if need.x < 1.0 or need.y < 1.0:
			return
		_real.size = need
		var k: float = minf(full_size.x / need.x, full_size.y / need.y)
		_real.pivot_offset = Vector2.ZERO
		_real.scale = Vector2(k, k)
		_real.position = (full_size - need * k) * 0.5

	func _plain_item_face(c: Dictionary) -> Control:
		var p := PanelContainer.new()
		p.size = full_size
		p.custom_minimum_size = full_size
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", STYLE.trunk_panel_style(rank))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 8)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(col)
		col.add_child(STYLE.rarity_badge("item", rank))
		col.add_child(_title_label(str(c.get("name", "")), 28))
		var pic := TextureRect.new()
		pic.texture = c.get("tex", null) as Texture2D
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(150, 150)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(pic)
		var body := STYLE.make_ability_rtl(maxi(16, LEGIBLE.FLOOR_CARD_RULES), Color("e6d7c4"))
		body.custom_minimum_size = Vector2(full_size.x - 36, 80)
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(body)
		STYLE.fill_ability_block(body, str(c.get("line", "")), true)
		return p

	func _title_label(text: String, px: int) -> Label:
		var title := Label.new()
		title.text = text
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		GAME_FONTS.dress_card_title(title, px)
		title.add_theme_color_override("font_color", Color("f4ede3"))
		title.add_theme_color_override("font_outline_color", Color("100e0c"))
		title.add_theme_constant_override("outline_size", 6)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return title

	## A monster face up: rank, name, the monster itself in its idle, then HP and Attack
	## right under its feet with the numbers inside the heart and the Attack burst, then
	## what it does.
	func _monster_face(c: Dictionary) -> Control:
		var p := Panel.new()
		p.size = full_size
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", STYLE.stage_panel_style(rank, STYLE.is_boss_id(card_id, rank)))
		p.add_child(_badge_strip(14.0))
		var title := _title_label(str(c.get("name", "")), 30)
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		title.clip_text = true
		title.position = Vector2(12, 48)
		title.size = Vector2(full_size.x - 24, 40)
		p.add_child(title)
		var call := str(c.get("call", "")).strip_edges()
		if call != "":
			var call_lab := Label.new()
			call_lab.text = call
			call_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			call_lab.clip_text = true
			GAME_FONTS.dress_body(call_lab, 16, true)
			call_lab.add_theme_color_override("font_color", Color("e8c36a"))
			call_lab.position = Vector2(12, 88)
			call_lab.size = Vector2(full_size.x - 24, 22)
			call_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_child(call_lab)
		p.add_child(_spot(Color(0.95, 0.82, 0.45), Rect2(40, 96, full_size.x - 80, 250), 0.28))
		_sprite = AnimSprite.new()
		_sprite.frames = _frames_of(c)
		_sprite.position = Vector2(70, 116)
		_sprite.size = Vector2(full_size.x - 140, 204)
		p.add_child(_sprite)
		## HP and Attack sit directly under the sprite.
		var stats: Array = []
		var hp := str(c.get("hp", "")).strip_edges()
		var atk := str(c.get("atk", "")).strip_edges()
		if hp != "":
			hp_icon = StatIcon.new()
			hp_icon.show_stat(true, hp)
			stats.append(hp_icon)
		if atk != "":
			atk_icon = StatIcon.new()
			atk_icon.show_stat(false, atk)
			stats.append(atk_icon)
		var gap := 22.0
		var row_w: float = StatIcon.SIDE * stats.size() + gap * maxi(0, stats.size() - 1)
		for i in stats.size():
			(stats[i] as Control).position = Vector2((full_size.x - row_w) * 0.5 + (StatIcon.SIDE + gap) * i, 324)
			p.add_child(stats[i])
		var line := str(c.get("line", "")).strip_edges()
		if line != "":
			var body := STYLE.make_ability_rtl(maxi(16, LEGIBLE.FLOOR_CARD_RULES), Color("e6d7c4"))
			body.name = "Ability"
			body.fit_content = false
			body.clip_contents = true
			body.position = Vector2(22, 408)
			body.size = Vector2(full_size.x - 44, full_size.y - 408 - 14)
			p.add_child(body)
			STYLE.fill_ability_block(body, line, false)
			body.text = "[center]%s[/center]" % body.text
		return p

	func _make_chip(c: Dictionary) -> Control:
		var p := Panel.new()
		p.size = CHIP
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("1c1218")
		sb.border_color = rim()
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		p.add_theme_stylebox_override("panel", sb)
		var pic := TextureRect.new()
		pic.texture = c.get("tex", null) as Texture2D
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.position = Vector2(4, 4)
		pic.size = CHIP - Vector2(8, 8)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(pic)
		return p

	func pointed_at() -> bool:
		return _hot

	func show_face() -> void:
		flipped = true
		rotation = 0.0
		_crate.visible = false
		_crate.modulate = Color.WHITE
		_face.visible = not chipped
		_fit_real()

	## Older callers: face up or face down.
	func shown(on: bool) -> void:
		if on:
			show_face()
			return
		flipped = false
		_face.visible = false
		_crate.visible = not chipped
		_crate.modulate = Color.WHITE

	func set_active(on: bool) -> void:
		_active = on

	## The build-up on the card back, 0 to 1: an item's back spins up and trembles, a
	## monster's shape swells and strains.
	func wind_up(t: float) -> void:
		_crate.modulate = Color.WHITE.lerp(Color(1.3, 1.22, 1.05), t)
		if kind == "monster":
			scale = Vector2.ONE * (1.0 + 0.05 * t)
			rotation = sin(t * 60.0) * 0.022 * t
			if _shade != null:
				_shade.grow = 1.0 + 0.16 * t
		else:
			scale = Vector2.ONE * (1.0 + 0.08 * t * t)
			rotation = sin(t * 40.0) * 0.05 * t

	## The monster comes out of the dark toward the player: small and shadowed to a
	## little too big, then settled.
	func step_forward() -> void:
		if _sprite == null:
			return
		_kill_step()
		_sprite.grow = 0.62
		_sprite.lift = 26.0
		_sprite.tint = Color(0.12, 0.1, 0.16)
		_step_tw = create_tween()
		_step_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_step_tw.set_ignore_time_scale(true)
		_step_tw.tween_property(_sprite, "grow", 1.14, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_step_tw.parallel().tween_property(_sprite, "lift", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_step_tw.parallel().tween_property(_sprite, "tint", Color.WHITE, 0.24)
		_step_tw.tween_property(_sprite, "grow", 1.0, 0.16).set_trans(Tween.TRANS_SINE)

	func _kill_step() -> void:
		if _step_tw != null and _step_tw.is_valid():
			_step_tw.kill()
		_step_tw = null
		if _sprite != null:
			_sprite.grow = 1.0
			_sprite.lift = 0.0
			_sprite.tint = Color.WHITE

	## Put away: a small tile at `at`.
	func become_chip(at: Vector2) -> void:
		_kill_step()
		chipped = true
		busy = false
		_face.visible = false
		_crate.visible = false
		_chip.visible = true
		size = CHIP
		custom_minimum_size = CHIP
		pivot_offset = CHIP * 0.5
		scale = Vector2.ONE
		rotation = 0.0
		modulate.a = 1.0
		position = at

	## On the table, full size, at `at`.
	func rest_at(at: Vector2) -> void:
		_kill_step()
		chipped = false
		_chip.visible = false
		size = full_size
		custom_minimum_size = full_size
		pivot_offset = full_size * 0.5
		scale = Vector2.ONE
		rotation = 0.0
		position = at
		_face.visible = flipped
		_crate.visible = not flipped

	func reading() -> bool:
		return _hot and flipped

	func read(on: bool) -> void:
		_hot = on
		pointed.emit(self, on)

	func _on_in() -> void:
		_hot = true
		if not busy:
			scale = Vector2(1.18, 1.18) if chipped else Vector2(1.03, 1.03)
		pointed.emit(self, true)

	func _on_out() -> void:
		_hot = false
		if not busy:
			scale = Vector2.ONE
		pointed.emit(self, false)

	func _on_gui(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit(self)
			_catch.accept_event()

	func _process(delta: float) -> void:
		if flipped or busy or not visible:
			return
		## The card a click turns next glows; one still waiting its turn sits back.
		if _active:
			_clock += delta / maxf(0.01, Engine.time_scale)
			_crate.modulate = Color.WHITE.lerp(Color(1.22, 1.16, 1.02), 0.5 + 0.5 * sin(_clock * 5.0))
		else:
			_crate.modulate = Color(0.74, 0.74, 0.8)


## A picture that plays its frames in a loop, standing on the bottom of its box.
class AnimSprite extends Control:
	var frames: Array = []
	var fps: float = 5.0
	var tint: Color = Color.WHITE
	var breathe: bool = false
	var grow: float = 1.0
	var lift: float = 0.0
	var _t: float = 0.0
	var _still: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _ready() -> void:
		_still = JUICE.reduce_motion_enabled(self)

	func frame_index() -> int:
		if frames.size() <= 1 or _still:
			return 0
		return int(_t * fps) % frames.size()

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_t += delta / maxf(0.01, Engine.time_scale)
		queue_redraw()

	func _draw() -> void:
		if frames.is_empty():
			return
		var tex: Texture2D = frames[frame_index()] as Texture2D
		if tex == null:
			return
		var k: float = minf(size.x / maxf(1.0, tex.get_width()), size.y / maxf(1.0, tex.get_height())) * grow
		if breathe and not _still:
			k *= 1.0 + 0.025 * sin(_t * 2.4)
		var d: Vector2 = tex.get_size() * k
		draw_texture_rect(tex, Rect2(Vector2((size.x - d.x) * 0.5, size.y - d.y - lift), d), false, tint)


## A heart or the Attack burst with its number inside it, large enough to read at a glance.
class StatIcon extends Control:
	const SIDE := 76.0
	var is_heart: bool = true
	var num_text: String = ""
	var _tex: Texture2D
	var _region := Rect2()
	var _font: Font

	func _init() -> void:
		size = Vector2(SIDE, SIDE)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func show_stat(heart: bool, text: String) -> void:
		is_heart = heart
		num_text = text
		_font = GAME_FONTS.body_bold()
		if heart:
			_tex = HEARTS.full()
		elif ResourceLoader.exists(BURST):
			_tex = load(BURST) as Texture2D
		if _tex != null:
			_region = Rect2(Vector2.ZERO, _tex.get_size())
			var img: Image = _tex.get_image()
			if img != null:
				var used: Rect2i = img.get_used_rect()
				if used.size.x >= 1 and used.size.y >= 1:
					_region = Rect2(used)
		queue_redraw()

	## The size the number is drawn at: it always fits inside the icon.
	func number_px() -> int:
		return 32 if num_text.length() <= 1 else (26 if num_text.length() == 2 else 20)

	func _draw() -> void:
		var px: float = SIDE - 8.0
		var rect := Rect2((size - Vector2(px, px)) * 0.5, Vector2(px, px))
		if _tex != null:
			for k in 8:
				var o := Vector2.from_angle(float(k) * TAU / 8.0) * 3.0
				draw_texture_rect_region(_tex, Rect2(rect.position + o, rect.size), _region, Color("100e0c"))
			draw_texture_rect_region(_tex, rect, _region, Color.WHITE)
		if _font == null or num_text == "":
			return
		var fs: int = number_px()
		var tsz: Vector2 = _font.get_string_size(num_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		## A heart's weight sits a little above its middle.
		var mid: Vector2 = size * 0.5 + Vector2(0, -3.0 if is_heart else 0.0)
		var at := Vector2(mid.x - tsz.x * 0.5, mid.y + fs * 0.35)
		draw_string_outline(_font, at, num_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, Color("100e0c"))
		draw_string(_font, at, num_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


## The printed back of a card: a frame, a quiet lattice in the card's colour, and for an
## item a medal for its small picture.
class BackArt extends Control:
	var col: Color = Color.WHITE
	var medal: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var inner := Rect2(Vector2(16, 16), size - Vector2(32, 32))
		draw_rect(inner, Color(col, 0.5), false, 2.0)
		var step := 36.0
		var y: float = inner.position.y + step * 0.5
		var row := 0
		while y < inner.end.y - 8.0:
			var x: float = inner.position.x + step * (0.5 if row % 2 == 0 else 1.0)
			while x < inner.end.x - 8.0:
				var c := Vector2(x, y)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 0), c + Vector2(0, 7), c + Vector2(-7, 0)]), Color(col, 0.10))
				x += step
			y += step * 0.5
			row += 1
		if medal > 0.0:
			var mid: Vector2 = size * 0.5
			draw_circle(mid, medal + 6.0, Color(0.05, 0.03, 0.02, 0.9))
			draw_arc(mid, medal + 6.0, 0.0, TAU, 56, col, 4.0, true)
			draw_arc(mid, medal - 4.0, 0.0, TAU, 56, Color(col, 0.45), 1.5, true)


## The small heirloom chest the cards come out of.
class Chest extends Control:
	var is_open: bool = false
	var _shut_tex: Texture2D
	var _open_tex: Texture2D
	var _hop: float = 0.0
	var _clock: float = 0.0

	func _init() -> void:
		size = CHEST_SIZE
		custom_minimum_size = CHEST_SIZE
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		process_mode = Node.PROCESS_MODE_ALWAYS
		_open_tex = STYLE.trunk_texture()
		_shut_tex = load(CHEST_SHUT) as Texture2D if ResourceLoader.exists(CHEST_SHUT) else _open_tex

	func open_up(lively: bool) -> void:
		is_open = true
		_hop = 1.0 if lively else 0.0
		queue_redraw()

	func shut() -> void:
		is_open = false
		_hop = 0.0
		queue_redraw()

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		var step: float = delta / maxf(0.01, Engine.time_scale)
		_clock += step
		_hop = maxf(0.0, _hop - step * 3.0)
		if is_open or _hop > 0.0:
			queue_redraw()

	func _draw() -> void:
		var tex: Texture2D = _open_tex if is_open else _shut_tex
		if tex == null:
			return
		if is_open:
			var glow: float = 0.16 + 0.07 * sin(_clock * 3.0)
			draw_circle(Vector2(size.x * 0.5, size.y * 0.3), 70.0, Color(0.95, 0.76, 0.3, glow))
			draw_circle(Vector2(size.x * 0.5, size.y * 0.3), 40.0, Color(1.0, 0.94, 0.7, glow))
		var k: float = minf(size.x / tex.get_width(), size.y / tex.get_height()) * (1.0 + 0.2 * sin(PI * _hop))
		var d: Vector2 = tex.get_size() * k
		draw_texture_rect(tex, Rect2(Vector2((size.x - d.x) * 0.5, size.y - d.y), d), false)


## Screen back: solid with slow rays; portal mode warms the glow.
class Backdrop extends Control:
	var gold: bool = false
	var portal: bool = false
	var _clock: float = 0.0

	func _process(delta: float) -> void:
		if is_visible_in_tree() and not JUICE.reduce_motion_enabled(self):
			_clock += delta
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("100a12") if portal else Color("150d14"))
		var c := Vector2(size.x * 0.5, 480.0 if portal else 500.0)
		var ray: Color = Color("e8b84a") if (gold or portal) else Color("8a3a2c")
		for i in 14:
			var a: float = _clock * 0.05 + float(i) * TAU / 14.0
			draw_colored_polygon(PackedVector2Array([
				c, c + Vector2.RIGHT.rotated(a) * 1300.0, c + Vector2.RIGHT.rotated(a + 0.2) * 1300.0
			]), Color(ray, 0.12 if portal else 0.10))
		for i in 6:
			draw_circle(c, 640.0 - i * 90.0, Color(ray, 0.04 if portal else 0.03))
		draw_rect(Rect2(0, size.y - 250.0, size.x, 250.0), Color(0.05, 0.03, 0.05, 0.75))


## Cinemascope letterbox + biome-tinted ember rim over the portal art.
class PortalFrame extends Control:
	var tint: Color = Color("e8b84a")
	var _clock: float = 0.0

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_clock += delta
			queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_clock * 1.4)
		var art := Rect2(140, 130, 1400, 500)
		STYLE.draw_portal_glow(self, art, tint, pulse)
		## Ember sparks along the bars.
		for i in range(16):
			var p: float = fmod(_clock * 0.12 + float(i) * 0.17, 1.0)
			var x: float = art.position.x + fmod(float(i) * 97.0 + _clock * 40.0, art.size.x)
			var y: float = art.position.y + 18.0 + sin(p * PI) * 10.0
			draw_circle(Vector2(x, y), 1.8, Color(tint.r, tint.g, tint.b, 0.35 * sin(p * PI)))
			var y2: float = art.end.y - 18.0 - sin(p * PI) * 10.0
			draw_circle(Vector2(x, y2), 1.8, Color(tint.r, tint.g, tint.b, 0.35 * sin(p * PI)))


## Sparks, flashes, the item's gathering swirl, the monster's shockwave, and the motes
## that run from the Will bar to the chest.
class BurstFx extends Control:
	var _bits: Array = []
	var _flash: Array = []
	var _swirls: Array = []
	var _rings: Array = []
	var _motes: Array = []
	var _twinkles: Array = []

	func burst(at: Vector2, col: Color, n: int) -> void:
		_flash.append({"at": at, "t": 0.0, "col": col})
		for i in n:
			var way := Vector2.RIGHT.rotated(randf() * TAU)
			_bits.append({"at": at + way * 40.0, "v": way * randf_range(320.0, 900.0), "t": 0.0, "life": randf_range(0.4, 0.8), "px": randf_range(8.0, 20.0), "col": col if i % 3 else Color("fff3d0")})
		queue_redraw()

	## Motes circling in toward `at`, faster and tighter, for `dur` seconds.
	func swirl(at: Vector2, col: Color, dur: float) -> void:
		_swirls.append({"at": at, "col": col, "t": 0.0, "dur": dur})
		queue_redraw()

	## One ring thrown outward from a heavy hit.
	func ring(at: Vector2, col: Color) -> void:
		_rings.append({"at": at, "col": col, "t": 0.0})
		queue_redraw()

	## Small four-point stars that blink on around `at` and fade.
	func sparkle(at: Vector2, col: Color, n: int = 12) -> void:
		for i in n:
			var way := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(60.0, 240.0)
			_twinkles.append({"at": at + way, "col": col if i % 2 else Color("fff8e0"), "t": -randf_range(0.0, 0.18), "life": randf_range(0.35, 0.6), "px": randf_range(8.0, 18.0)})
		queue_redraw()

	## `n` motes running from `from` to `to` along a soft arc.
	func stream(from: Vector2, to: Vector2, col: Color, n: int) -> void:
		for i in n:
			_motes.append({"from": from + Vector2(randf_range(-10, 10), randf_range(-6, 6)), "to": to + Vector2(randf_range(-16, 16), randf_range(-8, 8)), "bend": Vector2(randf_range(-60, 60), randf_range(-30, 10)), "t": -0.02 * i, "dur": randf_range(0.26, 0.36), "col": col})
		queue_redraw()

	func busy() -> bool:
		return not (_bits.is_empty() and _flash.is_empty() and _swirls.is_empty() and _rings.is_empty() and _motes.is_empty() and _twinkles.is_empty())

	func _process(delta: float) -> void:
		if not busy():
			return
		var step: float = delta / maxf(0.01, Engine.time_scale)
		for b in _bits:
			b.t += step
			b.v = (b.v as Vector2) * (1.0 - 2.2 * step) + Vector2(0, 900.0 * step)
			b.at = (b.at as Vector2) + (b.v as Vector2) * step
		for f in _flash + _swirls + _rings + _motes + _twinkles:
			f.t += step
		_bits = _bits.filter(func(b): return b.t < b.life)
		_flash = _flash.filter(func(f): return f.t < 0.3)
		_swirls = _swirls.filter(func(f): return f.t < f.dur)
		_rings = _rings.filter(func(f): return f.t < 0.42)
		_motes = _motes.filter(func(f): return f.t < f.dur)
		_twinkles = _twinkles.filter(func(f): return f.t < f.life)
		queue_redraw()

	func _draw() -> void:
		for f in _flash:
			var t: float = f.t / 0.3
			draw_circle(f.at, lerpf(90.0, 330.0, t), Color(f.col, 0.5 * (1.0 - t)))
			draw_circle(f.at, lerpf(60.0, 190.0, t), Color(1, 0.95, 0.8, 0.45 * (1.0 - t)))
		for r in _rings:
			var t: float = r.t / 0.42
			draw_arc(r.at, lerpf(120.0, 460.0, sqrt(t)), 0.0, TAU, 72, Color(r.col, 0.85 * (1.0 - t)), lerpf(22.0, 3.0, t), true)
			draw_arc(r.at, lerpf(90.0, 380.0, sqrt(t)), 0.0, TAU, 72, Color(1, 0.92, 0.8, 0.5 * (1.0 - t)), lerpf(8.0, 1.0, t), true)
		for s in _swirls:
			var k: float = clampf(s.t / s.dur, 0.0, 1.0)
			var reach: float = lerpf(250.0, 40.0, k * k)
			for j in 18:
				var a: float = float(j) * TAU / 18.0 + s.t * lerpf(4.0, 16.0, k) * (1.0 if j % 2 == 0 else 1.25)
				var at: Vector2 = (s.at as Vector2) + Vector2(cos(a), sin(a) * 0.82) * reach * (1.0 if j % 3 else 0.72)
				var px: float = lerpf(6.0, 13.0, k)
				draw_rect(Rect2(at - Vector2(px, px) * 0.5, Vector2(px, px)), Color(s.col if j % 2 else Color("fff3d0"), 0.25 + 0.7 * k))
			draw_circle(s.at, lerpf(30.0, 150.0, k), Color(s.col, 0.10 * k))
		for m in _motes:
			if m.t < 0.0:
				continue
			var t: float = clampf(m.t / m.dur, 0.0, 1.0)
			var at: Vector2 = (m.from as Vector2).lerp(m.to, t * t) + (m.bend as Vector2) * sin(PI * t)
			var px: float = lerpf(11.0, 6.0, t)
			draw_rect(Rect2(at - Vector2(px, px) * 0.5, Vector2(px, px)), m.col)
			draw_rect(Rect2(at - Vector2(px, px) * 0.25, Vector2(px, px) * 0.5), Color("fffbe8"))
		for w in _twinkles:
			if w.t < 0.0:
				continue
			var t: float = w.t / w.life
			var r: float = w.px * sin(PI * t)
			if r < 1.5:
				continue
			var c: Vector2 = w.at
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.22, -r * 0.22), c + Vector2(r, 0), c + Vector2(r * 0.22, r * 0.22), c + Vector2(0, r), c + Vector2(-r * 0.22, r * 0.22), c + Vector2(-r, 0), c + Vector2(-r * 0.22, -r * 0.22)]), Color(w.col, 0.95))
		for b in _bits:
			var px: float = b.px * (1.0 - b.t / b.life)
			draw_rect(Rect2((b.at as Vector2) - Vector2(px, px) * 0.5, Vector2(px, px)), b.col)
