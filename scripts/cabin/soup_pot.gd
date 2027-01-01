extends Control
## Bartleby's soup pot, in the rest room between dungeons. A child of rope_exit.
##
## This is only the show: items fly in, pips rack up, it boils, it goes off, and each
## reward is handed over. Main owns what is true (the hand, HP, Moves, who gets weaker)
## and calls the play_* / pick_* steps in order. A click hurries it along.

signal pot_pressed
signal hovered_item(it: Dictionary, card: Control)
signal unhovered_item

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const BOSS_PREVIEW := preload("res://scripts/ui/boss_preview.gd")
const DELVE_DRAFT := preload("res://scripts/delve_draft.gd")
const SOUP_RULES := preload("res://scripts/soup_rules.gd")
const SOUP_RECEIPT := preload("res://scripts/soup_receipt.gd")
const COMFORT := preload("res://scripts/comfort.gd")

const ART := "res://assets/dungeon/home/soup/"
const PX := 4.0
## Pot art is 88×84 (was 76×80), drawn at 4×. Same centre x (532) and same bottom (882),
## so the pot stands where it did; the extra pixels are margin for steam and drips.
const POT := Rect2(356, 546, 352, 336)
const POT_ART := Vector2(88, 84)
const POT_HIT := Rect2(392, 600, 280, 280)
const MOUTH := Vector2(532, 644)
const SPOON_REST := Vector2(552, 480)
const COUNT_RECT := Rect2(412, 404, 240, 72)
const COUNT_PLATE := Rect2(452, 406, 160, 68)
## HP, Moves and Rerolls: hang on top of the soup pot (Wave 2 Batch D — earlier placement).
## The HP / Moves board (Wave 3 Batch 4): down and left of where it used to hang, in the
## wall space the tally marks left free, well clear of the ladder. Its size is worked out
## from what it holds (six hearts, the boots under them, the soup bowls behind the first
## half of each row, the Reroll column), so every icon sits inside the frame with an even
## margin all round.
const VITALS := Rect2(316, 242, 356, 110)
## The sign frame is drawn this far outside VITALS (plank border 20 px, bottom lip 28 px).
const SIGN_GROW_TL := Vector2(20, 16)
const SIGN_GROW_BR := Vector2(20, 24)
const SIGN_INK := Color("3a2414")
const POOL_NATIVE := Vector2(46, 20)
const SLOTS := 6 ## hearts and feet that fit across the health board
const HEART_Y := 12.0
const FOOT_Y := 58.0
const REROLL_X := 298.0 ## its own column, right of the hearts and boots
const SLOT_X0 := 16.0
const SLOT_STEP := 44.0
## The "Waiting in ..." stack owns the strip of wall above the hanging area sign
## (rope_exit.BIOME_SIGN starts at y = 243). It starts at the top of the screen and
## boss_preview.MAX_STACK_H keeps its bottom at y = 235, clear of the sign (Nathan F5,
## 2026-12-26: the second card used to sit on top of the sign).
## Right-hand end of the wall, over the portal. Grandpa's Will hangs to its left
## (will_strip REST_X), so the two never touch.
const BOSSES_AT := Vector2(1266, 6)
const CAPTION := Rect2(24, 904, 700, 64) ## under the pot, clear of the haul
const TOKEN := 96.0
const TOKEN_Y := 236.0
const TOKEN_MID_X := 840.0
const PICK_MID := Vector2(840, 590)
const FAST := 3.5
## Holding Space or Shift runs the show faster still, for as long as it is held.
const HOLD := 7.0
## Picking a weaker monster: one or two trees, each a current monster over the 1–3 it can become.
## Slots hold the real RestMount monster card at an integer scale (2× when it fits, else 1×).
## Directive line (Spin): "Pick what the {rank} becomes." — above the trees, never under cards.
## Stay clear of biome strip, Grandpa's Will, Waiting bosses, delve score, soup pot, Sprout,
## holding tray, Feedback, and the directive line. Background art may sit under cards.
const HEAD_Y := 168.0 ## above VITALS / hearts; question must never sit under the cards
const TREE_Y := 244.0 ## just under the question; layout may push down, never up over the head
const HEAD_TREE_GAP := 16.0 ## air between the question baseline and the top cards
const TREE_GAP := 28.0 ## air between source columns
const BIG := Vector2(720, 440) ## room for a 2× RestMount plate (~348×~200) plus frame pad
const SMALL := Vector2(720, 440)
const SMALL_GAP := 16.0 ## air between option cards in a row — never negative / overlap
const OPT_GAP := 8.0 ## vertical air under the source before its option row (no tuck overlap)
const CARD_PAD := 8.0 ## rank-edge frame padding around the RestMount plate
const DELVE_CLEAR_X := 240.0 ## delve score panel right edge ~240 at 1680; keep tiles to its right
const PLATE_SCALE_MAX := 2 ## prefer whole-number RestMount scale (Nearest); never blurry 1.5×
const BIOME_CLEAR := Rect2(106, 16, 560, 108)
const WILL_CLEAR := Rect2(924, 12, 330, 154)
const WAITING_CLEAR := Rect2(1266, 6, 400, 229)
const DELVE_CLEAR := Rect2(24, 400, 216, 300)
const FEEDBACK_CLEAR := Rect2(1460, 968, 204, 56)
const SPROUT_CLEAR := Rect2(720, 780, 160, 160) ## rope_exit Sprout feet ~733,795 at hub scale
const HEAD_CLEAR := Rect2(220, 160, 1240, 64) ## directive line band; tiles must stay below it
## Option layout: "row" = all options side-by-side; "grid" = 2+1 for 3 options that won't fit a row.
## Never stack with tuck — cards must not overlap each other.
const FLIP_AT := Vector2(840, 590)
const PORTAL := Vector2(1372, 660)
const RANK_COLORS := preload("res://scripts/ui/rank_colors.gd")
const RANK_EDGE := {1: RANK_COLORS.MINION, 2: RANK_COLORS.ELITE, 3: RANK_COLORS.BOSS}
const RANK_FILL := {1: Color("5a3520"), 2: Color("4a5260"), 3: Color("7a5a1c")}
const GOLD := Color("ffd84a")
const CREAM := Color("f0e6d8")
const INK := Color("100e0c")
const RANK_KEYS := {1: "minion", 2: "elite", 3: "boss"}
const ITEM_KEYS := {1: "common", 2: "uncommon", 3: "rare"}
const REROLL_ICON := "res://assets/icons/rotate.svg"
const SPARK_TEX := "res://assets/dungeon/vfx/star_04.png"
const SCORE_MOTES_MAX := 10
const MOTE := 56.0
const MOTE_GAP := 0.07
## Per-curse soup landing cues (same bus/db as cabin.soup_dud). Unknown duds keep the generic dud.
const SOUP_CURSE_CUES := {
	"spider_egg": &"cabin.soup_spider_egg",
	"gelatinous_cube_curse": &"cabin.soup_gelatinous_cube_curse",
	"rust": &"cabin.soup_rust",
	"toll": &"cabin.soup_toll",
	"blood_pact": &"cabin.soup_blood_pact",
	"exhaustion": &"cabin.soup_exhaustion",
}

## How fast the show runs. A click sets it to FAST; tests set it higher.
var speed: float = 1.0
var _holding: bool = false
var _hurry_hint ## "Hold Space to hurry", while the show runs at its slow pace
var _hurry_chip: NinePatchRect
var room ## rope_exit
var cabin

var _seq: int = 0
var _cooking: bool = false
var _awake: bool = false
var _done: bool = false
var _live: Array[Tween] = []
var tile_boost_factor: float = 1.0 ## RestMount re-layout factor for the live downgrade picker
var downgrade_option_row: bool = false ## true: options in a row (or grid first row); false unused
var downgrade_option_grid: bool = false ## true: 3 options as 2-on-top + 1-below (never overlapping)
var _pot: Control
var _fire: AnimatedSprite2D
var _soup: AnimatedSprite2D
var _spoon: TextureRect
var _in_pot: Control ## between the soup and the front of the pot
var _front: TextureRect
var _steam: AnimatedSprite2D ## bubble / boil steam, hidden at rest
var _drips: AnimatedSprite2D ## boil-over drips, hidden before boil
var _steam_state := ""
var _pot_hit: Control
var _count: Label
var _count_plate: NinePatchRect
var _count_n: int = 0
var _heat: float = 0.0
var _t: float = 0.0
var _vitals: Panel
var _vitals_sign: NinePatchRect ## the hanging sign frame behind the board (same art as the room's signs)
var _hearts: Array[TextureRect] = []
var _feet: Array[TextureRect] = []
var _feet_count: Label
var _reroll: TextureRect
var _reroll_count: Label
var _reroll_rule: ColorRect
var _bowl_hp: TextureRect
var _bowl_moves: TextureRect
var _topping := false
var _shown_hp: int = -1
var _shown_moves: int = -1
var _bosses
var _catcher: ColorRect
var _flash: ColorRect
var _tokens: Dictionary = {} ## order index -> TextureRect
var _fx: Control
var _heading: Label
var _caption
var _draft
var _trees: Control ## the two trees of monsters
var _held: PanelContainer ## what is in hand, under them
var _tree_picked: Dictionary = {} ## {big, small, rows} of the pick, for the show after it
var _picked: Variant = null
## Wave 3 Batch 4, the Dungeon Delve Score show. The score on the wall does not move until
## the pot is clicked and the soup has burst: the click throws a celebratory splash, the
## haul goes in, and when the soup bursts gold sparks fly from it to the score, which
## rolls up as they land. Counted for tests.
var explosions: int = 0
var score_motes: int = 0
var _score_sent: int = 0


func setup(p_room, p_cabin) -> void:
	room = p_room
	cabin = p_cabin
	name = "SoupPot"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 14
	_build_pot()
	_build_vitals()
	_bosses = BOSS_PREVIEW.new()
	_bosses.position = BOSSES_AT
	_bosses.visible = false
	add_child(_bosses)
	_build_stage()


func _tex(file: String) -> Texture2D:
	var path := ART + file + ".png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## A 4-frame horizontal strip (bubble / boil extras), drawn like the pot layers.
func _strip(file: String, fps: float) -> AnimatedSprite2D:
	var sp := AnimatedSprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.centered = false
	sp.scale = Vector2(PX, PX)
	sp.sprite_frames = _strip_frames(file, fps)
	sp.play("default")
	return sp


func _strip_frames(file: String, fps: float) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", fps)
	var t := _tex(file)
	if t != null:
		for i in 4:
			var at := AtlasTexture.new()
			at.atlas = t
			at.region = Rect2(POT_ART.x * i, 0, POT_ART.x, POT_ART.y)
			sf.add_frame("default", at)
	return sf


func _plate(tex: Texture2D, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = r.position
	t.size = r.size
	return t


func _loop(stem: String, fps: float) -> AnimatedSprite2D:
	var sp := AnimatedSprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.centered = false
	sp.scale = Vector2(PX, PX)
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", fps)
	for i in 4:
		var t := _tex("%s_f%d" % [stem, i])
		if t != null:
			sf.add_frame("default", t)
	sp.sprite_frames = sf
	sp.play("default")
	return sp


func _build_pot() -> void:
	_pot = Control.new()
	_pot.position = POT.position
	_pot.size = POT.size
	_pot.pivot_offset = POT.size * Vector2(0.5, 1.0)
	_pot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pot)
	var whole := Rect2(Vector2.ZERO, POT.size)
	_pot.add_child(_plate(_tex("pot_back"), whole))
	_soup = _loop("pot_soup", 5.0)
	_pot.add_child(_soup)
	## The ladle is its own layer on the full pot canvas, so it lines up with the pot.
	_spoon = _plate(_tex("pot_spoon"), whole)
	_spoon.pivot_offset = Vector2(34, 27) * PX
	_steam = _strip("pot_steam_bubble", 5.0)
	_steam.visible = false
	_pot.add_child(_steam)
	_pot.add_child(_spoon)
	_in_pot = Control.new()
	_in_pot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pot.add_child(_in_pot)
	_fire = _loop("pot_fire", 9.0)
	_pot.add_child(_fire)
	_front = _plate(_tex("pot_front"), whole)
	_pot.add_child(_front)
	_drips = _strip("pot_drips_boil", 5.0)
	_drips.visible = false
	_pot.add_child(_drips)
	_count = _label("", 56, GOLD)
	_count.position = COUNT_RECT.position
	_count.size = COUNT_RECT.size
	_count.pivot_offset = COUNT_RECT.size * 0.5
	_count.visible = false
	add_child(_count)
	## Polish: the pip count sits on a small brass nameplate, like the cabin's speaker plate.
	_count_plate = KIT.nine("ui/nameplate_9.png", Vector2(6, 4))
	_count_plate.name = "SoupCountPlate"
	_count_plate.z_index = _count.z_index - 1
	_count_plate.visible = false
	_count_plate.pivot_offset = COUNT_PLATE.size * 0.5
	add_child(_count_plate)
	move_child(_count_plate, _count.get_index())
	_count.add_theme_color_override("font_color", KIT.INK)
	_count.add_theme_constant_override("outline_size", 0)
	_pot_hit = Control.new()
	_pot_hit.name = "PotHit"
	_pot_hit.position = POT_HIT.position
	_pot_hit.size = POT_HIT.size
	_pot_hit.focus_mode = Control.FOCUS_ALL
	_pot_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_pot_hit.mouse_entered.connect(_on_pot_hover.bind(true))
	_pot_hit.mouse_exited.connect(func() -> void:
		if not _pot_hit.has_focus():
			_on_pot_hover(false)
	)
	_pot_hit.focus_entered.connect(_on_pot_hover.bind(true))
	_pot_hit.focus_exited.connect(func() -> void:
		if not _pot_hit.get_global_rect().has_point(_pot_hit.get_global_mouse_position()):
			_on_pot_hover(false)
	)
	_pot_hit.gui_input.connect(_on_pot_input)
	add_child(_pot_hit)


func _build_vitals() -> void:
	_vitals = Panel.new()
	_vitals.name = "Vitals"
	_vitals.position = VITALS.position
	_vitals.size = VITALS.size
	_vitals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Look: a hanging wooden sign like the room's other signs. The frame grows outside
	## VITALS so the hearts, boots and title keep their places.
	## Always up in this room (Wave 1): the choice here is made on these three numbers.
	_vitals_sign = KIT.ui_nine("rope/rope_sign_9.png", 24, 24, 24, 28)
	_vitals_sign.name = "VitalsSign"
	_vitals_sign.position = VITALS.position - SIGN_GROW_TL
	_vitals_sign.size = VITALS.size + SIGN_GROW_TL + SIGN_GROW_BR
	_vitals_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vitals_sign.z_index = 21 ## over the dimmer: what the soup buys lands here
	add_child(_vitals_sign)
	_vitals.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_vitals.z_index = 21
	add_child(_vitals)
	## The soup bowl: the first half of each row. Every rest room fills it for free.
	_bowl_hp = _bowl()
	_bowl_moves = _bowl()
	for i in SLOTS:
		var h := _plate(null, Rect2(_slot_x(i), HEART_Y, 40, 40))
		h.pivot_offset = Vector2(20, 20)
		_vitals.add_child(h)
		_hearts.append(h)
	for i in SLOTS:
		## Boots drawn at 2x native (48 px), the same 2 px screen pixel as the hearts.
		var f := _plate(_tex("token_move"), Rect2(_slot_x(i) - 4.0, FOOT_Y - 4.0, 48, 48))
		f.pivot_offset = Vector2(24, 24)
		_vitals.add_child(f)
		_feet.append(f)
	_feet_count = _label("", 28, SIGN_INK)
	_feet_count.add_theme_constant_override("outline_size", 0)
	_feet_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_feet_count.position = Vector2(_slot_x(1) - 2, FOOT_Y - 2)
	_feet_count.size = Vector2(160, 40)
	_vitals.add_child(_feet_count)
	## A thin rule sets the Reroll column apart from the hearts and boots.
	_reroll_rule = ColorRect.new()
	_reroll_rule.name = "VitalsRule"
	_reroll_rule.color = Color(SIGN_INK.r, SIGN_INK.g, SIGN_INK.b, 0.28)
	_reroll_rule.position = Vector2(REROLL_X - 10.0, 10.0)
	_reroll_rule.size = Vector2(2.0, VITALS.size.y - 20.0)
	_reroll_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vitals.add_child(_reroll_rule)
	_reroll = _plate(_tex("token_reroll"), Rect2(REROLL_X, 6, 48, 48))
	_reroll.pivot_offset = Vector2(24, 24)
	_vitals.add_child(_reroll)
	_reroll_count = _label("", 28, SIGN_INK)
	_reroll_count.add_theme_constant_override("outline_size", 0)
	_reroll_count.position = Vector2(REROLL_X - 6.0, FOOT_Y + 2.0)
	_reroll_count.size = Vector2(60, 40)
	_vitals.add_child(_reroll_count)
	set_rerolls(-1)


## Rerolls in hand. Below zero there is no such thing in this run, so nothing is shown.
func set_rerolls(n: int) -> void:
	_reroll.visible = n >= 0
	_reroll_count.visible = n >= 0
	if _reroll_rule != null:
		_reroll_rule.visible = n >= 0
	_reroll_count.text = KIT.fill_text("soup.moves.many", {"n": n})


func _slot_x(i: int) -> float:
	return SLOT_X0 + float(i) * SLOT_STEP


## The frame of the HP / Moves board on screen (the wooden sign, not just what is in it).
func vitals_frame() -> Rect2:
	return _vitals_sign.get_global_rect() if _vitals_sign != null else Rect2()


## Everything drawn on the board that is showing: hearts, boots, bowls, Reroll and counts.
func vitals_icons() -> Array:
	var out: Array = []
	if _vitals == null:
		return out
	for c in _vitals.get_children():
		if c is Control and (c as Control).visible and c.name != "VitalsRule":
			out.append(c)
	return out


func _bowl() -> TextureRect:
	## A shallow pixel-art soup bowl under the first half of the row.
	var b := TextureRect.new()
	b.texture = _tex("soup_pool")
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b.stretch_mode = TextureRect.STRETCH_SCALE
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vitals.add_child(b)
	return b


func _fit_bowl(b: TextureRect, y: float, n: int) -> void:
	b.visible = n > 0
	if n <= 0:
		return
	## Whole-number scale only: 3x for the three hearts, 2x for the two boots.
	var k := 3.0 if n >= 3 else 2.0
	var sz := POOL_NATIVE * k
	var cx := _slot_x(0) + (SLOT_STEP * float(n - 1) + 40.0) * 0.5
	b.size = sz
	b.position = Vector2(cx - sz.x * 0.5, y + 40.0 - sz.y + 10.0).round()
	b.pivot_offset = sz * 0.5


## Everything that covers the room while the pot is cooking.
func _build_stage() -> void:
	_catcher = ColorRect.new()
	_catcher.name = "SoupCatcher"
	_catcher.set_meta("key_space", true)
	_catcher.color = Color(0.03, 0.02, 0.02, 0.0)
	_catcher.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_catcher.visible = false
	_catcher.z_index = 20
	_catcher.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			hurry()
	)
	add_child(_catcher)
	_hurry_hint = KIT.raw_label(KIT.copy_text("soup.hurry"), 20, Color("fff3d6"))
	_hurry_hint.name = "SoupHurryHint"
	_hurry_hint.position = Vector2(1240, 996)
	_hurry_hint.size = Vector2(420, 32)
	_hurry_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hurry_hint.z_index = 34
	_hurry_hint.visible = false
	add_child(_hurry_hint)
	## Polish: the hurry hint sits on a parchment chip, like the caption strip.
	_hurry_chip = NinePatchRect.new()
	_hurry_chip.name = "SoupHurryChip"
	_hurry_chip.texture = KIT.load_tex("ui/tooltip_parchment_9.png")
	_hurry_chip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for m in ["patch_margin_left", "patch_margin_right"]:
		_hurry_chip.set(m, 32)
	for m in ["patch_margin_top", "patch_margin_bottom"]:
		_hurry_chip.set(m, 16)
	_hurry_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hurry_chip.z_index = 33
	_hurry_chip.visible = false
	add_child(_hurry_chip)
	move_child(_hurry_chip, _hurry_hint.get_index())
	_hurry_hint.font_color = KIT.INK
	var hl = _hurry_hint.get_node_or_null("Label")
	if hl is Label:
		(hl as Label).add_theme_color_override("font_color", KIT.INK)
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.z_index = 30
	add_child(_fx)
	_flash = ColorRect.new()
	_flash.color = Color(0.93, 1.0, 0.75, 0.0)
	_flash.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.z_index = 32
	add_child(_flash)
	_heading = _label("", 36, Color("fff3d6"))
	_heading.position = Vector2(240, 344)
	_heading.size = Vector2(1200, 48)
	_heading.z_index = 34
	_heading.visible = false
	add_child(_heading)
	_caption = KIT.fit_label(
		"", CAPTION, 26, 16, 2, KIT.INK,
		HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, 34
	)
	_caption.show_frame = true
	_caption.frame_texture = KIT.load_tex("ui/tooltip_parchment_9.png")
	_caption.patch_margin_left = 32
	_caption.patch_margin_right = 32
	_caption.patch_margin_top = 16
	_caption.patch_margin_bottom = 16
	_caption.visible = false
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)
	_trees = Control.new()
	_trees.name = "SoupTrees"
	_trees.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trees.z_index = 34
	_trees.visible = false
	add_child(_trees)
	_held = PanelContainer.new()
	## "You're holding" strip: wooden board (same 9-slice as the Boss list) instead of the flat dark box.
	## Same 14 px content margin, so the strip keeps its size.
	var held_sb := StyleBoxTexture.new()
	held_sb.texture = load("res://assets/dungeon/home/soup/boss_board_9.png")
	held_sb.texture_margin_left = 12.0
	held_sb.texture_margin_top = 12.0
	held_sb.texture_margin_right = 12.0
	held_sb.texture_margin_bottom = 12.0
	held_sb.set_content_margin_all(14.0)
	_held.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_held.add_theme_stylebox_override("panel", held_sb)
	_held.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_held.z_index = 34
	_held.visible = false
	add_child(_held)
	_draft = DELVE_DRAFT.new()
	_draft.setup()
	_draft.z_index = 34
	_draft.chosen.connect(func(uid: int) -> void: _picked = uid)
	_draft.hovered_item.connect(func(it: Dictionary, card: Control) -> void: hovered_item.emit(it, card))
	_draft.unhovered_item.connect(func() -> void: unhovered_item.emit())
	add_child(_draft)


func _board(edge: Color, width: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1f1a16")
	sb.border_color = edge
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(14)
	return sb


func _label(text: String, px: int, color: Color, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# --- What is true right now -------------------------------------------------

## open: there is a way down from this room. Without one the pot stays cold.
func sync(open: bool, done: bool, cooking: bool) -> void:
	_awake = open
	_done = done
	_cooking = cooking
	var hot: bool = open and not done
	_fire.visible = open
	_soup.visible = hot or cooking
	_spoon.visible = true
	_fire.modulate.a = 1.0 if hot or cooking else 0.45
	_pot_hit.mouse_filter = Control.MOUSE_FILTER_IGNORE if cooking else Control.MOUSE_FILTER_STOP
	if not cooking:
		_catcher.visible = false
		_count.visible = false


## moves_max: the usual Moves (4). More than that are shown as extra feet; more than
## fit on the row become one foot and a count.
func set_vitals(hp: int, hp_max: int, moves: int, moves_max: int = 4) -> void:
	_shown_hp = hp
	_shown_moves = moves
	_fit_bowl(_bowl_hp, HEART_Y, hp_max / 2)
	for i in _hearts.size():
		_hearts[i].visible = i < hp_max
		_heart(i, i < hp)
	var many: bool = moves > SLOTS
	_fit_bowl(_bowl_moves, FOOT_Y, 0 if many else moves_max / 2)
	_feet_count.visible = many
	_feet_count.text = KIT.fill_text("soup.moves.many", {"n": moves})
	for i in _feet.size():
		_feet[i].visible = i == 0 if many else i < maxi(moves_max, moves)
		_foot(i, many or i < moves)


func _heart(i: int, full: bool) -> void:
	_hearts[i].texture = preload("res://scripts/ui/hearts.gd").of(full)


func _foot(i: int, full: bool) -> void:
	## Empty slots show the outline-only boot, like the empty hearts.
	_feet[i].modulate = Color.WHITE
	var t := _tex("token_move") if full else _tex("token_move_empty")
	_feet[i].texture = t if t != null else _tex("token_move")
	if t == null and not full:
		_feet[i].modulate = Color(0.22, 0.2, 0.19, 0.8)


## Walking in tops the bowl up: a drop of soup jumps out of the pot into each empty
## spot in the bowl, which fills with a pop. The pot can't be used until it is done.
func play_topup(hp0: int, hp1: int, mv0: int, mv1: int, hp_max: int, moves_max: int) -> void:
	_topping = true
	var seq := _seq
	set_vitals(hp0, hp_max, mv0, moves_max)
	var spots: Array = []
	for i in range(hp0, hp1):
		spots.append(["hp", i])
	for i in range(clampi(mv0, 0, SLOTS), clampi(mv1, 0, SLOTS)):
		spots.append(["move", i])
	if not _still() and not spots.is_empty():
		_pop(_bowl_hp, 1.0)
		KIT.cue(_sfx(), &"item.use.healing_potion")
		_splash(4, 160.0)
		var k := 0
		for s in spots:
			_drop_into(str(s[0]), int(s[1]), k)
			k += 1
			await _wait(0.16)
			if seq != _seq:
				_topping = false
				return
		await _wait(0.5)
	if seq == _seq:
		set_vitals(hp1, hp_max, mv1, moves_max)
		if not spots.is_empty():
			_float_text_wide(KIT.copy_text("soup.topup"), _vitals.global_position + Vector2(VITALS.size.x * 0.5, VITALS.size.y + 46.0))
			await _wait(0.45)
	_topping = false


func _drop_into(kind: String, i: int, k: int) -> void:
	var to: Vector2 = _vitals.global_position + Vector2(_slot_x(i) + 20.0, (HEART_Y if kind == "hp" else FOOT_Y) + 20.0)
	var from: Vector2 = MOUTH + Vector2(randf_range(-40, 40), -10)
	var d := _plate(_tex("soup_drop"), Rect2(0, 0, 32, 32))
	d.pivot_offset = Vector2(16, 16)
	_fx.add_child(d)
	d.global_position = from - Vector2(16, 16)
	var top: Vector2 = (from + to) * 0.5 + Vector2(-60, -260)
	var did := d.get_instance_id()
	var tw := _tween()
	tw.tween_method(func(t: float) -> void:
		var n := instance_from_id(did) as Control
		if n != null:
			var u := 1.0 - t
			n.global_position = u * u * from + 2.0 * u * t * top + t * t * to - Vector2(16, 16)
			n.scale = Vector2.ONE * (1.0 + 0.4 * sin(t * PI))
	, 0.0, 1.0, 0.42)
	tw.tween_callback(func() -> void:
		d.queue_free()
		if kind == "hp":
			_heart(i, true)
			_pop(_hearts[i], 1.7)
		else:
			_foot(i, true)
			_pop(_feet[i], 1.7)
		KIT.cue(_sfx(), &"heal.gain" if kind == "hp" else &"cabin.shelf_chime")
	)


func _float_text_wide(text: String, at: Vector2) -> void:
	var l := _label(text, 28, Color("c8f08a"))
	l.size = Vector2(360, 40)
	_fx.add_child(l)
	l.global_position = at - Vector2(180, 20)
	l.pivot_offset = Vector2(180, 20)
	_pop(l, 1.3)
	var tw := _tween()
	tw.tween_interval(0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)


func show_bosses(area: String, rows: Array, more: int) -> void:
	_bosses.show_bosses(area, rows, more)


func is_cooking() -> bool:
	return _cooking


## Run the rest of the show faster.
func hurry() -> void:
	if not _cooking or speed >= FAST:
		return
	_set_speed(FAST)


func _set_speed(v: float) -> void:
	speed = v
	for tw in _live:
		if tw != null and tw.is_valid():
			tw.set_speed_scale(speed)


## Space or Shift held while the soup cooks: faster while held. Letting go keeps the
## click's pace, so it never slows back down. Tests that set a higher speed keep it.
func _check_hold() -> void:
	if not _cooking:
		_holding = false
	else:
		var down: bool = Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_SHIFT)
		if down != _holding:
			_holding = down
			if down:
				_set_speed(maxf(speed, HOLD))
			elif speed <= HOLD:
				_set_speed(FAST)
	if _hurry_hint != null:
		## Not while a pick is up: that waits for the player anyway.
		_hurry_hint.visible = _cooking and speed < FAST and not _trees.visible and not _draft.visible
		if _hurry_chip != null:
			_hurry_chip.visible = _hurry_hint.visible
			if _hurry_chip.visible:
				var inner = _hurry_hint.get_node_or_null("Label")
				var src: Control = inner if inner is Label else _hurry_hint
				var f2: Font = src.get_theme_font("font")
				var px2: int = src.get_theme_font_size("font_size")
				var tw: float = 300.0
				if f2 != null and px2 > 0:
					tw = f2.get_string_size(_hurry_hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px2).x
				var right: float = get_viewport_rect().size.x - 12.0
				_hurry_chip.size = Vector2(tw + 80.0, _hurry_hint.size.y + 20.0)
				_hurry_chip.position = Vector2(right + 20.0 - _hurry_chip.size.x, _hurry_hint.position.y - 10.0)


## Leaving the room: stop at the next step and clear the stage.
func cancel() -> void:
	_seq += 1
	_cooking = false
	speed = 1.0
	_holding = false
	if _hurry_hint != null:
		_hurry_hint.visible = false
	_heat = 0.0
	for tw in _live:
		if tw != null and tw.is_valid():
			tw.kill()
	_live.clear()
	_picked = null
	_shown_moves = -1
	_topping = false
	_tokens.clear()
	_tree_picked = {}
	for host in [_fx, _in_pot, _trees, _held]:
		for c in host.get_children():
			c.queue_free()
	_draft.hide_draft()
	_trees.visible = false
	_held.visible = false
	_hide_haul(false)
	_heading.visible = false
	_caption.visible = false
	_catcher.visible = false
	_count.visible = false
	_flash.color.a = 0.0
	_pot.position = POT.position
	_pot.scale = Vector2.ONE
	_pot.modulate = Color.WHITE
	_front.modulate = Color.WHITE
	_set_prop_info_visible(false)
	## The show is over: the score on the wall stops waiting and shows what is true.
	if room != null and room.has_method("settle_delve_score"):
		room.settle_delve_score(true)


func _on_pot_hover(on: bool) -> void:
	_front.modulate = Color(1.2, 1.15, 1.05) if on and _awake and not _done else Color.WHITE
	_set_prop_info_visible(on)
	if on:
		KIT.cue(_sfx(), &"cabin.hover")


## One board over the pot: Grandpa's note, and how the pot stands right now.
func _set_prop_info_visible(hover: bool) -> void:
	if room != null and room.has_method("_reveal_soup_sign"):
		room._reveal_soup_sign(hover, "soup.pot.empty" if _done else ("soup.pot.sub" if _awake else "soup.pot.cold"))


func _on_pot_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	if _cooking or _done or not _awake or _topping or room.is_busy():
		return
	room._hide_exit_tip()
	_set_prop_info_visible(false)
	pot_pressed.emit()


func _sfx():
	return cabin.sfx if cabin else null


func _sync_count_plate() -> void:
	if _count_plate == null or _count == null:
		return
	_count_plate.visible = _count.visible and _count.modulate.a > 0.01 and _count.text.strip_edges() != ""
	_count_plate.modulate.a = _count.modulate.a
	var f: Font = _count.get_theme_font("font")
	var px: int = _count.get_theme_font_size("font_size")
	var w: float = 160.0
	if f != null and px > 0:
		w = maxf(160.0, f.get_string_size(_count.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 72.0)
	var c: Vector2 = COUNT_RECT.position + COUNT_RECT.size * 0.5
	_count_plate.size = Vector2(w, COUNT_PLATE.size.y)
	_count_plate.pivot_offset = _count_plate.size * 0.5
	_count_plate.scale = _count.scale
	_count_plate.position = c - _count_plate.size * 0.5


func _process(delta: float) -> void:
	_sync_count_plate()
	if not is_visible_in_tree():
		return
	_check_hold()
	## The spoon stirs by itself, faster as it heats up.
	_t += delta * (0.9 + _heat * 9.0) * (speed if _cooking else 1.0)
	var a := _t * 1.6
	var reach: float = 26.0 + 30.0 * _heat
	if _awake and not _done and not _still():
		## The ladle is drawn on the full pot canvas, so it stirs around (0, 0) instead of SPOON_REST.
		_spoon.position = Vector2(cos(a) * 3.0, sin(a) * 2.0)
		_spoon.rotation = cos(a) * 0.10
	_soup.speed_scale = 1.0 + _heat * 3.0
	_fire.speed_scale = 1.0 + _heat * 1.5
	## Three looks on one pot: rest (no steam), bubble (steam), boil (more steam + drips).
	var st := ""
	if _soup.visible and _heat >= 0.66:
		st = "boil"
	elif _soup.visible and _heat >= 0.3:
		st = "bubble"
	if st != _steam_state:
		_steam_state = st
		if st != "":
			_steam.sprite_frames = _strip_frames("pot_steam_" + st, 5.0)
			_steam.play("default")
	_steam.visible = st != ""
	_drips.visible = st == "boil"

	if _heat > 0.0 and not _still():
		var amp: float = _heat * _heat * 9.0
		_pot.position = POT.position + Vector2(randf_range(-amp, amp), randf_range(-amp, amp) * 0.5)
	if _count.visible and _heat > 0.0 and not _still():
		_count.rotation = randf_range(-0.04, 0.04) * _heat


func _still() -> bool:
	return JuiceUi.reduce_motion_enabled(self) or (cabin != null and "reduce_motion" in cabin and bool(cabin.get("reduce_motion")))


func _wait(seconds: float) -> void:
	var seq := _seq
	var left := seconds
	while left > 0.0 and seq == _seq:
		await get_tree().process_frame
		left -= get_process_delta_time() * speed


func _tween() -> Tween:
	var tw := JuiceUi.process_tween(self)
	tw.set_speed_scale(speed)
	_live = _live.filter(func(t: Tween) -> bool: return t != null and t.is_valid())
	_live.append(tw)
	return tw


## Polish: with the sums line the caption strip widens (and grows taller) so the line is not cut off.
func _fit_sums_caption(sums: String) -> void:
	if _caption == null:
		return
	var f: Font = _caption.get_theme_font("font") if _caption.has_theme_font_override("font") else ThemeDB.fallback_font
	var lab = _caption.get_node_or_null("Label")
	if lab != null and lab is Label:
		f = (lab as Label).get_theme_font("font")
	var px: int = int(_caption.max_font_size)
	var wide: float = 0.0
	for line in sums.split("
"):
		wide = maxf(wide, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var pad: float = float(_caption.patch_margin_left + _caption.patch_margin_right) + 24.0
	var w: float = clampf(wide + pad, CAPTION.size.x, 1180.0)
	_caption.position = CAPTION.position
	_caption.size = Vector2(w, CAPTION.size.y + 16.0)
	_caption.fit()


func _reset_caption_rect() -> void:
	if _caption == null:
		return
	_caption.position = CAPTION.position
	_caption.size = CAPTION.size


func _say(key: String, vars: Dictionary = {}) -> void:
	_reset_caption_rect()
	_caption.set_plain(KIT.fill_text(key, vars))
	_caption.visible = true


# --- The show ---------------------------------------------------------------

## toss: [{uid, tex, pips, tier}] in hand order. Each one arcs into the pot and pays.
## vortex=true: blocked-portal auto-soup — a magical swirl pulls items in (not the manual toss).
func play_toss(toss: Array, vortex: bool = false) -> void:
	var seq := _seq
	_score_sent = 0
	await _play_toss_items(toss, vortex)
	if seq != _seq:
		return
	## A blocked portal's pour has no boil and no bang after it: the score is paid now.
	if vortex:
		_pour_score()
		if _score_sent > 0 and not _still():
			await _wait(0.75)


func _play_toss_items(toss: Array, vortex: bool = false) -> void:
	_cooking = true
	_done = false
	_set_prop_info_visible(false)
	speed = maxf(1.0, speed) if speed > FAST else 1.0
	_holding = false ## a key still held picks the pace up again next frame
	_pot_hit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.modulate = Color.WHITE
	_catcher.color.a = 0.0
	_catcher.visible = true
	_fire.modulate.a = 1.0
	_soup.visible = true
	_count_n = 0
	_count.text = "0"
	_count.rotation = 0.0
	_count.visible = true
	_heat = 0.05
	if vortex:
		_heat = 0.22
		_spawn_vortex_ring()
	else:
		## The click itself: the pot bursts before anything is counted.
		_soup_explosion()
	if toss.is_empty():
		await _wait(0.3)
		return
	_say("soup.toss")
	var seq := _seq
	## The room redraws its haul now and then, so note where everything lies first.
	var from: Array = []
	for row in toss:
		var cells: Array = room._haul_cells_for([int(row.get("uid", -1))])
		from.append((cells[0] as Control).global_position if not cells.is_empty() else Vector2(1136, 868))
	for i in toss.size():
		if seq != _seq:
			return
		var row: Dictionary = toss[i]
		for c in room._haul_cells_for([int(row.get("uid", -1))]):
			(c as Control).visible = false
		_throw(row, from[i], i, toss.size(), vortex)
		await _wait(0.14 if vortex else 0.2)
	await _wait(0.55 if vortex else 0.55)


## Magical swirl over the pot mouth for blocked-portal auto-soup.
func _spawn_vortex_ring() -> void:
	if _still():
		return
	var ring := ColorRect.new()
	ring.name = "SoupVortexRing"
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.color = Color("ffd84a", 0.0)
	ring.size = Vector2(120, 120)
	ring.pivot_offset = ring.size * 0.5
	_fx.add_child(ring)
	ring.global_position = MOUTH - ring.size * 0.5
	var rid := ring.get_instance_id()
	var tw := _tween()
	tw.tween_method(func(t: float) -> void:
		var n := instance_from_id(rid) as Control
		if n == null:
			return
		var pulse: float = 0.55 + 0.45 * sin(t * TAU * 2.0)
		n.scale = Vector2.ONE * (0.55 + 1.15 * t)
		n.rotation = t * TAU * 2.4
		n.modulate = Color(1.0, 0.9, 0.45, (1.0 - t) * pulse * 0.85)
	, 0.0, 1.0, 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(ring.queue_free)
	KIT.cue(_sfx(), &"cabin.hole_rumble")


func _throw(row: Dictionary, from: Vector2, i: int, total: int, vortex: bool = false) -> void:
	var g := _plate(row.get("tex", null), Rect2(0, 0, 72, 72))
	g.pivot_offset = Vector2(36, 36)
	_in_pot.add_child(g)
	g.global_position = from
	KIT.cue(_sfx(), &"cabin.item_whoosh")
	var end := MOUTH + Vector2(randf_range(-50, 50), 0) - Vector2(36, 36)
	var top := (from + end) * 0.5 + Vector2(0, -460)
	var gid := g.get_instance_id()
	var tw := _tween()
	if vortex:
		## Spiral inward: orbit shrinks into the mouth instead of a simple toss arc.
		var start_ang: float = atan2(from.y - MOUTH.y, from.x - MOUTH.x)
		var start_r: float = from.distance_to(MOUTH)
		tw.tween_method(func(t: float) -> void:
			var n := instance_from_id(gid) as Control
			if n == null:
				return
			var ang: float = start_ang + t * TAU * 2.1
			var rad: float = lerpf(start_r, 18.0, t * t)
			n.global_position = MOUTH + Vector2(cos(ang), sin(ang)) * rad - Vector2(36, 36)
			n.rotation = t * TAU * 3.2
			n.scale = Vector2.ONE * lerpf(1.0, 0.55, t)
			n.modulate = Color(1.0, lerpf(1.0, 0.85, t), lerpf(1.0, 0.45, t), 1.0)
		, 0.0, 1.0, 0.62).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	else:
		tw.tween_method(func(t: float) -> void:
			var n := instance_from_id(gid) as Control
			if n == null:
				return
			var u := 1.0 - t
			n.global_position = u * u * from + 2.0 * u * t * top + t * t * end
			n.rotation = t * TAU * 1.25
		, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	var dud: bool = bool(row.get("is_dud", false)) or bool(row.get("junk", false))
	var card_id: String = str(row.get("card_id", ""))
	var is_curse: bool = bool(row.get("is_curse", false))
	tw.tween_callback(_land.bind(
		int(row.get("pips", 0)),
		float(i + 1) / float(maxi(1, total)),
		dud,
		card_id,
		is_curse
	))
	tw.tween_property(g, "position:y", end.y - POT.position.y + 76.0, 0.12)
	tw.tween_callback(g.queue_free)


## Landing cue for one tossed item. Duds: per-curse wav when known, else cabin.soup_dud.
## Cursed Bag of Holding keeps paying pips but swaps the normal pop for its own cue.
func _soup_land_cue(card_id: String, is_dud: bool, is_curse: bool) -> StringName:
	if is_dud:
		if SOUP_CURSE_CUES.has(card_id):
			return SOUP_CURSE_CUES[card_id]
		return &"cabin.soup_dud"
	if card_id == "bag_of_holding" and is_curse:
		return &"cabin.soup_bag_of_holding"
	return &"cabin.item_pop"


func _land(pips: int, share: float, is_dud: bool = false, card_id: String = "", is_curse: bool = false) -> void:
	_heat = maxf(_heat, 0.12 + 0.2 * share)
	_count_n += pips
	_count.text = str(_count_n)
	KIT.cue(_sfx(), _soup_land_cue(card_id, is_dud, is_curse))
	if is_dud:
		## Token/curse dud: sad cue + literal muted +0 (adds nothing).
		_splash(3, 120.0)
		_float_text("+0", MOUTH + Vector2(randf_range(-70, 70), -70), Color("9aa0a8"))
	else:
		_splash(5, 200.0)
		if pips > 0:
			KIT.cue(_sfx(), &"ui.slider_tick")
			_float_text("+%d" % pips, MOUTH + Vector2(randf_range(-70, 70), -70))
	_pop(_count, 1.35)
	if _still():
		return
	var tw := _tween()
	tw.tween_property(_pot, "scale", Vector2(1.06, 0.93), 0.05)
	tw.tween_property(_pot, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pop(node: Control, peak: float) -> void:
	if _still():
		return
	node.scale = Vector2.ONE * peak
	_tween().tween_property(node, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _float_text(text: String, at: Vector2, color: Color = GOLD) -> void:
	var l := _label(text, 30, color)
	l.size = Vector2(100, 40)
	## Dud +0: slightly saggy start so it reads sad next to gold +N pops.
	if color != GOLD:
		l.rotation_degrees = -8.0
		l.modulate = Color(color.r, color.g, color.b, 0.92)
	_fx.add_child(l)
	l.global_position = at - Vector2(50, 20)
	var tw := _tween()
	var rise: float = 48.0 if color != GOLD else 60.0
	tw.tween_property(l, "position:y", l.position.y - rise, 0.6)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)


## The pot was clicked: a celebratory burst of soup and gold sparks out of the mouth.
func _soup_explosion() -> void:
	explosions += 1
	KIT.cue(_sfx(), &"board.poof")
	KIT.cue(_sfx(), &"cabin.item_pop")
	if _still():
		return
	_splash(18, 340.0)
	_ring(MOUTH, GOLD, 360.0)
	_ring(MOUTH, Color("c8f08a"), 220.0)
	var spark: Texture2D = load(SPARK_TEX)
	for i in 14:
		var s: float = randf_range(28.0, 48.0)
		var d := _plate(spark, Rect2(0, 0, s, s))
		d.name = "SoupSpark"
		d.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		d.modulate = GOLD if i % 3 != 0 else Color("fff3d6")
		d.material = _glow()
		d.pivot_offset = Vector2(s, s) * 0.5
		_fx.add_child(d)
		var ang: float = -PI * (0.12 + 0.76 * float(i) / 13.0) + randf_range(-0.08, 0.08)
		var reach: float = randf_range(150.0, 280.0)
		var start := MOUTH - Vector2(s, s) * 0.5
		d.position = start
		var tw := _tween()
		tw.tween_property(d, "position", start + Vector2(cos(ang), sin(ang)) * reach, 0.5).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(d, "rotation", randf_range(-3.0, 3.0), 0.5)
		tw.parallel().tween_property(d, "modulate:a", 0.0, 0.5).set_ease(Tween.EASE_IN)
		tw.tween_callback(d.queue_free)
	var pop := _tween()
	pop.tween_property(_pot, "scale", Vector2(1.12, 0.86), 0.06)
	pop.tween_property(_pot, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Points on their way to the Dungeon Delve Score: gold sparks fly from `from` to the
## score and each one adds its share as it lands. With Reduce motion they just count.
func _send_score(pips: int, from: Vector2) -> void:
	if pips <= 0 or room == null or not room.has_method("feed_delve_score"):
		return
	_score_sent += pips
	if _still():
		room.feed_delve_score(pips)
		return
	var to: Vector2 = room.delve_score_point()
	var n: int = clampi(pips, 1, SCORE_MOTES_MAX)
	var spark: Texture2D = load(SPARK_TEX)
	for k in n:
		## Shares add up to exactly `pips`.
		var share: int = int(pips / n) + (1 if k < pips % n else 0)
		var d := _plate(spark, Rect2(0, 0, MOTE, MOTE))
		d.name = "ScoreMote"
		d.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		d.modulate = Color(1.0, 0.9, 0.45)
		d.material = _glow()
		d.pivot_offset = Vector2(MOTE, MOTE) * 0.5
		_fx.add_child(d)
		## A soft halo round each spark so it reads against the dimmed room.
		var halo := _plate(load("res://assets/dungeon/vfx/circle_05.png"), Rect2(-MOTE * 0.25, -MOTE * 0.25, MOTE * 1.5, MOTE * 1.5))
		halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		halo.modulate = Color(1.0, 0.8, 0.3, 0.55)
		halo.material = _glow()
		d.add_child(halo)
		score_motes += 1
		var a: Vector2 = from + Vector2(randf_range(-60, 60), randf_range(-12, 12))
		d.global_position = a - Vector2(MOTE, MOTE) * 0.5
		var bend: Vector2 = (from + to) * 0.5 + Vector2(randf_range(-60, 40), -randf_range(150, 260))
		var did := d.get_instance_id()
		var tw := _tween()
		tw.tween_interval(MOTE_GAP * k)
		tw.tween_method(func(t: float) -> void:
			var m := instance_from_id(did) as Control
			if m != null:
				var u := 1.0 - t
				m.global_position = u * u * a + 2.0 * u * t * bend + t * t * to - Vector2(MOTE, MOTE) * 0.5
				m.rotation = t * TAU
				m.scale = Vector2.ONE * (0.75 + 0.55 * sin(t * PI))
		, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func() -> void:
			var m := instance_from_id(did) as Control
			if m != null:
				m.queue_free()
			if room != null and is_instance_valid(room):
				room.feed_delve_score(share)
		)


## The soup has burst: everything this cook adds to the score flies over from the pot,
## and once the last spark has landed the score is let go to finish its roll.
func _pour_score() -> void:
	if room == null or not room.has_method("delve_score_owed"):
		return
	var owed: int = int(room.delve_score_owed()) - _score_sent
	if owed > 0:
		_send_score(owed, MOUTH + Vector2(0, -16))
	if owed <= 0 or _still():
		room.settle_delve_score()
		return
	var tw := _tween()
	tw.tween_interval(0.55 + MOTE_GAP * float(mini(owed, SCORE_MOTES_MAX)) + 0.1)
	tw.tween_callback(func() -> void:
		if room != null and is_instance_valid(room):
			room.settle_delve_score()
	)


## Blobs of soup thrown out of the mouth.
func _splash(n: int, power: float) -> void:
	if _still():
		return
	var tex := _tex("soup_drop")
	for i in n:
		var s: float = [16.0, 24.0, 32.0][randi() % 3]
		var d := _plate(tex, Rect2(0, 0, s, s))
		_fx.add_child(d)
		var start := MOUTH + Vector2(randf_range(-80, 80), 0)
		var v := Vector2(randf_range(-1.0, 1.0) * power, -randf_range(0.6, 1.3) * power * 1.6)
		var did := d.get_instance_id()
		var tw := _tween()
		tw.tween_method(func(t: float) -> void:
			var b := instance_from_id(did) as Control
			if b != null:
				b.global_position = start + v * t + Vector2(0, 900.0 * t * t)
		, 0.0, 0.9, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(d.queue_free)


## Nothing in the hand was worth a pip.
func play_nothing() -> void:
	_pour_score()
	_say("soup.nothing")
	await _wait(1.6)


## It boils, shakes and swells.
func play_brew(_pips: int) -> void:
	_say("soup.brew.%d" % (randi() % 3 + 1))
	KIT.cue(_sfx(), &"cabin.hole_rumble")
	var tw := _tween()
	tw.tween_property(self, "_heat", 1.0, 1.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(_catcher, "color:a", 0.62, 1.5)
	var seq := _seq
	for i in 6:
		await _wait(0.25)
		if seq != _seq:
			return
		_splash(2 + i, 160.0 + 45.0 * i)
		if i == 3:
			KIT.cue(_sfx(), &"board.rumble")
	if _still():
		return
	var swell := _tween()
	swell.tween_property(_pot, "scale", Vector2(0.9, 1.12), 0.12)
	swell.tween_property(_pot, "scale", Vector2(1.16, 0.84), 0.08)
	await _wait(0.2)


## Bang. One token per reward flies out and lines up over the room.
func play_burst(orders: Array) -> void:
	_heat = 0.0
	_pot.position = POT.position
	_count.visible = false
	_caption.visible = false
	_soup.visible = false
	KIT.cue(_sfx(), &"board.poof")
	KIT.cue(_sfx(), &"endless.plus_stamp")
	if not _still():
		_flash.color.a = 0.8
		_tween().tween_property(_flash, "color:a", 0.0, 0.35)
		_tween().tween_property(_pot, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_splash(34, 620.0)
		_shake_room()
	## The bang is what pays the Dungeon Delve Score: gold sparks out of the burst.
	_pour_score()
	## Lined up in the order they are handed over.
	var line: Array = SOUP_RULES.serving_order(orders)
	var gap: float = minf(TOKEN + 16.0, 1320.0 / float(maxi(1, line.size())))
	for n in line.size():
		var t := _plate(_token_tex(orders[line[n]]), Rect2(0, 0, TOKEN, TOKEN))
		t.pivot_offset = Vector2(TOKEN, TOKEN) * 0.5
		_fx.add_child(t)
		_tokens[line[n]] = t
		var to := Vector2(TOKEN_MID_X + (float(n) - float(line.size() - 1) * 0.5) * gap - TOKEN * 0.5, TOKEN_Y)
		if _still():
			t.position = to
			continue
		t.position = MOUTH - Vector2(TOKEN, TOKEN) * 0.5
		t.scale = Vector2.ONE * 0.3
		var tw := _tween()
		tw.tween_interval(0.03 * n)
		tw.tween_property(t, "position", to, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(t, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _wait(0.75 + 0.03 * line.size())


func _token_tex(order: Dictionary) -> Texture2D:
	var r: int = clampi(int(order.get("rank", 1)), 1, 3)
	match str(order.get("kind", "")):
		"hp":
			return _tex("token_hp")
		"move":
			return _tex("token_move")
		"reroll":
			## Stand-in until a token_reroll picture exists (art brief in the G06 PR).
			var own := _tex("token_reroll")
			if own != null:
				return own
			return load(REROLL_ICON) as Texture2D if ResourceLoader.exists(REROLL_ICON) else null
		"utility":
			return _tex("token_item_utility")
		"downgrade":
			return _tex("token_weaken_" + str(RANK_KEYS[r]))
	return _tex("token_item_" + str(ITEM_KEYS[r]))


func _nudge_pick() -> void:
	if _still() or room == null:
		return
	var home: Vector2 = room.position
	var tw := _tween()
	tw.tween_property(room, "position", home + Vector2(0, 7), 0.035)
	tw.tween_property(room, "position", home, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _shake_room() -> void:
	if not COMFORT.screen_shake_on(self):
		return
	var home: Vector2 = room.position
	var tw := _tween()
	for k in 7:
		var amp: float = 16.0 * (1.0 - float(k) / 7.0)
		tw.tween_property(room, "position", home + Vector2(randf_range(-amp, amp), randf_range(-amp, amp)), 0.04)
	tw.tween_property(room, "position", home, 0.04)


## +1 HP or +1 Move: the token flies to the board it belongs on.
func play_gain(i: int, kind: String, hp: int, hp_max: int, moves: int, moves_max: int = 4) -> void:
	var t := _tokens.get(i, null) as TextureRect
	_tokens.erase(i)
	var seq := _seq
	var to := VITALS.position + (Vector2(_slot_x(hp - 1) + 20, HEART_Y + 20) if kind == "hp" else Vector2(_slot_x(0 if moves > SLOTS else moves - 1) + 20, FOOT_Y + 20))
	if t != null and not _still():
		var tw := _tween()
		tw.tween_property(t, "position", to - Vector2(TOKEN, TOKEN) * 0.5, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(t, "scale", Vector2.ONE * 0.42, 0.28)
		await _wait(0.28)
		if seq != _seq:
			return
	if t != null and is_instance_valid(t):
		t.queue_free()
	set_vitals(hp, hp_max, moves, moves_max)
	KIT.cue(_sfx(), &"heal.gain" if kind == "hp" else &"cabin.shelf_chime")
	if kind == "hp":
		_pop(_hearts[clampi(hp - 1, 0, 5)], 1.7)
	else:
		_pop(_feet[0 if moves > SLOTS else clampi(moves - 1, 0, SLOTS - 1)], 1.7)
	_float_text(KIT.copy_text("soup.gain.hp" if kind == "hp" else "soup.gain.move"), to + Vector2(0, -30))
	await _wait(0.2)


## +1 Reroll: the token flies to its own place on the board.
func play_reroll_gain(i: int, have: int = -1) -> void:
	var t := _tokens.get(i, null) as TextureRect
	_tokens.erase(i)
	var at: Vector2 = VITALS.position + Vector2(REROLL_X + 24.0, 24.0)
	var seq := _seq
	if t != null and is_instance_valid(t) and not _still():
		var tw := _tween()
		tw.tween_property(t, "position", at - Vector2(TOKEN, TOKEN) * 0.5, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(t, "scale", Vector2.ONE * 0.42, 0.28)
		await _wait(0.28)
		if seq != _seq:
			return
	if have >= 0:
		set_rerolls(have)
		_pop(_reroll, 1.7)
	KIT.cue(_sfx(), &"item.use.mute_stone")
	_float_text_wide(KIT.copy_text("soup.gain.reroll"), at + Vector2(-40, 120))
	if t != null and is_instance_valid(t):
		if _still():
			t.queue_free()
		else:
			var tw := _tween()
			tw.tween_property(t, "scale", Vector2.ONE * 1.3, 0.12)
			tw.tween_property(t, "scale", Vector2.ZERO, 0.18)
			tw.tween_callback(t.queue_free)
	await _wait(0.4)


## Lift this reward's token over the choice it opens.
func _present_token(i: int) -> void:
	var t := _tokens.get(i, null) as TextureRect
	if t == null or _still():
		return
	var tw := _tween()
	tw.tween_property(t, "scale", Vector2.ONE * 1.3, 0.12)
	tw.tween_property(t, "scale", Vector2.ONE * 1.15, 0.08)


func _drop_token(i: int) -> void:
	var t := _tokens.get(i, null) as TextureRect
	_tokens.erase(i)
	if t == null:
		return
	var tw := _tween()
	tw.tween_property(t, "scale", Vector2.ZERO, 0.15)
	tw.tween_callback(t.queue_free)


func _await_pick() -> Variant:
	var seq := _seq
	while _picked == null and seq == _seq:
		await get_tree().process_frame
	return _picked if seq == _seq else null


func _head(key: String, vars: Dictionary = {}) -> void:
	_heading.text = KIT.fill_text(key, vars)
	_heading.visible = true


## Downgrade directive: above the heart board and above every monster tile.
func _place_downgrade_head() -> void:
	_heading.position = Vector2(240, HEAD_Y)
	_heading.size = Vector2(1200, 48)
	_heading.z_index = 40
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _downgrade_head_bottom() -> float:
	return _heading.position.y + maxf(_heading.size.y, _heading.get_combined_minimum_size().y)


## Chrome / props the downgrade cards must not cover (soup_pot local = full 1680×1040).
## Pot uses the clickable mouth (POT_HIT), not the full art — cards may sit over steam/rim
## while leaving the ladle area free, matching how Nathan's rest-room picker already reads.
func _downgrade_blocked_rects(held_top: float) -> Array:
	var out: Array = [
		BIOME_CLEAR,
		WILL_CLEAR,
		WAITING_CLEAR,
		DELVE_CLEAR,
		POT_HIT,
		SPROUT_CLEAR,
		FEEDBACK_CLEAR,
		HEAD_CLEAR,
	]
	## Holding tray band across the bottom once we know its height.
	if held_top < 1034.0:
		out.append(Rect2(0.0, held_top - 8.0, 1680.0, 1040.0 - held_top + 8.0))
	return out


func _rect_hits_any(r: Rect2, blocked: Array) -> bool:
	for b in blocked:
		if r.intersects(b as Rect2):
			return true
	return false


## Whole-number RestMount scale that fits the open area (2× preferred, else 1×).
func _downgrade_slot_for_scale(sc: int) -> Vector2:
	## Native RestMount is ~348 wide; leave pad for the rank frame.
	var w: float = 348.0 * float(sc) + CARD_PAD * 2.0 + 8.0
	var h: float = 220.0 * float(sc) + CARD_PAD * 2.0 + OPT_GAP
	return Vector2(w, h)


## One or two monsters from the next dungeon, each over the 1–3 forms it could take. One click
## on an option tile chooses both: which monster, and what it becomes.
## trees: [{from: brief, to: [brief, ...]}]. held: the items in hand. Returns {from, to}.
func pick_downgrade(i: int, trees: Array, held: Array) -> Dictionary:
	_picked = null
	_tree_picked = {}
	_present_token(i)
	var rank: int = int(trees[0]["from"].get("rank", 2)) if not trees.is_empty() else 2
	rank = clampi(rank, 1, 3)
	_place_downgrade_head()
	_head("soup.downgrade.title", {"rank": KIT.copy_text("soup.rank.%s" % RANK_KEYS[rank])})
	for c in _trees.get_children():
		_trees.remove_child(c)
		c.queue_free()
	_trees.position = Vector2.ZERO
	_trees.modulate.a = 0.0
	_trees.visible = true
	## Initial guess; `_layout_downgrade_trees` re-centres after RestMount plates measure.
	var wide: float = SMALL.x * 2.0 + SMALL_GAP
	var left: float = PICK_MID.x - wide - TREE_GAP * 0.5
	var smalls: Array = []
	var bigs: Array = []
	var arrows: Array = []
	var groups: Array = []
	var mines: Array = []
	for n in trees.size():
		var tree: Dictionary = trees[n]
		var opts: Array = tree.get("to", [])
		var group := Control.new()
		group.name = "Tree%d" % n
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		group.position = Vector2(left + (wide + TREE_GAP) * float(n), TREE_Y)
		_trees.add_child(group)
		groups.append(group)
		## Options first, so the current card lies on top of them.
		var mine: Array = []
		for k in opts.size():
			var row: Dictionary = opts[k]
			var small := _tile(row, false)
			small.position.x = (SMALL.x + SMALL_GAP) * float(k)
			group.add_child(small)
			mine.append(small)
			smalls.append(small)
		mines.append(mine)
		var big := _tile(tree["from"], true)
		big.position = Vector2((wide - BIG.x) * 0.5, 0)
		group.add_child(big)
		bigs.append(big)
		for k in opts.size():
			var opt_rank: int = clampi(int(opts[k].get("rank", 1)), 1, 3)
			var arrow := _arrow(
				Vector2(wide * 0.5 + (SMALL.x + SMALL_GAP) * (float(k) - 0.5), 0),
				RANK_EDGE[opt_rank]
			)
			group.add_child(arrow)
			arrows.append(arrow)
			_wire_small(mine[k], tree, k, groups, group, big)
	_show_held(held)
	_hide_haul(true)
	## RestMount plates finish measuring once they are in the tree (fonts / RTL wrap).
	var was := _seq
	await get_tree().process_frame
	await get_tree().process_frame
	if was != _seq:
		return {}
	_held.reset_size()
	var gap := 12.0
	var floor_y := 1034.0
	var tree_y := TREE_Y
	## Options always sit beside each other under their source (never tucked/stacked over).
	## ≤2 options: one row. 3 options: one row if the band fits, else a 2+1 grid.
	var max_opts: int = 1
	for mine in mines:
		max_opts = maxi(max_opts, (mine as Array).size())
	var n_trees: int = maxi(1, groups.size())
	## Keep the directive readable above the trees. Sit under Waiting so full width is free.
	tree_y = maxf(TREE_Y, _downgrade_head_bottom() + HEAD_TREE_GAP)
	tree_y = maxf(tree_y, maxf(WAITING_CLEAR.end.y + 8.0, WILL_CLEAR.end.y + 8.0))
	var left_limit: float = DELVE_CLEAR_X
	var right_limit: float = 1680.0 - 24.0
	var band_w: float = maxf(400.0, right_limit - left_limit)
	var per_tree_w: float = (band_w - TREE_GAP * float(n_trees - 1)) / float(n_trees)
	## Prefer a single option row when every option card stays ≥ ~280px wide.
	var row_card_w: float = (per_tree_w - SMALL_GAP * float(maxi(0, max_opts - 1))) / float(maxi(1, max_opts))
	var use_option_row: bool = max_opts <= 2 or row_card_w >= 280.0
	var use_option_grid: bool = max_opts >= 3 and not use_option_row
	downgrade_option_row = use_option_row or use_option_grid
	downgrade_option_grid = use_option_grid
	var opts_across: int = max_opts
	if use_option_grid:
		opts_across = mini(2, max_opts)
	var per_card_w: float = (per_tree_w - SMALL_GAP * float(maxi(0, opts_across - 1))) / float(maxi(1, opts_across))
	## Source is centred over its option row — same slot width as one option card when rowed.
	## Allow under-stock width so 2 sources × 2 options can span the full mid-band.
	var want_w: float = clampf(per_card_w - CARD_PAD * 2.0, 220.0, 348.0 * float(PLATE_SCALE_MAX))
	## Source + option row(s). End above the pot mouth / Sprout / tray.
	var rows: float = 2.0
	if use_option_grid:
		rows = 3.0 ## source + 2 option rows
	## Stay clear of the clickable pot mouth; steam/rim may sit under the lower row.
	var height_cap: float = minf(SPROUT_CLEAR.position.y - 12.0, POT_HIT.position.y - 4.0)
	var height_budget: float = maxf(220.0, height_cap - tree_y)
	var row_budget: float = (height_budget - OPT_GAP * (rows - 1.0)) / rows
	row_budget = maxf(row_budget, 150.0)
	## Fonts / portraits must fit the shorter of width-room and height-room.
	## Do not force ≥1.0 when the pot mouth caps the band — long Ability needs smaller type.
	var width_factor: float = clampf(want_w / 348.0, 0.7, float(PLATE_SCALE_MAX))
	var height_factor: float = clampf(row_budget / 190.0, 0.7, float(PLATE_SCALE_MAX))
	var want_factor: float = minf(width_factor, height_factor)
	## Single tree with open height: grow toward 2× so Elite 1-source still fills the band.
	if n_trees == 1 and max_opts <= 2 and height_budget >= 380.0:
		want_factor = maxf(want_factor, minf(height_factor, float(PLATE_SCALE_MAX)))
	## Slot width fills the mid-band and must not shrink during settle (Nathan: use the width).
	## No extra fudge — 2 sources × N options must stay inside Delve→right (no off-screen clip).
	var slot_w: float = want_w + CARD_PAD * 2.0
	var trees_w: float = (
		(slot_w * float(opts_across) + SMALL_GAP * float(maxi(0, opts_across - 1))) * float(n_trees)
		+ TREE_GAP * float(maxi(0, n_trees - 1))
	)
	if trees_w > band_w and opts_across > 0:
		var fit_w: float = (
			(band_w - TREE_GAP * float(maxi(0, n_trees - 1))) / float(n_trees)
			- SMALL_GAP * float(maxi(0, opts_across - 1))
		) / float(opts_across)
		slot_w = maxf(200.0, floorf(fit_w))
		want_w = maxf(180.0, slot_w - CARD_PAD * 2.0)
		width_factor = clampf(want_w / 348.0, 0.65, float(PLATE_SCALE_MAX))
		want_factor = minf(width_factor, height_factor)
		if n_trees == 1 and max_opts <= 2 and height_budget >= 380.0:
			want_factor = maxf(want_factor, minf(height_factor, float(PLATE_SCALE_MAX)))
	## Use the full per-row budget — do not shrink the slot because fonts wanted 2×.
	var slot_h: float = row_budget + CARD_PAD * 2.0
	## Equal row heights so option Ability has the same room as the source.
	var max_big: Vector2 = Vector2(slot_w, slot_h)
	var max_small: Vector2 = Vector2(slot_w, slot_h)
	tile_boost_factor = want_factor
	var layout: Dictionary = {}
	for _pass in 14:
		await get_tree().process_frame
		if was != _seq:
			return {}
		_held.reset_size()
		var cap_held: float = floor_y - _held.size.y
		_held.position = Vector2(PICK_MID.x - _held.size.x * 0.5, cap_held)
		layout = _layout_downgrade_trees(groups, mines, bigs, arrows, tree_y, max_big, max_small)
		var blocked: Array = _downgrade_blocked_rects(cap_held - gap)
		var chrome_hit: bool = _downgrade_tiles_hit(groups, mines, bigs, blocked)
		var overlap_hit: bool = _downgrade_tiles_overlap(groups, mines, bigs)
		var ability_hit: bool = not _downgrade_ability_unclipped(groups, mines, bigs)
		if (
			not chrome_hit
			and _downgrade_tiles_in_view(groups, mines, bigs)
			and not overlap_hit
			and not ability_hit
		):
			break
		## Keep slot width. Chrome/overlap → ease height. Ability only → shrink type, keep height.
		if chrome_hit or overlap_hit:
			tile_boost_factor = maxf(0.7, tile_boost_factor * 0.9)
			max_big = Vector2(slot_w, maxf(150.0, max_big.y * 0.94))
			max_small = Vector2(slot_w, maxf(150.0, max_small.y * 0.94))
		elif ability_hit:
			tile_boost_factor = maxf(0.7, tile_boost_factor * 0.88)
	## Re-measure after Ability labels finish wrapping; keep easing until chrome is clear.
	for _settle in 20:
		await get_tree().process_frame
		if was != _seq:
			return {}
		_held.reset_size()
		var cap_held3: float = floor_y - _held.size.y
		_held.position = Vector2(PICK_MID.x - _held.size.x * 0.5, cap_held3)
		layout = _layout_downgrade_trees(groups, mines, bigs, arrows, tree_y, max_big, max_small)
		var blocked3: Array = _downgrade_blocked_rects(cap_held3 - gap)
		var chrome3: bool = _downgrade_tiles_hit(groups, mines, bigs, blocked3)
		var overlap3: bool = _downgrade_tiles_overlap(groups, mines, bigs)
		var ability3: bool = not _downgrade_ability_unclipped(groups, mines, bigs)
		if (
			not chrome3
			and _downgrade_tiles_in_view(groups, mines, bigs)
			and not overlap3
			and not ability3
		):
			var stable := true
			for _hold in 3:
				await get_tree().process_frame
				if was != _seq:
					return {}
				layout = _layout_downgrade_trees(groups, mines, bigs, arrows, tree_y, max_big, max_small)
				if (
					_downgrade_tiles_hit(groups, mines, bigs, blocked3)
					or not _downgrade_tiles_in_view(groups, mines, bigs)
					or _downgrade_tiles_overlap(groups, mines, bigs)
					or not _downgrade_ability_unclipped(groups, mines, bigs)
				):
					stable = false
					break
			if stable:
				break
		if chrome3 or overlap3:
			tile_boost_factor = maxf(0.7, tile_boost_factor * 0.9)
			max_big = Vector2(slot_w, maxf(150.0, max_big.y * 0.94))
			max_small = Vector2(slot_w, maxf(150.0, max_small.y * 0.94))
		elif ability3:
			tile_boost_factor = maxf(0.7, tile_boost_factor * 0.88)
	## Hard stop: chrome + no card-on-card overlap + Ability fully inside its tile.
	for _hard in 10:
		_held.reset_size()
		var cap_hard: float = floor_y - _held.size.y
		_held.position = Vector2(PICK_MID.x - _held.size.x * 0.5, cap_hard)
		layout = _layout_downgrade_trees(groups, mines, bigs, arrows, tree_y, max_big, max_small)
		var chrome_h: bool = _downgrade_tiles_hit(groups, mines, bigs, _downgrade_blocked_rects(cap_hard - gap))
		var overlap_h: bool = _downgrade_tiles_overlap(groups, mines, bigs)
		var ability_h: bool = not _downgrade_ability_unclipped(groups, mines, bigs)
		if not chrome_h and not overlap_h and not ability_h:
			break
		if chrome_h or overlap_h:
			tile_boost_factor = maxf(0.65, tile_boost_factor * 0.88)
			max_big = Vector2(slot_w, maxf(140.0, max_big.y * 0.92))
			max_small = Vector2(slot_w, maxf(140.0, max_small.y * 0.92))
		elif ability_h:
			tile_boost_factor = maxf(0.65, tile_boost_factor * 0.85)
		await get_tree().process_frame
		if was != _seq:
			return {}
	wide = float(layout.get("wide", wide))
	_freeze_soup_plates(bigs, mines)
	_tween().tween_property(_trees, "modulate:a", 1.0, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not _still():
		## The options slide out from under the current card.
		for s in smalls:
			var home: Vector2 = s.position
			s.position = Vector2((wide - s.size.x) * 0.5, 0)
			_tween().tween_property(s, "position", home, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	KIT.cue(_sfx(), &"cabin.item_pop")
	var got: Variant = await _await_pick()
	if got == null:
		return {}
	return {"from": str(got["from"]), "to": str(got["to"])}


## Lock Ability wrap after layout so late RTL growth cannot poke the pot mouth
## or spill outside the tile frame.
func _freeze_soup_plates(bigs: Array, mines: Array) -> void:
	var tiles: Array = []
	for b in bigs:
		tiles.append(b)
	for mine in mines:
		for s in mine:
			tiles.append(s)
	for t in tiles:
		var tile: Control = t as Control
		if tile == null:
			continue
		var mount: Control = tile.get_node_or_null("CardMount") as Control
		var inner_w: float = maxf(120.0, tile.size.x - CARD_PAD * 2.0)
		var plate: Control = tile.get_meta("plate") if tile.has_meta("plate") else tile.find_child("RestMountCol", true, false)
		if plate is Control:
			_constrain_restmount_width(plate as Control, inner_w)
			## If meta plate is the HoverPanel root, constrain that; also walk up from body.
			var body0: RichTextLabel = tile.find_child("InspectBody", true, false) as RichTextLabel
			if body0 != null:
				var root: Control = body0.get_parent() as Control
				while root != null and root != tile:
					if root.name == "RestMountCol" and root.get_parent() is Control:
						_constrain_restmount_width(root.get_parent() as Control, inner_w)
						break
					root = root.get_parent() as Control
		var body: RichTextLabel = tile.find_child("InspectBody", true, false) as RichTextLabel
		if body != null:
			body.fit_content = true
			body.scroll_active = false
			body.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			body.custom_minimum_size.x = maxf(120.0, inner_w - 8.0)
			body.size.x = body.custom_minimum_size.x
			## Shrink type / portrait until the full Ability height sits inside the tile.
			## Never truncate by capping size — that would hide text Nathan needs to read.
			var fs: int = 14
			if body.has_theme_font_size_override("normal_font_size"):
				fs = int(body.get_theme_font_size("normal_font_size"))
			var name_lab: Label = tile.find_child("InspectName", true, false) as Label
			var rank_lab: Label = tile.find_child("RankLabel", true, false) as Label
			var head: Node = tile.find_child("RestMountHead", true, false)
			for _shrink in 18:
				body.reset_size()
				var bh_try: float = maxf(body.size.y, body.get_content_height())
				var bottom_try: float = body.global_position.y + bh_try
				if bottom_try <= tile.global_position.y + tile.size.y + 1.0:
					break
				fs = maxi(9, fs - 1)
				body.add_theme_font_size_override("normal_font_size", fs)
				body.add_theme_font_size_override("bold_font_size", fs)
				if name_lab != null:
					var nfs: int = name_lab.get_theme_font_size("font_size")
					name_lab.add_theme_font_size_override("font_size", maxi(12, nfs - 1))
					name_lab.reset_size()
				if rank_lab != null:
					var rfs: int = rank_lab.get_theme_font_size("font_size")
					rank_lab.add_theme_font_size_override("font_size", maxi(10, rfs - 1))
					rank_lab.reset_size()
				if head != null:
					for ch in head.get_children():
						if ch is TextureRect:
							var pic: TextureRect = ch as TextureRect
							pic.custom_minimum_size = Vector2(
								maxf(20.0, floorf(pic.custom_minimum_size.x * 0.82)),
								maxf(20.0, floorf(pic.custom_minimum_size.y * 0.82))
							)
							break
					if head is Control:
						(head as Control).reset_size()
				## Reflow the plate so the Ability body moves up after a smaller portrait.
				if plate is Control:
					(plate as Control).reset_size()
				var col: Control = tile.find_child("RestMountCol", true, false) as Control
				if col != null:
					col.reset_size()
			body.reset_size()
			var bh: float = maxf(body.size.y, body.get_content_height())
			body.fit_content = false
			body.custom_minimum_size = Vector2(body.custom_minimum_size.x, bh)
			body.size = body.custom_minimum_size
			body.scroll_active = false
		if mount != null:
			mount.clip_contents = true
			mount.custom_minimum_size = mount.size
		tile.clip_contents = true
		tile.custom_minimum_size = tile.size
		tile.size = tile.custom_minimum_size


func _downgrade_tile_rect(tile: Control) -> Rect2:
	## Prefer global: PanelContainer size can lag local origin math while labels wrap.
	if tile.is_inside_tree():
		return Rect2(tile.global_position, tile.size)
	return Rect2(tile.position, tile.size)


func _downgrade_tiles_hit(groups: Array, mines: Array, bigs: Array, blocked: Array) -> bool:
	for n in groups.size():
		var big: Control = bigs[n] as Control
		if _rect_hits_any(_downgrade_tile_rect(big), blocked):
			return true
		for s in mines[n]:
			if _rect_hits_any(_downgrade_tile_rect(s as Control), blocked):
				return true
	return false


func _downgrade_tiles_in_view(groups: Array, mines: Array, bigs: Array) -> bool:
	var view := Rect2(8.0, 8.0, 1664.0, 1024.0)
	for n in groups.size():
		var big: Control = bigs[n] as Control
		if not view.encloses(_downgrade_tile_rect(big)):
			return false
		for s in mines[n]:
			if not view.encloses(_downgrade_tile_rect(s as Control)):
				return false
	return true


## True when any two soup tiles overlap (even slightly). Options must never cover each other.
func _downgrade_tiles_overlap(groups: Array, mines: Array, bigs: Array) -> bool:
	var rects: Array = []
	for n in groups.size():
		rects.append(_downgrade_tile_rect(bigs[n] as Control))
		for s in mines[n]:
			rects.append(_downgrade_tile_rect(s as Control))
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if (rects[i] as Rect2).intersects(rects[j] as Rect2):
				return true
	return false


## Ability body must sit fully inside its tile (not clipped by the frame / sibling cards).
func _downgrade_ability_unclipped(groups: Array, mines: Array, bigs: Array) -> bool:
	var tiles: Array = []
	for b in bigs:
		tiles.append(b)
	for mine in mines:
		for s in mine:
			tiles.append(s)
	for t in tiles:
		var tile: Control = t as Control
		if tile == null:
			continue
		var body: RichTextLabel = tile.find_child("InspectBody", true, false) as RichTextLabel
		if body == null or not body.is_inside_tree():
			continue
		if str(body.get_parsed_text()).strip_edges() == "":
			return false
		## Width must wrap to the slot (stock RestMount is 348 — reject if still that wide in a
		## narrower tile). Height must end inside the tile frame.
		var max_w: float = maxf(80.0, tile.size.x - CARD_PAD * 2.0)
		if body.size.x > max_w + 2.0 and body.custom_minimum_size.x > max_w + 2.0:
			return false
		var tr := _downgrade_tile_rect(tile)
		## Always measure real content height — a capped size would hide clipped Ability.
		var bh: float = maxf(body.size.y, body.get_content_height())
		var body_bottom: float = body.global_position.y + bh
		if body_bottom > tr.end.y + 2.0:
			return false
		if body.global_position.x < tr.position.x - 2.0:
			return false
	return true


## Refit RestMount plates and centre the trees across the open mid-band.
## Options sit in a row (or 2+1 grid) under each source — never overlapping.
## Returns {wide, stack_bottom, stack_top, clear}.
func _layout_downgrade_trees(
	groups: Array,
	mines: Array,
	bigs: Array,
	arrows: Array,
	tree_y: float,
	max_big: Vector2 = BIG,
	max_small: Vector2 = SMALL
) -> Dictionary:
	for b in bigs:
		_fit_plate_in_tile(b as PanelContainer, max_big)
	for mine in mines:
		for s in mine:
			_fit_plate_in_tile(s as PanelContainer, max_small)
	var tree_widths: Array = []
	var stack_h: float = 0.0
	for n in groups.size():
		var mine: Array = mines[n]
		var big: Control = bigs[n] as Control
		## Option row width drives the column; source is centred over it.
		var row_w: float = big.size.x
		var top_count: int = mine.size()
		if downgrade_option_grid and mine.size() >= 3:
			top_count = 2
		if downgrade_option_row and not mine.is_empty():
			row_w = 0.0
			for k in top_count:
				row_w += (mine[k] as Control).size.x
				if k < top_count - 1:
					row_w += SMALL_GAP
			row_w = maxf(row_w, big.size.x)
		else:
			for s in mine:
				row_w = maxf(row_w, (s as Control).size.x)
		big.position = Vector2((row_w - big.size.x) * 0.5, 0)
		var opt_y: float = big.size.y + OPT_GAP
		if downgrade_option_grid and mine.size() >= 3:
			## 2 on the first option row, remaining centred on a second row.
			var top_w: float = 0.0
			for k in 2:
				top_w += (mine[k] as Control).size.x
				if k < 1:
					top_w += SMALL_GAP
			var x_opt: float = maxf(0.0, (row_w - top_w) * 0.5)
			var row1_h: float = 0.0
			for k in 2:
				var opt: Control = mine[k] as Control
				opt.position = Vector2(x_opt, opt_y)
				x_opt += opt.size.x + SMALL_GAP
				row1_h = maxf(row1_h, opt.size.y)
			opt_y += row1_h + OPT_GAP
			var bot_w: float = 0.0
			for k in range(2, mine.size()):
				bot_w += (mine[k] as Control).size.x
				if k < mine.size() - 1:
					bot_w += SMALL_GAP
			x_opt = maxf(0.0, (row_w - bot_w) * 0.5)
			var row2_h: float = 0.0
			for k in range(2, mine.size()):
				var opt2: Control = mine[k] as Control
				opt2.position = Vector2(x_opt, opt_y)
				x_opt += opt2.size.x + SMALL_GAP
				row2_h = maxf(row2_h, opt2.size.y)
			stack_h = maxf(stack_h, opt_y + row2_h)
		elif downgrade_option_row:
			## Centre the option row under the source.
			var opts_w: float = 0.0
			for k in mine.size():
				opts_w += (mine[k] as Control).size.x
				if k < mine.size() - 1:
					opts_w += SMALL_GAP
			var x_row: float = maxf(0.0, (row_w - opts_w) * 0.5)
			var opt_h: float = 0.0
			for s in mine:
				var opt: Control = s as Control
				opt.position = Vector2(x_row, opt_y)
				x_row += opt.size.x + SMALL_GAP
				opt_h = maxf(opt_h, opt.size.y)
			stack_h = maxf(stack_h, opt_y + opt_h if not mine.is_empty() else big.size.y)
		else:
			## Fallback column with positive gaps (never tuck/overlap).
			for s in mine:
				var opt: Control = s as Control
				opt.position = Vector2((row_w - opt.size.x) * 0.5, opt_y)
				opt_y += opt.size.y + OPT_GAP
			stack_h = maxf(stack_h, opt_y - OPT_GAP if not mine.is_empty() else big.size.y)
		tree_widths.append(row_w)
	var total_w: float = 0.0
	for w in tree_widths:
		total_w += float(w)
	total_w += TREE_GAP * maxf(0.0, float(tree_widths.size() - 1))
	## Full open band: Delve Score → right edge. Ladder / frame / portal may sit under cards.
	var left_limit: float = DELVE_CLEAR_X
	var right_limit: float = 1680.0 - 24.0
	if _heading != null and _heading.visible:
		tree_y = maxf(tree_y, _downgrade_head_bottom() + HEAD_TREE_GAP)
	if tree_y < WILL_CLEAR.end.y:
		tree_y = maxf(tree_y, WILL_CLEAR.end.y + 8.0)
	if tree_y < BIOME_CLEAR.end.y:
		tree_y = maxf(tree_y, BIOME_CLEAR.end.y + 8.0)
	if tree_y < HEAD_CLEAR.end.y:
		tree_y = maxf(tree_y, HEAD_CLEAR.end.y + 8.0)
	## Prefer spanning the whole band (left-align when the row fills it).
	var x0: float = left_limit
	if total_w < band_span(left_limit, right_limit):
		x0 = left_limit + (band_span(left_limit, right_limit) - total_w) * 0.5
	if x0 + total_w > right_limit:
		x0 = maxf(left_limit, right_limit - total_w)
	var x: float = x0
	var arrow_i := 0
	for n in groups.size():
		(groups[n] as Control).position = Vector2(x, tree_y)
		var mine: Array = mines[n]
		var big: Control = bigs[n] as Control
		## One arrow per option, pointing at the option centre from under the source.
		for k in mine.size():
			if arrow_i >= arrows.size():
				break
			var opt: Control = mine[k] as Control
			(arrows[arrow_i] as Node2D).position = Vector2(
				opt.position.x + opt.size.x * 0.5,
				big.size.y + OPT_GAP * 0.5
			)
			arrow_i += 1
		x += float(tree_widths[n]) + TREE_GAP
	var blocked: Array = _downgrade_blocked_rects(1034.0)
	var clear := (
		not _downgrade_tiles_hit(groups, mines, bigs, blocked)
		and not _downgrade_tiles_overlap(groups, mines, bigs)
	)
	return {
		"wide": float(tree_widths[0]) if not tree_widths.is_empty() else max_small.x * 2.0 + SMALL_GAP,
		"stack_bottom": tree_y + stack_h,
		"stack_top": tree_y,
		"clear": clear
	}


func band_span(left_limit: float, right_limit: float) -> float:
	return maxf(0.0, right_limit - left_limit)


func _wire_small(small: Control, tree: Dictionary, k: int, groups: Array, group: Control, big: Control) -> void:
	small.mouse_filter = Control.MOUSE_FILTER_STOP
	small.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	small.set_meta("key_direct", true)
	small.set_meta("to", str(tree["to"][k].get("id", "")))
	small.set_meta("from", str(tree["from"].get("id", "")))
	var edge: Color = RANK_EDGE[int(tree["to"][k].get("rank", 1))]
	var top: Color = RANK_EDGE[int(tree["from"].get("rank", 2))]
	small.mouse_entered.connect(func() -> void:
		if _picked != null:
			return
		small.add_theme_stylebox_override("panel", _tile_box(Color("a6e85c"), false, 5))
		big.add_theme_stylebox_override("panel", _tile_box(Color("a6e85c"), true, 5))
		for g in groups:
			(g as Control).modulate = Color.WHITE if g == group else Color(0.5, 0.5, 0.5)
		KIT.cue(_sfx(), &"cabin.hover")
	)
	small.mouse_exited.connect(func() -> void:
		if _picked != null:
			return
		small.add_theme_stylebox_override("panel", _tile_box(edge, false))
		big.add_theme_stylebox_override("panel", _tile_box(top, true))
		for g in groups:
			(g as Control).modulate = Color.WHITE
	)
	small.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and _picked == null:
			_tree_picked = {"big": big, "small": small, "from": tree["from"], "to": tree["to"][k]}
			_picked = {"from": small.get_meta("from"), "to": small.get_meta("to")}
	)


func _tile_box(edge: Color, wide: bool, width: int = 3) -> StyleBoxFlat:
	var sb := _board(edge, width)
	## Transparent fill — the RestMount plate paints its own oak card.
	sb.bg_color = Color(0.08, 0.05, 0.03, 0.35)
	sb.content_margin_left = CARD_PAD
	sb.content_margin_right = CARD_PAD
	sb.content_margin_top = CARD_PAD
	sb.content_margin_bottom = CARD_PAD
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 5)
	return sb


## A monster tile: the game's RestMount hover card (same as Boss wall pop-up / wheel data),
## scaled into the soup picker slot. No bespoke Ability / Attack-HP text renderer.
func _tile(row: Dictionary, wide: bool) -> PanelContainer:
	var rank: int = clampi(int(row.get("rank", 1)), 1, 3)
	var edge: Color = RANK_EDGE[rank]
	var tile := PanelContainer.new()
	tile.name = "SoupTile_%s" % str(row.get("id", rank))
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.clip_contents = false
	tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tile.add_theme_stylebox_override("panel", _tile_box(edge, wide))
	tile.set_meta("brief", row)
	tile.set_meta("wide", wide)
	tile.set_meta("edge", edge)
	var max_slot: Vector2 = BIG if wide else SMALL
	var mount := Control.new()
	mount.name = "CardMount"
	mount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mount.clip_contents = false
	mount.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tile.add_child(mount)
	var card: Control = _monster_plate(row)
	if card == null:
		## Last-resort name only so a missing host never blanks the picker.
		var fallback := _label(str(row.get("name", "?")), 22, CREAM, true)
		fallback.custom_minimum_size = Vector2(max_slot.x - CARD_PAD * 2.0, 0)
		mount.add_child(fallback)
		tile.custom_minimum_size = max_slot
		tile.size = max_slot
		return tile
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mount.add_child(card)
	tile.set_meta("plate", card)
	_fit_plate_in_tile(tile, max_slot)
	return tile


## Main builds the real HoverPanel RestMount card (Ability + heart / attack icons).
func _monster_plate(row: Dictionary) -> Control:
	var id := str(row.get("id", ""))
	if id == "" or room == null:
		return null
	var host = room.get_parent()
	if host != null and host.has_method("soup_monster_card"):
		return host.soup_monster_card(id)
	return null


## Grow a RestMount plate to fill `target_w` / `factor` by re-laying type/portrait (crisp),
## not by blurry fractional Control.scale. `factor` may exceed width ratio so tall open
## space still gets used when the tree row is width-capped near stock RestMount size.
func _boost_soup_plate(card: Control, target_w: float, factor: float = -1.0) -> void:
	if card == null:
		return
	## Allow narrower than stock RestMount when 2×2 option rows share the mid-band.
	target_w = maxf(target_w, 200.0)
	if factor < 0.0:
		factor = target_w / 348.0
	## Sub-1.0 is allowed: pot-mouth height caps force smaller type so Ability stays readable.
	factor = clampf(factor, 0.65, float(PLATE_SCALE_MAX))
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_constrain_restmount_width(card, target_w)
	var body: RichTextLabel = card.find_child("InspectBody", true, false) as RichTextLabel
	var name_lab: Label = card.find_child("InspectName", true, false) as Label
	var rank_lab: Label = card.find_child("RankLabel", true, false) as Label
	if body != null:
		body.fit_content = true
		body.scroll_active = false
		## Smaller type in short/narrow/height-capped soup slots so long Ability fits.
		var fs_base: float = 14.0
		if target_w < 320.0 or factor < 1.0:
			fs_base = 11.0
		if factor < 0.85:
			fs_base = 10.0
		var fs: int = clampi(int(round(fs_base * factor)), 9, 28)
		body.add_theme_font_size_override("normal_font_size", fs)
		body.add_theme_font_size_override("bold_font_size", fs)
	if name_lab != null:
		var nfs: int = clampi(int(round(20.0 * factor)), 12, 36)
		name_lab.add_theme_font_size_override("font_size", nfs)
		name_lab.custom_minimum_size.x = minf(target_w * 0.45, maxf(name_lab.custom_minimum_size.x, 80.0) * minf(factor, 1.25) + 8.0)
	if rank_lab != null:
		rank_lab.add_theme_font_size_override("font_size", clampi(int(round(12.0 * factor)), 10, 22))
	## Portrait TextureRect under RestMountHead.
	var head: Node = card.find_child("RestMountHead", true, false)
	if head != null:
		for ch in head.get_children():
			if ch is TextureRect:
				var pic: TextureRect = ch as TextureRect
				var base: Vector2 = pic.custom_minimum_size
				if base.x < 8.0:
					base = Vector2(64, 64)
				## Keep portraits modest so Ability keeps vertical room.
				var pfactor: float = minf(factor, 1.0) if target_w < 340.0 or factor < 1.0 else factor
				pic.custom_minimum_size = Vector2(
					maxf(20.0, roundf(base.x * pfactor)),
					maxf(20.0, roundf(base.y * pfactor))
				)
				pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				break
	card.reset_size()


## HoverPanel RestMount hard-codes InspectBody at 324px and the plate up to 348px.
## Force the whole plate into `w` so Ability wraps inside the soup tile slot.
func _constrain_restmount_width(card: Control, w: float) -> void:
	if card == null:
		return
	w = maxf(160.0, w)
	card.custom_minimum_size = Vector2(w, 0)
	card.size.x = w
	var col: Control = card.find_child("RestMountCol", true, false) as Control
	if col != null:
		col.custom_minimum_size.x = maxf(120.0, w - 16.0)
		col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var body: RichTextLabel = card.find_child("InspectBody", true, false) as RichTextLabel
	if body != null:
		var bw: float = maxf(120.0, w - 24.0)
		body.custom_minimum_size = Vector2(bw, 0)
		body.size.x = bw
		## Shrink-begin so EXPAND_FILL cannot stretch back to the stock 324px min.
		body.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		body.fit_content = true
		body.scroll_active = false


## Scale the RestMount plate into the slot; wrapper size tracks the drawn card (no empty belly).
## Prefer whole-number Control.scale (2× / 1×). When 2× will not fit, re-layout the plate
## larger (fonts / width) so the open area is used without blurry fractional scaling.
func _fit_plate_in_tile(tile: PanelContainer, max_slot: Vector2) -> void:
	var mount: Control = tile.get_node_or_null("CardMount") as Control
	if mount == null:
		tile.custom_minimum_size = max_slot
		tile.size = max_slot
		return
	## Rebuild from the brief every pass so font boosts never stack across layout retries.
	var brief: Dictionary = tile.get_meta("brief") if tile.has_meta("brief") else {}
	for ch in mount.get_children():
		mount.remove_child(ch)
		ch.queue_free()
	var card: Control = _monster_plate(brief)
	if card == null:
		tile.custom_minimum_size = max_slot
		tile.size = max_slot
		return
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mount.add_child(card)
	tile.set_meta("plate", card)
	var wide: bool = bool(tile.get_meta("wide", true))
	var top_pad: float = CARD_PAD
	var pad_x: float = CARD_PAD * 2.0
	var pad_y: float = top_pad + CARD_PAD
	var inner := Vector2(maxf(32.0, max_slot.x - pad_x), maxf(32.0, max_slot.y - pad_y))
	## First measure the stock RestMount plate.
	card.scale = Vector2.ONE
	card.reset_size()
	var nat: Vector2 = card.get_combined_minimum_size()
	if nat.x < 8.0:
		nat.x = 348.0
	if nat.y < 8.0:
		nat.y = 160.0
	var raw: float = minf(inner.x / nat.x, inner.y / maxf(1.0, nat.y))
	var sc: float = 1.0
	if raw >= float(PLATE_SCALE_MAX) - 0.02:
		## True 2× Control.scale fits — crisp Nearest pixel art.
		sc = float(PLATE_SCALE_MAX)
		card.custom_minimum_size = nat
		card.size = nat
	else:
		## Re-layout up toward the slot (crisp fonts / portrait). Keep Control.scale at 1 —
		## never blur with fractional scale; ease target_w / factor until the plate fits.
		var target_w: float = clampf(inner.x, 200.0, 348.0 * float(PLATE_SCALE_MAX))
		## Prefer the live settle factor (may be <1 for height-capped Boss 2×2).
		var factor: float = tile_boost_factor if tile_boost_factor > 0.0 else (target_w / 348.0)
		factor = minf(factor, maxf(0.65, inner.y / 190.0))
		for _try in 10:
			var guess_h: float = 190.0 * factor
			if guess_h > inner.y and inner.y > 80.0:
				factor = maxf(0.65, inner.y / 190.0)
			## Rebuild from stock each try so boosts do not stack.
			for old in mount.get_children():
				mount.remove_child(old)
				old.queue_free()
			card = _monster_plate(brief)
			if card == null:
				break
			card.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mount.add_child(card)
			tile.set_meta("plate", card)
			_boost_soup_plate(card, target_w, factor)
			nat = card.get_combined_minimum_size()
			if nat.x < 8.0:
				nat.x = target_w
			if nat.y < 8.0:
				nat.y = 160.0
			if nat.x <= inner.x + 1.0 and nat.y <= inner.y + 1.0:
				break
			target_w = maxf(200.0, target_w * 0.94)
			factor = maxf(0.65, factor * 0.92)
		sc = 1.0
		card.custom_minimum_size = nat
		card.size = nat
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card.scale = Vector2(sc, sc)
	card.position = Vector2.ZERO
	## Keep Ability wrapped to the slot — never the stock 324/348 RestMount width.
	_constrain_restmount_width(card, inner.x)
	card.reset_size()
	nat = card.get_combined_minimum_size()
	tile.set_meta("plate_scale", sc)
	tile.set_meta("plate_boost_w", inner.x)
	## Fill the slot so option columns span the mid-band (no tiny hugged frames).
	## Prefer the slot height so Ability has room; content may clip only if still over.
	var drawn := Vector2(inner.x, inner.y)
	if nat.y * sc + 1.0 < inner.y:
		drawn.y = maxf(ceilf(nat.y * sc), minf(inner.y, ceilf(nat.y * sc) + 8.0))
	mount.custom_minimum_size = drawn
	mount.size = drawn
	mount.clip_contents = true
	mount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mount.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var wrap := Vector2(max_slot.x, max_slot.y)
	tile.clip_contents = true
	tile.custom_minimum_size = wrap
	tile.size = wrap


## The back of a wide tile: nothing but the colour of its rank.
func _tile_back(rank: int) -> PanelContainer:
	var tile := PanelContainer.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.custom_minimum_size = BIG
	tile.size = BIG
	var sb := _tile_box(RANK_EDGE[rank], true, 8)
	sb.bg_color = RANK_FILL[rank]
	tile.add_theme_stylebox_override("panel", sb)
	var head := _plate(_tex("back_" + str(RANK_KEYS[rank])), Rect2(0, 0, 96, 96))
	head.custom_minimum_size = Vector2(96, 96)
	head.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.add_child(head)
	return tile


## A small arrow pointing down out of the big tile, in the colour it leads to.
func _arrow(at: Vector2, color: Color) -> Polygon2D:
	var a := Polygon2D.new()
	a.polygon = PackedVector2Array([Vector2(-16, 0), Vector2(16, 0), Vector2(0, 14)])
	a.color = color
	a.position = at
	return a


## The room's own pile of items would show through behind the row of them here.
func _hide_haul(on: bool) -> void:
	if room._loot_grid != null and is_instance_valid(room._loot_grid):
		room._loot_grid.modulate.a = 0.0 if on else 1.0


## The items in hand, so the choice of monster can be made against them.
func _show_held(held: Array) -> void:
	for c in _held.get_children():
		_held.remove_child(c)
		c.queue_free()
	_held.visible = not held.is_empty()
	if held.is_empty():
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_held.add_child(row)
	row.add_child(_label(KIT.copy_text("soup.downgrade.hand"), 22, CREAM))
	for it in held:
		var pic := _plate(room.item_tex(it), Rect2(0, 0, 48, 48))
		pic.custom_minimum_size = Vector2(48, 48)
		pic.mouse_filter = Control.MOUSE_FILTER_STOP
		pic.mouse_entered.connect(func() -> void: hovered_item.emit(it, pic))
		pic.mouse_exited.connect(func() -> void: unhovered_item.emit())
		row.add_child(pic)


## The monster just picked turns over, its back changes colour, and it turns back as the
## weaker one, which then flies through the portal to wait down there.
func play_downgrade(i: int) -> void:
	if _tree_picked.is_empty():
		return
	var seq := _seq
	var big: Control = _tree_picked["big"]
	var small: Control = _tree_picked["small"]
	var was: Dictionary = _tree_picked["from"]
	var now: Dictionary = _tree_picked["to"]
	_tree_picked = {}
	var from_at: Vector2 = big.global_position
	var small_at: Vector2 = small.global_position
	for s in [big, small]:
		(s as Control).get_parent().remove_child(s)
		_fx.add_child(s)
		(s as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	small.global_position = small_at
	small.pivot_offset = small.size * 0.5
	small.add_theme_stylebox_override("panel", _tile_box(RANK_EDGE[int(now.get("rank", 1))], false))
	_heading.visible = false
	_held.visible = false
	_hide_haul(false)
	_drop_token(i)
	_tween().tween_property(_trees, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	## The tile that turns: one holder, its face swapped while it is edge-on.
	var coin := Control.new()
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face: Vector2 = big.size
	coin.size = face
	coin.pivot_offset = face * 0.5
	_fx.add_child(coin)
	coin.global_position = from_at
	big.get_parent().remove_child(big)
	_face(coin, big)
	big.add_theme_stylebox_override("panel", _tile_box(RANK_EDGE[int(was.get("rank", 2))], true))
	var mid: Vector2 = FLIP_AT - face * 0.5
	if _still():
		small.queue_free()
		_face(coin, _tile(now, true))
		coin.global_position = mid
		KIT.cue(_sfx(), &"item.use.polymorph")
		await _wait(1.0)
		if seq == _seq:
			coin.queue_free()
			_trees.visible = false
		return
	## What it will be is pulled up into it.
	var pull := _tween()
	pull.tween_property(coin, "global_position", mid, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pull.parallel().tween_property(small, "global_position", FLIP_AT - small.size * 0.5, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	pull.parallel().tween_property(small, "scale", Vector2(0.3, 0.3), 0.26)
	pull.parallel().tween_property(small, "modulate:a", 0.0, 0.26).set_ease(Tween.EASE_IN)
	pull.tween_callback(small.queue_free)
	pull.parallel().tween_property(coin, "scale", Vector2(1.2, 1.2), 0.1)
	await _wait(0.36)
	if seq != _seq:
		return
	KIT.cue(_sfx(), &"item.use.polymorph")
	await _flip(coin, _tile_back(int(was.get("rank", 2))))
	if seq != _seq:
		return
	## It shudders, then poof: the back is a rank lower.
	var shake := _tween()
	for k in 6:
		shake.tween_property(coin, "rotation", (0.05 if k % 2 == 0 else -0.05) * (0.5 + 0.2 * k), 0.04)
	shake.tween_property(coin, "rotation", 0.0, 0.03)
	await _wait(0.27)
	if seq != _seq:
		return
	_face(coin, _tile_back(int(now.get("rank", 1))))
	KIT.cue(_sfx(), &"board.poof")
	_poof(FLIP_AT)
	var stamp := _label(KIT.copy_text("soup.downgrade.done"), 44, Color("c8f58a"))
	stamp.size = Vector2(600, 64)
	_fx.add_child(stamp)
	stamp.global_position = FLIP_AT + Vector2(-300, -220)
	stamp.pivot_offset = stamp.size * 0.5
	_pop(stamp, 1.6)
	coin.scale = Vector2(1.45, 0.95)
	_tween().tween_property(coin, "scale", Vector2(1.2, 1.2), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _wait(0.34)
	if seq != _seq:
		return
	await _flip(coin, _tile(now, true))
	if seq != _seq:
		return
	KIT.cue(_sfx(), &"cabin.shelf_chime")
	await _wait(0.75)
	if seq != _seq:
		return
	## Off it goes, to wait on the other side.
	KIT.cue(_sfx(), &"cabin.item_whoosh")
	var start: Vector2 = coin.global_position
	var end: Vector2 = PORTAL - face * 0.5
	var top: Vector2 = (start + end) * 0.5 + Vector2(0, -230)
	var cid := coin.get_instance_id()
	var fly := _tween()
	fly.tween_method(func(t: float) -> void:
		var n := instance_from_id(cid) as Control
		if n == null:
			return
		var u := 1.0 - t
		n.global_position = u * u * start + 2.0 * u * t * top + t * t * end
		n.scale = Vector2.ONE * lerpf(1.2, 0.1, t * t)
		n.rotation = t * t * TAU
	, 0.0, 1.0, 0.5)
	fly.parallel().tween_property(stamp, "modulate:a", 0.0, 0.3)
	fly.tween_callback(coin.queue_free)
	fly.tween_callback(stamp.queue_free)
	await _wait(0.5)
	if seq != _seq:
		return
	KIT.cue(_sfx(), &"cabin.item_pop")
	_ring(PORTAL, Color("8ec8f0"), 260.0)
	await _wait(0.3)
	if seq == _seq:
		_trees.visible = false


func _face(coin: Control, tile: Control) -> void:
	for c in coin.get_children():
		coin.remove_child(c)
		c.queue_free()
	coin.add_child(tile)
	tile.position = Vector2.ZERO
	tile.size = coin.size


## Half a turn each way, with the other side put on while it is edge-on.
func _flip(coin: Control, tile: Control) -> void:
	var seq := _seq
	_tween().tween_property(coin, "scale:x", 0.02, 0.13).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	await _wait(0.14)
	if seq != _seq:
		tile.queue_free()
		return
	_face(coin, tile)
	_tween().tween_property(coin, "scale:x", 1.2, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await _wait(0.17)


## The puff a beaten monster leaves, big, with Polymorph's purple and gold in it.
func _poof(at: Vector2) -> void:
	_ring(at, Color("c77dff"), 420.0)
	var sp := AnimatedSprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.scale = Vector2(17, 14)
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", 14.0)
	sf.set_animation_loop("default", false)
	for f in 5:
		sf.add_frame("default", load("res://assets/dungeon/vfx/defeat/defeat_poof_f%d.png" % f))
	sp.sprite_frames = sf
	sp.speed_scale = speed
	_fx.add_child(sp)
	sp.global_position = at
	sp.play("default")
	sp.animation_finished.connect(sp.queue_free)
	var star: Texture2D = load("res://assets/dungeon/vfx/star_04.png")
	for k in 22:
		var s := _plate(star, Rect2(0, 0, 72, 72))
		s.material = _glow()
		s.modulate = [Color("c77dff"), Color("ffe08a"), Color("8ec8f0")][k % 3]
		s.pivot_offset = Vector2(36, 36)
		_fx.add_child(s)
		s.global_position = at - Vector2(36, 36)
		var way := Vector2.from_angle(TAU * float(k) / 22.0 + randf_range(-0.12, 0.12))
		var tw := _tween()
		tw.tween_property(s, "global_position", s.global_position + way * Vector2(1.3, 0.8) * randf_range(170, 360), 0.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(s, "rotation", randf_range(-3.0, 3.0), 0.6)
		tw.tween_callback(s.queue_free)


## These pictures are light on black, so they are added to what is behind them.
func _glow() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func _ring(at: Vector2, color: Color, wide: float) -> void:
	var r := _plate(load("res://assets/dungeon/vfx/circle_05.png"), Rect2(0, 0, wide, wide))
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.modulate = color
	r.material = _glow()
	r.pivot_offset = Vector2.ONE * wide * 0.5
	r.scale = Vector2(0.2, 0.2)
	_fx.add_child(r)
	r.position = at - Vector2.ONE * wide * 0.5
	var tw := _tween()
	tw.tween_property(r, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(r, "modulate:a", 0.0, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(r.queue_free)


## Two items; returns the uid of the one taken.
func pick_item(i: int, cards: Array, offer: Array, utility: bool) -> int:
	_picked = null
	_present_token(i)
	if utility:
		_head("soup.pick.utility")
	else:
		_heading.visible = false ## the two cards say it all
	var second: Control = cards[1] if cards.size() > 1 else null
	var second_it: Dictionary = offer[1] if offer.size() > 1 else {}
	_draft.present("", "", cards[0], second, offer[0], second_it)
	for c in cards:
		c.set_meta("key_direct", true)
		c.set_meta("key_confirm", true)
	_draft.set_loot_pips(0, 0)
	_draft.reset_size()
	_place_draft()
	KIT.cue(_sfx(), &"cabin.item_pop")
	var seq := _seq
	await get_tree().process_frame
	if seq != _seq:
		return 0
	_place_draft()
	var got: Variant = await _await_pick()
	if got == null:
		return 0
	unhovered_item.emit()
	_nudge_pick()
	await _draft.play_pick_stamps(int(got))
	if seq != _seq:
		return 0
	_fly_to_satchel(int(got), offer)
	_draft.hide_draft()
	_heading.visible = false
	_drop_token(i)
	await _wait(0.21)
	return int(got)


func _place_draft() -> void:
	var sz: Vector2 = _draft.get_combined_minimum_size()
	_draft.size = sz
	_draft.position = Vector2(PICK_MID.x - sz.x * 0.5, 408)


func _fly_to_satchel(uid: int, offer: Array) -> void:
	if _still():
		return
	var card: Control = null
	for c in _draft.draft_cards():
		if "uid" in c and int(c.uid) == uid:
			card = c
	var tex: Texture2D = null
	for it in offer:
		if int(it.get("uid", 0)) == uid and room.has_method("item_tex"):
			tex = room.item_tex(it)
	if card == null or tex == null:
		return
	var g := _plate(tex, Rect2(0, 0, 96, 96))
	_fx.add_child(g)
	g.global_position = card.global_position + card.size * 0.5 - Vector2(48, 48)
	var tw := _tween()
	tw.tween_property(g, "global_position", Vector2(1136, 868), 0.196).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(g.queue_free)


## The stage clears and the portal is the only thing left to do.
## Wave 2 Batch D: no "N items … bought …" soup summary caption — pips live on the Delve Score pylon.
func play_done(items: int = -1, pips: int = 0, orders: Array = []) -> void:
	_cooking = false
	_done = true
	_heat = 0.0
	_pot.position = POT.position
	_count.visible = false
	for k in _tokens.keys():
		_drop_token(k)
	var pot_hot := _pot_hit != null and (
		_pot_hit.has_focus()
		or _pot_hit.get_global_rect().has_point(_pot_hit.get_global_mouse_position())
	)
	_set_prop_info_visible(pot_hot)
	_caption.visible = false
	## Keep SOUP_RECEIPT available for tests/telemetry; do not paint the sums line.
	if items >= 0:
		var _sums_unused: String = SOUP_RECEIPT.line(items, pips, orders, func(k: String, v: Dictionary) -> String: return KIT.fill_text(k, v))
		_sums_unused = ""
	_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seq := _seq
	_catcher.visible = true
	var tw := _tween()
	tw.tween_property(_catcher, "color:a", 0.0, 0.25)
	await _wait(0.25)
	_catcher.visible = false
	_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	speed = 1.0 if speed <= FAST else speed
	await _wait(3.0)
	if seq == _seq:
		_caption.visible = false
