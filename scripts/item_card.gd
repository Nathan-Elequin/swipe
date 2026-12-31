extends PanelContainer
## Named card. Icon + live number. Shift shows the hover equation in the number slot.

signal picked
signal hovered
signal unhovered
signal edit_wanted
signal passed_swipe
## Legacy Look C tag click (unused by Look H overlay). Kept so old connects stay safe.
signal mode_option_picked(opt: Dictionary)

const KEY_POINTER := preload("res://scripts/keys/key_pointer.gd")
const AwaitUtil := preload("res://scripts/await_util.gd")
const COPY := preload("res://scripts/player_copy.gd")
const PLAYTEST_FLAG := preload("res://scripts/playtest_flag.gd")
const RANK_SHIMMER := preload("res://scripts/rank_shimmer.gd")
const HEARTS := preload("res://scripts/ui/hearts.gd")
const FX_BUDGET := preload("res://scripts/combat_fx_budget.gd")
const FX_ONESHOT := preload("res://scripts/fx_oneshot.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const JUICE := preload("res://scripts/fx/juice_combat.gd")
const JUICE_UI := preload("res://scripts/fx/juice_ui.gd")
const CUES := preload("res://scripts/ui/colour_cues.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")
## Hotbar plate.
const CARD_W := 172.0
const CARD_H := 148.0
const SHOW_W := 236.0
## Draft / soup pick plates: tall enough for the longest catalog Ability lines
## (keyword icons + wrap) at 1680×1040 without clipping past the gold rim.
const SHOW_H := 400.0
## Pick-2 relic slabs (Visual Picker Option A, 2026-12-24): floating cards.
## Top: rarity ribbon → Crimson title → framed art. Middle: hotbar glyph row → full
## rules text. Bottom: Pick. Rank is only ever Common / Uncommon / Rare.
const RELIC_W := 210.0
const RELIC_H := 300.0
const RELIC_ICON := 96.0
const RELIC_TITLE_H := 36.0
const RELIC_FACE_H := 46.0
const RELIC_BODY_W := 186.0
const RELIC_RIBBON_H := 26.0
const RELIC_PICK_H := 36.0
## Dark framed plate behind the slab art (grows past the sprite by this much).
const RELIC_ART_FRAME_PAD := 4.0
## Idle stack retune (2026-11-02 Nathan F5 after #297). On the hotbar plate:
## title ~+50% vs post-#297 idle (font 14→21, title_h 16→24), sprite stays 58
## but nudged lower (IDLE_SPRITE_NUDGE) to close the gap above effect icons,
## face glyphs ~+20% (36→43) still vertically centered in the leftover band.
## Brand New / uncollected draft_glow shine is OFF (matte plates; aura kit stays).
const IDLE_CONTENT_MARGIN_TOP := 1
const IDLE_PAD_TOP := 1
const IDLE_TITLE_H := 24.0
const IDLE_TITLE_FONT_MAX := 21
const IDLE_TITLE_FONT_MIN := 15
const IDLE_ICON := 58.0
## Extra px under the title so the sprite sits closer to the face band.
const IDLE_SPRITE_NUDGE := 4
const IDLE_FACE_HOST_MIN_H := 46.0
## New-player words under the picture (scripts/item_words.gd). The picture gives up
## this much height so the card stays the same size in the hand.
const WORDS_H := 16.0

var uid: int = 0
var card_id: String = ""
var spent: bool = false
var kind: String = "ATK"

var _num: Label
var _ghost: Label
var _eq: RichTextLabel
var _mark: TextureRect
var _atk_pip: TextureRect
var _atk_pip_on: bool = false
## Gelatinous Cube Curse: live ATK/HP corner pips on the sprite + clean [skull] N face.
var _cube_atk_host: Control
var _cube_hp_host: Control
var _cube_atk_lab: Label
var _cube_hp_lab: Label
var _cube_atk_pip: TextureRect
var _cube_hp_pip: TextureRect
var _cube_stats_on: bool = false
var _cube_atk_n: int = -1
var _cube_hp_n: int = -1
var _icon: TextureRect
var _words: Label
var _words_text: String = ""
var _title
var _rank: Label
var _fill: Color
var _rim: Color
var _curse: bool = false
## Grandpa's Lantern Unique — lamp rim/glow, not Rare gold and not Curse plum.
var _unique: bool = false
## Token / curse dud plate + bleh badge (Rest Area / hotbar category, not a collectible).
var _dud: bool = false
var _dud_badge: TextureRect
## Phantom Dark Matter: full black curse veil — identity hidden, still clickable.
var _shrouded: bool = false
var _shroud_anim: bool = false
var _shroud_haze: Control
var _shroud_mark: Label
var _tier: int = 1
var _rank_pips = null
var _num_col: Color = Color.WHITE
var _shown: String = ""
var _edge_on: bool = false
var _edge_old: String = ""
var _edge_new: String = ""
var _pulse_tw: Tween
var _abacus_clack_tw: Tween
var _legal_known: bool = false
var _legal_now: bool = false
var _lift: Tween
var _formula: String = ""
var _formula_on: bool = false
var _glow: bool = false
var _glow_t: float = 0.0
var _style_wait: float = 0.0
var _rim_glow: bool = true
var _hot: bool = false
var _showcase: bool = false
## Pick-2 / soup draft: compact floating relic slab (Option A). Gate/Will showcase stays classic.
var _relic_slab: bool = false
## When false, mouse enter/exit still emit hovered/unhovered + style, but do not
## tween scale (pack screen cells clip; lift would spill into neighbours).
var _hover_lift: bool = true
## Base scale restored on mouse-out when hover lift is enabled (pack may set ≠1).
var _rest_scale: Vector2 = Vector2.ONE
var _pass_swipe: bool = false
var _ability: RichTextLabel
## Pick-2 rarity ribbon (Common / Uncommon / Rare).
var _rarity_ribbon: PanelContainer
var _rarity_lab: Label
## Pick-2 framed plate behind the art, and the spacer that pins Pick to the bottom.
var _art_frame: Panel
var _relic_spacer: Control
## Pick-2 explicit Pick button at the bottom of the slab.
var _pick_btn: Button
var _col: VBoxContainer
var _num_host: Control
var _steal_tex: Texture2D
var _press_from: Vector2 = Vector2.ZERO
var _holding: bool = false
var _echo_mark: TextureRect
var _infinite_mark: TextureRect
var _ouroboros_warn: bool = false
var _ouroboros_warn_pulse: Tween
var _token_chip: TextureRect
var _stone: ColorRect
var _frost_frame: TextureRect
var _playable: bool = false
var _guarding: bool = false
var _condition_unplayable: bool = false
var _hatch: Control
var _lock_shade: Control
var _chrome: Control
## Direction A aura kit (design/visual/SCREEN-hotbar-aura-kit.md).
## Priority when painting rings: Petrify/Unplayable > WARN > CHOICE > READY.
const AURA_OFF := ""
const AURA_READY := "ready"
const AURA_WARN := "warn"
const AURA_CHOICE := "choice"
const COL_READY := Color("F2A93B")
const COL_WARN := Color("E8553E")
const COL_CHOICE := Color("7CC8F0")
## Wastebasket queued-for-discard: warm crimson matching kw_discard.png.
const COL_WASTE := Color("D45A3A")
const COL_WASTE_GLOW := Color("FF8A5A")
const WASTE_DISCARD_ICON := "res://assets/ui/keyword/kw_discard.png"
const COL_LINK := Color("8E72F2")
## Junkie (Hoarder) Decay-symmetry palette — sage rim / galvanized tin mark.
const COL_JUNKIE_SAGE := Color("9EC28E")
const COL_JUNKIE_TIN := Color("C8D4E0")
const COL_HEX_GOOD := Color("5FD3A0")
const COL_TOLL_LETHAL := Color("C41E1E")
const COL_GARGOYLE := Color("B9A58A")
const COL_BASILISK := Color("9DB86E")
const COL_UNPLAYABLE := Color("8A8F96")
var _aura: bool = false
var _aura_role: String = AURA_OFF
## Slice 7: first-time Will points still available if brought home (warm wax-seal glint).
var _will_save_glint: bool = false
## Slice 7: warm keep shimmer for Rope/Soup haul (same eligibility; softer pulse).
var _will_keep_shimmer: bool = false
var _will_glint_tex: Texture2D
var _toss_pick: bool = false
## Gelatinous Cube: this seat is one of the two snacks (pulse + cyan ring).
var _offer_pick: bool = false
## Gelatinous Cube: this seat is not in the two-item offer (veil only; not unplayable hatch).
var _offer_dim: bool = false
var _offer_veil: ColorRect
## Merchant is offering to replace this item. Hover draws gold rising marks.
var _upgrade_offer: bool = false
var _log_focus: bool = false
var _plus: TextureRect
var _ban: TextureRect
var _used: Label
var _danger: bool = false
## Slice 3: self-HP-cost item would kill Sprout — skull badge on the plate.
var _lethal_skull: bool = false
var _lethal_skull_tex: TextureRect = null
var _hex_good: bool = false
var _bag_stamp: TextureRect
var _bounty_check: TextureRect
var _source_stamp: TextureRect
var _duration_band: TextureRect
var _decay_overlay: Control
var _decay_pip: TextureRect
var _decay_chain: TextureRect
var _warn_chip: Label
var _gaze_mark: TextureRect
var _gaze_warn: bool = false
var _decay_link: bool = false
var _decay_warn: bool = false
var _decay_solo: bool = false
## -1 = chain on left edge toward partner, +1 = right edge. 0 = hide chain.
var _decay_chain_side: int = 0
## Full rot behind the item (option A). Same on every Decay item at rest.
var _decay_spread_t: float = 0.0
const DECAY_ROT_REST := preload("res://assets/ui/aura/decay_rot_rest_172x148.png")
## Option D: C's frost frame pulled in toward the edges, drawn behind the item.
const FROZEN_READABLE_FRAME := preload("res://assets/dungeon/ui/frozen_card_frame_d_172x148.png")
const DECAY_ROT_SPREAD := preload("res://assets/ui/aura/decay_rot_spread_sheet_8x172x148.png")
const DECAY_SPREAD_FRAMES := 8
const DECAY_SPREAD_SEC := 0.55
var _gaze_entry: bool = false
var _petrify_source: String = "" # "" | "gargoyle" | "basilisk" | "ice_queen" | "crystal_warden"
var _crystal_shard_hint: bool = false
var _aura_pulse_tw: Tween
var _or: RichTextLabel
var _choice_badge: Label
var _cabinet_badge: Label
var _new_star: TextureRect
## Plain Control host so PanelContainer stretches the holder, not the 28×28 star.
var _new_star_holder: Control
var _junkie_on: bool = false
var _junkie_icon: TextureRect
var _junkie_flash: float = 0.0
var _junkie_punch: Tween
var _junkie_kept_on: bool = false
## Legacy bottom strip — hidden once Decay-symmetry chrome is on.
var _junkie_kept_edge: TextureRect
var _junkie_pip: TextureRect
var _junkie_kept_badge: Label
var _junkie_warn: bool = false
var _junkie_preview: Control
var _junkie_preview_icon: TextureRect
var _junkie_preview_lab: Label
var _junkie_overlay: Control
var _hp_cost: HBoxContainer
var _face: Control
var _glyph_rows: Array = []
var _sai_fx: AnimatedSprite2D
var _marble_fx: AnimatedSprite2D
## Draft pick stamps (assets/ui/draft/). Overlay only — not the gate door.
var _draft_stamp_fx: AnimatedSprite2D
var _recycle_return_fx: AnimatedSprite2D
var _shimmer_mat: ShaderMaterial
var _shimmer_clock: float = 0.0
var _sai_busy: bool = false
var _marble_busy: bool = false
var _pending_live: String = ""
var _armed: bool = false
var _armed_lab: Label
var _thrown: bool = false
var _cancel_pick: bool = false
## Look H mode choose: park the cancel X at the top-right corner (mock H1/H2).
var _cancel_corner: bool = false
var _selector_dim: bool = false
var _cancel_x: TextureRect
var _cancel_disc: ColorRect
var _selector_veil: Control
## Look C in-chrome tags — cleared always under Look H; stubs keep old calls safe.
var _mode_tag_box: VBoxContainer
var _mode_tag_rows: Array = []
var _mode_tags_on: bool = false
var _no_effect: bool = false
var _desat: float = 0.0
var _sink_tw: Tween
var _petrified: bool = false
var _petrify_dummy: bool = false
var _petrify_spins: int = 0
var _petrify_creep: float = 0.0:
	set(v):
		_petrify_creep = v
		_apply_petrify_creep_uniform()
		queue_redraw()
var _shatter: AnimatedSprite2D
var _petrify_mat: ShaderMaterial
var _petrify_tw: Tween
var _pip_flash: float = 0.0
var _waiting_entry: bool = false
var _wait_base_y: float = 0.0
## Wastebasket pick: this seat is queued to discard (distinct from CHOICE candidates).
var _waste_selected: bool = false
var _waste_badge: TextureRect
var _waste_unselect: Label


func _await_bound_tween(tw: Tween) -> void:
	await AwaitUtil.bound_tween(self, tw)


func _apply_petrify_creep_uniform() -> void:
	# Shader lives on the icon TextureRect so TEXTURE is the item art, not the panel.
	if _icon != null and _icon.material is ShaderMaterial:
		(_icon.material as ShaderMaterial).set_shader_parameter("creep", _petrify_creep)
	elif material is ShaderMaterial:
		(material as ShaderMaterial).set_shader_parameter("creep", _petrify_creep)


func setup(
	p_uid: int,
	p_id: String,
	number_text: String,
	icon: Texture2D,
	fill: Color,
	rim: Color,
	title: String = "",
	num_col: Color = Color.WHITE,
	p_kind: String = "ATK",
	mark: Texture2D = null
) -> void:
	uid = p_uid
	card_id = p_id
	kind = p_kind
	_fill = fill
	_rim = rim
	_num_col = num_col
	_tier = 1
	_unique = false
	tooltip_text = ""
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(CARD_W, CARD_H)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	clip_contents = false
	texture_filter = TEXTURE_FILTER_NEAREST
	_apply_style(false)
	mouse_entered.connect(_on_in)
	mouse_exited.connect(_on_out)
	gui_input.connect(_on_gui)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 4)
	pad.add_theme_constant_override("margin_right", 4)
	pad.add_theme_constant_override("margin_top", IDLE_PAD_TOP)
	pad.add_theme_constant_override("margin_bottom", 3)
	add_child(pad)
	var col := VBoxContainer.new()
	## Top-align so title sits near the plate edge; face host expands below the sprite.
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	col.add_theme_constant_override("separation", 1)
	pad.add_child(col)
	_col = col
	# Overlays live under `pad` so PanelContainer does not stretch them to the
	# full card (that was the giant G portrait).
	_chrome = Control.new()
	_chrome.name = "Chrome"
	_chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chrome.clip_contents = false
	## Above the title/icon column so hatch / frost / lock overlays actually paint
	## on the plate (pad adds Chrome before `col`; without this z, hatch sits under art).
	_chrome.z_index = 10
	_chrome.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_child(_chrome)

	_rank = Label.new()
	_rank.visible = false
	_rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rank.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rank.max_lines_visible = 2
	_rank.custom_minimum_size = Vector2(CARD_W - 14.0, 0)
	_rank.add_theme_font_size_override("font_size", 12)
	_rank.add_theme_color_override("font_color", Color("c4a574"))
	_rank.add_theme_color_override("font_outline_color", Color("100e0c"))
	_rank.add_theme_constant_override("outline_size", 3)
	_rank.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_title = FitLabelBox.make()
	_title.show_frame = false
	_title.padding = 0
	_title.max_font_size = IDLE_TITLE_FONT_MAX
	_title.min_font_size = IDLE_TITLE_FONT_MIN
	## Resolve `{lucky}` / other name tokens (catalog may store "{lucky} Nickel").
	_title.set_plain(COPY.apply_names(title))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.custom_minimum_size = Vector2(CARD_W - 14.0, IDLE_TITLE_H)
	_title.font_color = Color("f0e6d8")
	_title.set_outline(Color("100e0c"), 3)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_title)
	col.add_child(_rank)

	## Nudge sprite slightly lower without changing sprite size (closes idle gap above face).
	if IDLE_SPRITE_NUDGE > 0:
		var sprite_gap := Control.new()
		sprite_gap.name = "SpriteNudge"
		sprite_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite_gap.custom_minimum_size = Vector2(0, IDLE_SPRITE_NUDGE)
		col.add_child(sprite_gap)

	_icon = TextureRect.new()
	_icon.texture = icon
	_icon.custom_minimum_size = Vector2(IDLE_ICON, IDLE_ICON)
	_icon.texture_filter = TEXTURE_FILTER_NEAREST
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_icon)
	_ensure_cube_corner_pips()

	var num_host := Control.new()
	num_host.custom_minimum_size = Vector2(CARD_W - 14.0, IDLE_FACE_HOST_MIN_H)
	num_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	num_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_host.clip_contents = true
	col.add_child(num_host)
	_num_host = num_host

	_mark = TextureRect.new()
	_mark.texture = mark
	_mark.visible = mark != null and (number_text == "" or (p_kind == "DEFEAT" and number_text.is_valid_int()))
	_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_layout_mark(number_text)
	num_host.add_child(_mark)

	_ghost = Label.new()
	_ghost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ghost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ghost.add_theme_font_size_override("font_size", 26)
	_ghost.add_theme_color_override("font_color", _num_col)
	_ghost.add_theme_color_override("font_outline_color", Color("100e0c"))
	_ghost.add_theme_constant_override("outline_size", 3)
	_ghost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.modulate.a = 0.0
	num_host.add_child(_ghost)

	_num = Label.new()
	_num.text = number_text
	_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_num.add_theme_font_size_override("font_size", 26)
	_num.add_theme_color_override("font_color", _num_col)
	_num.add_theme_color_override("font_outline_color", Color("100e0c"))
	_num.add_theme_constant_override("outline_size", 3)
	_num.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_host.add_child(_num)

	_atk_pip = TextureRect.new()
	_atk_pip.name = "AtkPip"
	_atk_pip.visible = false
	_atk_pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atk_pip.texture_filter = TEXTURE_FILTER_NEAREST
	_atk_pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_atk_pip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://assets/ui/icons/atk_burst_single_s24_2x.png"):
		_atk_pip.texture = load("res://assets/ui/icons/atk_burst_single_s24_2x.png")
	elif ResourceLoader.exists("res://assets/ui/icons/atk_burst_18.png"):
		_atk_pip.texture = load("res://assets/ui/icons/atk_burst_18.png")
	num_host.add_child(_atk_pip)

	## Cube corner pips are parented under `_icon` once the icon exists (see `_ensure_cube_corner_pips`).

	_or = RichTextLabel.new()
	_or.bbcode_enabled = true
	_or.meta_underlined = false
	_or.scroll_active = false
	_or.fit_content = true
	_or.autowrap_mode = TextServer.AUTOWRAP_OFF
	_or.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_or.add_theme_font_size_override("normal_font_size", 22)
	_or.add_theme_font_size_override("bold_font_size", 22)
	_or.add_theme_color_override("default_color", Color("f0e6d8"))
	_or.add_theme_color_override("font_outline_color", Color("100e0c"))
	_or.add_theme_constant_override("outline_size", 3)
	_or.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_or.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_or.visible = false
	num_host.add_child(_or)

	_plus = TextureRect.new()
	_plus.visible = false
	_plus.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_plus.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plus.texture_filter = TEXTURE_FILTER_NEAREST
	_plus.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_plus.offset_left = 4
	_plus.offset_top = -22
	_plus.offset_right = 24
	_plus.offset_bottom = -2
	num_host.add_child(_plus)

	_ban = TextureRect.new()
	_ban.visible = false
	_ban.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ban.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ban.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ban.texture_filter = TEXTURE_FILTER_NEAREST
	_ban.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_ban.offset_left = -24
	_ban.offset_top = -22
	_ban.offset_right = -4
	_ban.offset_bottom = -2
	num_host.add_child(_ban)

	_eq = RichTextLabel.new()
	_eq.bbcode_enabled = true
	_eq.meta_underlined = false
	_eq.fit_content = true
	_eq.scroll_active = false
	_eq.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_eq.add_theme_font_size_override("normal_font_size", 11)
	_eq.add_theme_font_size_override("bold_font_size", 11)
	_eq.add_theme_color_override("default_color", Color("f0e6d8"))
	_eq.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eq.visible = false
	num_host.add_child(_eq)

	_ability = RichTextLabel.new()
	_ability.bbcode_enabled = true
	_ability.meta_underlined = false
	_ability.fit_content = true
	_ability.scroll_active = false
	_ability.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	## Cause 9: showcase Ability starts at the card-rules floor (idle stays smaller via set_showcase).
	_ability.add_theme_font_size_override("normal_font_size", 18)
	_ability.add_theme_font_size_override("bold_font_size", 18)
	_ability.add_theme_color_override("default_color", Color("f0e6d8"))
	_ability.custom_minimum_size = Vector2(196, 0)
	_ability.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ability.visible = false
	_ability.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_ability)
	_used = Label.new()
	_used.text = COPY.text("combat.used", "USED")
	_used.visible = false
	_used.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_used.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_used.add_theme_font_size_override("font_size", 18)
	_used.add_theme_color_override("font_color", Color("f0e6d8"))
	_used.add_theme_color_override("font_outline_color", Color("100e0c"))
	_used.add_theme_constant_override("outline_size", 6)
	_used.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_used.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_host().add_child(_used)
	_face = preload("res://scripts/item_face.gd").new()
	_face.name = "Face"
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.visible = false
	## Explicit mode — do not infer offer from host height (idle host now expands).
	if _face.has_method("set_offer_mode"):
		_face.set_offer_mode(false)
	num_host.add_child(_face)
	set_live(number_text, "", true)
	_sync_hatch()
	_sync_lock_shade()
	_bind_rank_fx()
	set_process(true)


func _overlay_host() -> Control:
	if _chrome != null:
		return _chrome
	return self


func _wants_unplayable_hatch() -> bool:
	## One shared lock language for every unplayable seat: spent, condition locks
	## (Wealth Tax / Scary Mask / …), and real Freeze. Bushido dummy stone is not a lock.
	## Showcase / idle seats you can still click later stay full color.
	if _showcase:
		return false
	if spent:
		return true
	if _condition_unplayable:
		return true
	if _petrified and not _petrify_dummy:
		return true
	return false


func _sync_hatch() -> void:
	# Spider Egg keeps its soft hatch; every other lock uses the shared 8px diagonal.
	var egg: bool = card_id == "spider_egg"
	var on: bool = egg or _wants_unplayable_hatch()
	if not on:
		if _hatch != null:
			_hatch.visible = false
		return
	if _hatch == null:
		# Parent clip_contents clips children. HatchDraw also sets canvas-item clip so
		# its own diagonal lines cannot spill past the plate (Freeze and Wealth Tax share this).
		_hatch = Control.new()
		_hatch.name = "UnplayableHatch"
		_hatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hatch.z_index = 12
		_hatch.clip_contents = true
		_hatch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_overlay_host().add_child(_hatch)
		var drawer := Control.new()
		drawer.name = "HatchDraw"
		drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		drawer.clip_contents = true
		drawer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		drawer.draw.connect(_draw_card_hatch)
		drawer.resized.connect(drawer.queue_redraw)
		_hatch.add_child(drawer)
	_pin_hatch_to_plate()
	_hatch.visible = true
	var drawer_n: Node = _hatch.get_node_or_null("HatchDraw")
	if drawer_n is Control:
		var drawer_c: Control = drawer_n as Control
		## Clip this node's own draw (clip_contents alone does not).
		RenderingServer.canvas_item_set_clip(drawer_c.get_canvas_item(), true)
		drawer_c.queue_redraw()


func _pin_hatch_to_plate() -> void:
	## Hatch must match the overlay host plate — never grow with frost aura / shake leftovers.
	if _hatch == null:
		return
	var host: Control = _overlay_host()
	if host == null:
		return
	if _hatch.get_parent() != host:
		_hatch.reparent(host)
	## Anchors only (no manual size) so opposite-anchor layout does not warn/override.
	_hatch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var drawer_n: Node = _hatch.get_node_or_null("HatchDraw")
	if drawer_n is Control:
		(drawer_n as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _draw_card_hatch() -> void:
	if _hatch == null:
		return
	var drawer: Control = _hatch.get_node_or_null("HatchDraw") as Control
	if drawer == null:
		drawer = _hatch
	## Own-draw clip: diagonal strokes start outside the plate and must not leak.
	RenderingServer.canvas_item_set_clip(drawer.get_canvas_item(), true)
	var w: float = drawer.size.x
	var h: float = drawer.size.y
	if w < 2.0 or h < 2.0:
		return
	var plate := Rect2(Vector2.ZERO, Vector2(w, h))
	if card_id == "spider_egg" and not (_petrified and not _petrify_dummy) and not spent:
		drawer.draw_rect(Rect2(0, 0, w, h * 0.42), Color(1, 1, 1, 0.06))
		drawer.draw_rect(Rect2(0, h * 0.58, w, h * 0.42), Color(0, 0, 0, 0.28))
		var egg_ink := Color(0.92, 0.78, 0.72, 0.18)
		var ex: float = -h
		while ex < w + h:
			_draw_hatch_line_clipped(drawer, Vector2(ex, h), Vector2(ex + h * 0.65, 0.0), egg_ink, 1.0, plate)
			ex += 6.0
		return
	# Same wash language as Used / Unplayable (Freeze + Wealth Tax). Opacity is a
	# touch heavier than the first shared pass so purple / blue plates still read
	# the lock without frost helping.
	var wash_a: float = 0.34
	drawer.draw_rect(plate, Color(COL_UNPLAYABLE.r, COL_UNPLAYABLE.g, COL_UNPLAYABLE.b, wash_a))
	var ink := Color(0.10, 0.08, 0.07, 0.52)
	var x: float = -h
	while x < w + h:
		_draw_hatch_line_clipped(drawer, Vector2(x, h), Vector2(x + h * 0.58, 0.0), ink, 1.5, plate)
		x += 8.0


func _draw_hatch_line_clipped(
	drawer: Control, from: Vector2, to: Vector2, col: Color, width: float, plate: Rect2
) -> void:
	## Keep hatch strokes inside the plate rect (same extent for Freeze and Wealth Tax).
	var clipped: PackedVector2Array = Geometry2D.clip_polyline_with_polygon(
		PackedVector2Array([from, to]),
		PackedVector2Array([
			plate.position,
			plate.position + Vector2(plate.size.x, 0.0),
			plate.position + plate.size,
			plate.position + Vector2(0.0, plate.size.y),
		])
	)
	if clipped.size() >= 2:
		for i in range(clipped.size() - 1):
			drawer.draw_line(clipped[i], clipped[i + 1], col, width)
		return
	## Fallback if clip returns empty for a short on-edge segment: skip (no leak).
	if plate.has_point(from) and plate.has_point(to):
		drawer.draw_line(from, to, col, width)


func _sync_lock_shade() -> void:
	# Hatch covers spent + Freeze + condition locks via `_wants_unplayable_hatch`.
	# Lock shade is spent-only. Live seats stay bright even when they cannot fire
	# this click (Boot, tokens, a pick that is not legal) unless a real lock applies.
	if _selector_veil != null:
		_selector_veil.visible = false
	var locked: bool = (not _showcase) and spent and not _guarding and not (_petrified and not _petrify_dummy)
	_sync_hatch()
	if not locked:
		if _lock_shade != null:
			_lock_shade.visible = false
		return
	if _lock_shade == null:
		_lock_shade = Control.new()
		_lock_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lock_shade.z_index = 11
		_lock_shade.clip_contents = true
		_lock_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_lock_shade.draw.connect(_draw_lock_shade)
		_lock_shade.resized.connect(func() -> void:
			if _lock_shade != null:
				_lock_shade.queue_redraw()
		)
		_overlay_host().add_child(_lock_shade)
	_lock_shade.visible = true
	if _used != null:
		var used_host: Node = _used.get_parent()
		if used_host != null:
			used_host.move_child(_used, used_host.get_child_count() - 1)
	_lock_shade.queue_redraw()


func _draw_lock_shade() -> void:
	if _lock_shade == null:
		return
	var w: float = _lock_shade.size.x
	var h: float = _lock_shade.size.y
	if w < 2.0 or h < 2.0:
		return
	# Soft wash only — diagonal hatch lives on `_hatch` so Petrify shares Unplayable language.
	_lock_shade.draw_rect(Rect2(0, 0, w, h), Color(0.07, 0.05, 0.04, 0.12))


func set_icon(tex: Texture2D) -> void:
	if _icon == null:
		return
	if _sai_busy or _marble_busy:
		return
	_icon.texture = tex


func set_gaze_mark(tex: Texture2D, on: bool) -> void:
	## Entry Gaze eye glyph — centered on the top edge (Phase A).
	_gaze_entry = on and not (_petrified and _petrify_source == "basilisk")
	if not on or tex == null:
		if _gaze_mark:
			_gaze_mark.visible = false
		queue_redraw()
		return
	if _gaze_mark == null:
		_gaze_mark = TextureRect.new()
		_gaze_mark.name = "BasiliskGaze"
		_gaze_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_gaze_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_gaze_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_gaze_mark.texture_filter = TEXTURE_FILTER_NEAREST
		_gaze_mark.z_index = 8
		_gaze_mark.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_gaze_mark.offset_left = -12
		_gaze_mark.offset_top = -6
		_gaze_mark.offset_right = 12
		_gaze_mark.offset_bottom = 18
		_overlay_host().add_child(_gaze_mark)
	_gaze_mark.texture = tex
	_gaze_mark.visible = _gaze_entry
	queue_redraw()


func set_gaze_warn(on: bool) -> void:
	_gaze_warn = on
	if on:
		set_aura_role(AURA_WARN)
		_set_warn_chip("Will be Frozen.")
	else:
		_clear_warn_chip_if("Will be Frozen.")
		if _aura_role == AURA_WARN and not _decay_warn and not _junkie_warn:
			# Caller re-applies READY/CHOICE/off after clearing.
			pass
	queue_redraw()


func set_crystal_shard_hint(on: bool) -> void:
	## Crystal Warden aura: Frozen seats can be clicked into Medium Shards.
	_crystal_shard_hint = on
	if on:
		set_aura_role(AURA_WARN)
		_set_warn_chip("Click → Medium Shard")
	else:
		_clear_warn_chip_if("Click → Medium Shard")
		if _aura_role == AURA_WARN and not _gaze_warn and not _decay_warn and not _junkie_warn:
			pass
	queue_redraw()


func set_decay_link(on: bool, chain_side: int = -1) -> void:
	## LINK pair idle: thin violet ring + TL pip + chain toward partner.
	## chain_side: -1 left edge, +1 right edge, 0 no chain glyph.
	_decay_link = on
	if on:
		_decay_solo = false
		_decay_chain_side = chain_side if chain_side != 0 else -1
	else:
		_decay_chain_side = 0
	_ensure_decay_pip()
	_ensure_decay_chain()
	_sync_decay_markers()
	_apply_style(_hot)
	queue_redraw()


func set_decay_solo(on: bool) -> void:
	## Solo Decay mark: TL pip + thin violet rim only — never a purple wash.
	_decay_solo = on
	if on:
		_decay_link = false
		_decay_chain_side = 0
	_ensure_decay_pip()
	_ensure_decay_chain()
	_sync_decay_markers()
	_apply_style(_hot)
	queue_redraw()


func set_decay_warn(on: bool) -> void:
	_decay_warn = on
	if on:
		_decay_spread_t = 0.0
		set_aura_role(AURA_WARN)
		_set_warn_chip("Will be discarded.")
	else:
		_decay_spread_t = 0.0
		_clear_warn_chip_if("Will be discarded.")
	_sync_decay_markers()
	queue_redraw()


func set_bag_stamp(tex: Texture2D, offsets: Variant = null) -> void:
	if tex == null:
		if _bag_stamp:
			_bag_stamp.visible = false
		if _bounty_check:
			_bounty_check.visible = false
		return
	if _bag_stamp == null:
		_bag_stamp = TextureRect.new()
		_bag_stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bag_stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_bag_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bag_stamp.texture_filter = TEXTURE_FILTER_NEAREST
		_bag_stamp.set_anchors_preset(Control.PRESET_FULL_RECT)
		if _icon:
			_icon.clip_contents = true
			_icon.add_child(_bag_stamp)
		else:
			_overlay_host().add_child(_bag_stamp)
	## Default Bag/Marble window; Bounty passes Pixel's poster offsets (15, 18, -15, -11).
	var left: float = 10.0
	var top: float = 8.0
	var right: float = -10.0
	var bottom: float = -12.0
	if typeof(offsets) == TYPE_VECTOR4:
		var o: Vector4 = offsets
		left = o.x
		top = o.y
		right = o.z
		bottom = o.w
	_bag_stamp.offset_left = left
	_bag_stamp.offset_top = top
	_bag_stamp.offset_right = right
	_bag_stamp.offset_bottom = bottom
	_bag_stamp.texture = tex
	_bag_stamp.visible = true


func set_bounty_check(tex: Texture2D) -> void:
	## Completed-Bounty check overlay drawn above the monster stamp.
	if tex == null:
		if _bounty_check:
			_bounty_check.visible = false
		return
	if _bounty_check == null:
		_bounty_check = TextureRect.new()
		_bounty_check.name = "BountyCheck"
		_bounty_check.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bounty_check.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_bounty_check.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bounty_check.texture_filter = TEXTURE_FILTER_NEAREST
		_bounty_check.z_index = 12
		_bounty_check.set_anchors_preset(Control.PRESET_FULL_RECT)
		_bounty_check.offset_left = 0
		_bounty_check.offset_top = 0
		_bounty_check.offset_right = 0
		_bounty_check.offset_bottom = 0
		if _icon:
			_icon.clip_contents = true
			_icon.add_child(_bounty_check)
		else:
			_overlay_host().add_child(_bounty_check)
	_bounty_check.texture = tex
	_bounty_check.visible = true


func set_source_stamp(source: String) -> void:
	## Keep the source id for rims / shatter. Do not draw the letter G/B stamps —
	## Petrify reads as Unplayable hatch + stone, not a giant monogram.
	_petrify_source = source
	if _source_stamp:
		_source_stamp.visible = false
	if _duration_band:
		_duration_band.visible = false
	if source == "basilisk" and _gaze_mark != null:
		_gaze_mark.visible = false
		_gaze_entry = false
	queue_redraw()


func _ensure_source_stamp() -> void:
	if _source_stamp != null:
		return
	_source_stamp = TextureRect.new()
	_source_stamp.name = "SourceStamp"
	_source_stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_source_stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_source_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_source_stamp.texture_filter = TEXTURE_FILTER_NEAREST
	_source_stamp.z_index = 10
	_source_stamp.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_source_stamp.offset_left = -36
	_source_stamp.offset_top = -36
	_source_stamp.offset_right = -2
	_source_stamp.offset_bottom = -2
	_overlay_host().add_child(_source_stamp)


func _ensure_duration_band() -> void:
	if _duration_band != null:
		return
	_duration_band = TextureRect.new()
	_duration_band.name = "DurationBand"
	_duration_band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_duration_band.stretch_mode = TextureRect.STRETCH_SCALE
	_duration_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_duration_band.texture_filter = TEXTURE_FILTER_NEAREST
	_duration_band.z_index = 7
	_duration_band.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_duration_band.offset_left = 4
	_duration_band.offset_top = 2
	_duration_band.offset_right = -4
	_duration_band.offset_bottom = 10
	_duration_band.visible = false
	_overlay_host().add_child(_duration_band)


func _ensure_decay_overlay() -> void:
	## PanelContainer stretches direct TextureRect children to fill the card.
	## Host pip/chain on a plain Control so anchors/size stick (tiny TL diamond + edge chain).
	if _decay_overlay != null:
		return
	_decay_overlay = Control.new()
	_decay_overlay.name = "DecayOverlay"
	_decay_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_decay_overlay.clip_contents = false
	_decay_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_decay_overlay.z_index = 8
	add_child(_decay_overlay)
	if not resized.is_connected(_place_decay_chain):
		resized.connect(_place_decay_chain)


func _ensure_decay_pip() -> void:
	if _decay_pip != null:
		return
	_ensure_decay_overlay()
	_decay_pip = TextureRect.new()
	_decay_pip.name = "DecayPip"
	_decay_pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_decay_pip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_decay_pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_decay_pip.texture_filter = TEXTURE_FILTER_NEAREST
	_decay_pip.z_index = 9
	_decay_pip.custom_minimum_size = Vector2(12, 12)
	_decay_pip.modulate = Color(1, 1, 1, 0.9)
	_decay_pip.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_decay_pip.offset_left = 2
	_decay_pip.offset_top = 2
	_decay_pip.offset_right = 14
	_decay_pip.offset_bottom = 14
	if ResourceLoader.exists("res://assets/ui/aura/decay_pip.png"):
		_decay_pip.texture = load("res://assets/ui/aura/decay_pip.png") as Texture2D
	_decay_pip.visible = false
	_decay_overlay.add_child(_decay_pip)


func _ensure_decay_chain() -> void:
	if _decay_chain != null:
		return
	_ensure_decay_overlay()
	_decay_chain = TextureRect.new()
	_decay_chain.name = "DecayChain"
	_decay_chain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_decay_chain.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_decay_chain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_decay_chain.texture_filter = TEXTURE_FILTER_NEAREST
	_decay_chain.z_index = 8
	_decay_chain.custom_minimum_size = Vector2(24, 12)
	if ResourceLoader.exists("res://assets/ui/aura/decay_chain.png"):
		_decay_chain.texture = load("res://assets/ui/aura/decay_chain.png") as Texture2D
	_decay_chain.visible = false
	_decay_overlay.add_child(_decay_chain)


func _decay_marked_look() -> bool:
	return (_decay_link or _decay_solo) and not spent


func _decay_spread_frame() -> int:
	if not _decay_warn:
		return 0
	var t: float = clampf(_decay_spread_t / DECAY_SPREAD_SEC, 0.0, 1.0)
	return clampi(int(round(t * float(DECAY_SPREAD_FRAMES - 1))), 0, DECAY_SPREAD_FRAMES - 1)


func _draw_readable_frost() -> void:
	## Plate fill is already painted. Children (name, art, stats) draw after this.
	if not _petrified or _petrify_dummy:
		return
	var a: float = clampf(_petrify_creep, 0.0, 1.0)
	if a <= 0.001:
		return
	draw_texture_rect(FROZEN_READABLE_FRAME, Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, a))


func _draw_decay_rot() -> void:
	## Drawn in _draw so the rot sits over the plate fill and under the name, art and stats.
	var on: bool = _decay_marked_look() or (_decay_warn and not spent)
	if not on:
		return
	var tex: Texture2D = DECAY_ROT_REST
	var src := Rect2(0, 0, 172, 148)
	if _decay_warn and _decay_spread_frame() > 0:
		var fi: int = _decay_spread_frame()
		tex = DECAY_ROT_SPREAD
		src = Rect2(float(fi * 172), 0.0, 172.0, 148.0)
	draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), src)


func _sync_decay_rot() -> void:
	queue_redraw()


func _sync_decay_markers() -> void:
	## Pip and chain are retired. Resting Decay is the same full rot on every marked item.
	if _decay_pip != null:
		_decay_pip.visible = false
	if _decay_chain != null:
		_decay_chain.visible = false
	_sync_decay_rot()


func _place_decay_chain() -> void:
	## 24×12 link glyph, mid-edge toward partner — half off the plate, not over icon center.
	if _decay_chain == null:
		return
	var w: float = 24.0
	var h: float = 12.0
	var sx: float = size.x if size.x > 1.0 else CARD_W
	var sy: float = size.y if size.y > 1.0 else CARD_H
	var cy: float = sy * 0.5
	_decay_chain.size = Vector2(w, h)
	if _decay_chain_side >= 1:
		_decay_chain.position = Vector2(sx - w * 0.5, cy - h * 0.5)
	else:
		_decay_chain.position = Vector2(-w * 0.5, cy - h * 0.5)


func _set_warn_chip(text: String) -> void:
	if _warn_chip == null:
		_warn_chip = Label.new()
		_warn_chip.name = "WarnChip"
		_warn_chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_warn_chip.add_theme_font_size_override("font_size", 10)
		_warn_chip.add_theme_color_override("font_color", Color("f0e6d8"))
		_warn_chip.add_theme_color_override("font_outline_color", Color("100e0c"))
		_warn_chip.add_theme_constant_override("outline_size", 3)
		_warn_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_warn_chip.z_index = 12
		_warn_chip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_warn_chip.offset_top = -18
		_warn_chip.offset_bottom = -2
		_overlay_host().add_child(_warn_chip)
	_warn_chip.text = text
	_warn_chip.visible = text != ""


func _clear_warn_chip_if(text: String) -> void:
	if _warn_chip != null and _warn_chip.text == text:
		_warn_chip.visible = false
		_warn_chip.text = ""


func set_token_chip(on: bool) -> void:
	if _token_chip == null:
		_token_chip = TextureRect.new()
		_token_chip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_token_chip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_token_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_token_chip.texture_filter = TEXTURE_FILTER_NEAREST
		_token_chip.custom_minimum_size = Vector2(22, 22)
		_token_chip.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_token_chip.offset_left = 3
		_token_chip.offset_top = 3
		_token_chip.offset_right = 25
		_token_chip.offset_bottom = 25
		_token_chip.z_index = 9
		_overlay_host().add_child(_token_chip)
		var chip: Texture2D = load("res://assets/ui/keyword/kw_chip_halo_9.png") as Texture2D
		if chip == null:
			chip = load("res://assets/ui/keyword/kw_curse.png") as Texture2D
		_token_chip.texture = chip
	_token_chip.visible = on


func set_echo_mark(tex: Texture2D) -> void:
	if _echo_mark == null:
		_echo_mark = TextureRect.new()
		_echo_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_echo_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_echo_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_echo_mark.texture_filter = TEXTURE_FILTER_NEAREST
		_echo_mark.custom_minimum_size = Vector2(32, 32)
		_echo_mark.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_echo_mark.offset_left = -36
		_echo_mark.offset_top = 4
		_echo_mark.offset_right = -4
		_echo_mark.offset_bottom = 36
		_overlay_host().add_child(_echo_mark)
	_echo_mark.texture = tex
	_echo_mark.visible = tex != null
	_echo_mark.modulate = Color(1, 1, 1, 0.42)


func set_infinite_mark(tex: Texture2D) -> void:
	## Top-left Infinite glyph (mirrors Echo's top-right stamp).
	if _infinite_mark == null:
		_infinite_mark = TextureRect.new()
		_infinite_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_infinite_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_infinite_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_infinite_mark.texture_filter = TEXTURE_FILTER_NEAREST
		_infinite_mark.custom_minimum_size = Vector2(28, 28)
		_infinite_mark.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_infinite_mark.offset_left = 4
		_infinite_mark.offset_top = 4
		_infinite_mark.offset_right = 32
		_infinite_mark.offset_bottom = 32
		_infinite_mark.z_index = 10
		_overlay_host().add_child(_infinite_mark)
	_infinite_mark.texture = tex
	_infinite_mark.visible = tex != null
	_infinite_mark.modulate = Color(1.0, 0.85, 0.35, 0.92)


func set_ouroboros_warn(on: bool) -> void:
	## 9-item dark pulse on Ouroboros Band — next gain fills the hand and Discards it.
	if _ouroboros_warn == on:
		return
	_ouroboros_warn = on
	if _ouroboros_warn_pulse != null and is_instance_valid(_ouroboros_warn_pulse):
		_ouroboros_warn_pulse.kill()
		_ouroboros_warn_pulse = null
	if not on:
		modulate = Color.WHITE
		return
	_ouroboros_warn_pulse = create_tween()
	_ouroboros_warn_pulse.set_loops()
	_ouroboros_warn_pulse.tween_property(self, "modulate", Color(0.42, 0.28, 0.28, 1.0), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_ouroboros_warn_pulse.tween_property(self, "modulate", Color(0.72, 0.48, 0.42, 1.0), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func set_num_color(c: Color) -> void:
	_num_col = c
	if _num:
		_num.add_theme_color_override("font_color", c)
	if _ghost:
		_ghost.add_theme_color_override("font_color", c)


func set_petrified(on: bool, dummy: bool = false, spins_left: int = 0, animate: bool = true, source: String = "") -> void:
	_ensure_stone()
	_ensure_petrify_shader()
	if _petrify_tw != null and is_instance_valid(_petrify_tw):
		_petrify_tw.kill()
		_petrify_tw = null
	_petrified = on
	_petrify_dummy = dummy
	_petrify_spins = maxi(0, spins_left)
	if not on:
		_show_stone_overlay(false)
		_show_frost_frame(false)
		if _icon != null:
			_icon.material = null
			_icon.modulate = Color.WHITE
		_petrify_creep = 0.0
		modulate = Color.WHITE
		_sync_petrify_content()
		set_source_stamp("")
		_apply_stone_tint(Vector3(1.0, 1.0, 1.0))
		if _shimmer_mat != null:
			material = _shimmer_mat
		_sync_lock_shade()
		_apply_style(_hot)
		queue_redraw()
		return
	if dummy:
		# Bushido dummy overlay — static stone, no creep/shatter (not Freeze).
		material = null
		if _icon != null:
			_icon.material = null
		_apply_stone_tint(Vector3(1.0, 1.0, 1.0))
		_show_stone_overlay(true)
		_show_frost_frame(false)
		if _stone != null:
			_stone.modulate = Color(0.82, 0.78, 0.70, 0.42)
		modulate = Color.WHITE
		_petrify_creep = 1.0
		set_source_stamp("")
		_sync_lock_shade()
		_apply_style(_hot)
		queue_redraw()
		return
	# Real Freeze, option D: smaller frost behind the item. Name, art, stats, and rarity stay readable.
	material = null
	var src: String = source
	if src == "":
		src = _petrify_source if _petrify_source != "" else "gargoyle"
	set_source_stamp(src)
	set_aura_role(AURA_OFF)
	if _icon != null:
		_icon.material = null
		_icon.modulate = Color.WHITE
	modulate = Color.WHITE
	_show_stone_overlay(false)
	_show_frost_frame(false)
	if animate and _petrify_creep < 0.99:
		# Crack stamp-in 0.2s + 2px shake, cool to ice, frost shimmer.
		_petrify_creep = 0.0
		if not JUICE.reduce_motion_on(self):
			var base := position
			var sh := create_tween()
			sh.tween_property(self, "position", base + Vector2(2, 0), 0.03)
			sh.tween_property(self, "position", base + Vector2(-2, 0), 0.03)
			sh.tween_property(self, "position", base + Vector2(1, 0), 0.03)
			sh.tween_property(self, "position", base, 0.04)
		_petrify_tw = create_tween()
		_petrify_tw.set_trans(Tween.TRANS_SINE)
		_petrify_tw.set_ease(Tween.EASE_IN_OUT)
		_petrify_tw.tween_property(self, "_petrify_creep", 1.0, 0.20)
		_petrify_tw.parallel().tween_property(self, "modulate", Color(0.62, 0.82, 0.96, 1.0), 0.20)
		await _await_bound_tween(_petrify_tw)
		_petrify_tw = null
		# Frost shimmer sweep (brief bright edge).
		if not JUICE.reduce_motion_on(self):
			var frost := create_tween()
			frost.tween_property(self, "modulate", Color(0.85, 0.92, 1.0, 1.0), 0.08)
			frost.tween_property(self, "modulate", Color.WHITE, 0.14)
	_petrify_creep = 1.0
	_show_stone_overlay(false)
	_show_frost_frame(false)
	_sync_petrify_content()
	_sync_lock_shade()
	_apply_style(_hot)
	queue_redraw()
	# spins_left tick = small crack pulse (when already Frozen and spins change).
	if on and spins_left > 0 and animate:
		_petrify_spin_pulse()


func _petrify_spin_pulse() -> void:
	if JUICE.reduce_motion_on(self):
		return
	pivot_offset = size * 0.5
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.04, 1.04), 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", _rest_scale if _rest_scale != Vector2.ZERO else Vector2.ONE, 0.10)


func petrify_tick(spins_left: int, play_sound: bool = true) -> void:
	_petrify_spins = maxi(0, spins_left)
	_pip_flash = 1.0
	queue_redraw()
	var tw := create_tween()
	tw.tween_property(self, "_pip_flash", 0.0, 0.10)
	# Three shard particles at the cracked pip.
	for i in 3:
		var spark := ColorRect.new()
		spark.color = Color("7ec8e8")
		spark.size = Vector2(3, 3)
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spark.position = Vector2(size.x - 18.0 + float(i) * 2.0, 6.0 + float(i))
		add_child(spark)
		var st := create_tween()
		st.tween_property(spark, "position", spark.position + Vector2(randf_range(-8, 8), 14.0), 0.12)
		st.parallel().tween_property(spark, "modulate:a", 0.0, 0.12)
		st.finished.connect(spark.queue_free, CONNECT_ONE_SHOT)
	await _await_bound_tween(tw)
	if _petrify_spins <= 0 and _petrified and not _petrify_dummy:
		await petrify_shatter(play_sound)


func petrify_shatter(play_sound: bool = true) -> void:
	## Thaw: ice crack frames + thaw SFX. Alias kept for save/undo callers.
	if _petrify_dummy:
		return
	if play_sound:
		_play_thaw_sfx()
	_ensure_shatter()
	_show_stone_overlay(false)
	_show_frost_frame(false)
	if _icon != null:
		_icon.material = null
	set_source_stamp("")
	_shatter.visible = true
	_shatter.position = size * 0.5
	if _shatter.sprite_frames != null and _shatter.sprite_frames.get_frame_count("shatter") > 0:
		_shatter.play("shatter")
	var fall := create_tween()
	fall.tween_property(_shatter, "position", _shatter.position + Vector2(0, 40), 0.25)
	fall.parallel().tween_property(_shatter, "modulate:a", 0.0, 0.25)
	var fade := create_tween()
	fade.tween_property(self, "modulate", Color.WHITE, 0.15)
	if _icon != null:
		fade.parallel().tween_property(_icon, "modulate", Color.WHITE, 0.15)
	# Brief READY flash on free (Direction A Phase D).
	set_aura_role(AURA_READY)
	await _await_bound_tween(fall)
	_shatter.visible = false
	_shatter.modulate.a = 1.0
	_petrified = false
	_petrify_spins = 0
	_petrify_creep = 0.0
	_sync_petrify_content()
	if _shimmer_mat != null:
		material = _shimmer_mat
	set_aura_role(AURA_OFF)
	_sync_lock_shade()
	_apply_style(_hot)
	queue_redraw()


func freeze_thaw() -> void:
	await petrify_shatter()


func _play_thaw_sfx() -> void:
	if not is_inside_tree():
		return
	var main: Node = get_tree().root.get_node_or_null("Main")
	if main == null:
		return
	var sfx = main.get("sfx")
	if sfx != null and sfx.has_method("play_event"):
		sfx.play_event(&"status.thaw")


func _draw_solid_ring(col: Color, width: float, pulse: float) -> void:
	var pad: float = 4.0 + pulse * 3.0
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.bg_color = Color(0, 0, 0, 0)
	ring.border_color = Color(col.r, col.g, col.b, 0.82 + pulse * 0.18)
	ring.set_border_width_all(int(round(width)))
	ring.set_corner_radius_all(10 if _showcase else 8)
	ring.shadow_color = Color(col.r, col.g, col.b, 0.35 + pulse * 0.30)
	ring.shadow_size = 6 + int(pulse * 10.0)
	ring.shadow_offset = Vector2.ZERO
	ring.draw(get_canvas_item(), Rect2(Vector2(-pad, -pad), size + Vector2(pad, pad) * 2.0))


func _draw_link_ring(col: Color) -> void:
	## LINK / Decay — thin violet ring (~2px), CHOICE weight, no READY glow shadow.
	var pad: float = 3.0
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.bg_color = Color(0, 0, 0, 0)
	ring.border_color = Color(col.r, col.g, col.b, 0.92)
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(10 if _showcase else 8)
	ring.shadow_size = 0
	ring.shadow_color = Color(0, 0, 0, 0)
	ring.draw(get_canvas_item(), Rect2(Vector2(-pad, -pad), size + Vector2(pad, pad) * 2.0))


func _draw_double_ring(col: Color) -> void:
	var pad_outer: float = 5.0
	var outer := StyleBoxFlat.new()
	outer.draw_center = false
	outer.bg_color = Color(0, 0, 0, 0)
	outer.border_color = Color(col.r, col.g, col.b, 0.92)
	outer.set_border_width_all(2)
	outer.set_corner_radius_all(10 if _showcase else 8)
	outer.shadow_size = 0
	outer.draw(get_canvas_item(), Rect2(Vector2(-pad_outer, -pad_outer), size + Vector2(pad_outer, pad_outer) * 2.0))
	var pad_inner: float = 1.0
	var inner := StyleBoxFlat.new()
	inner.draw_center = false
	inner.bg_color = Color(0, 0, 0, 0)
	inner.border_color = Color(col.r, col.g, col.b, 0.75)
	inner.set_border_width_all(1)
	inner.set_corner_radius_all(8 if _showcase else 6)
	inner.shadow_size = 0
	inner.draw(get_canvas_item(), Rect2(Vector2(-pad_inner, -pad_inner), size + Vector2(pad_inner, pad_inner) * 2.0))


func _draw_dashed_ring(col: Color, width: float, _pulse: float) -> void:
	## Static dashed WARNING / Basilisk scale rim — no pulse.
	var pad: float = 4.0
	var rect := Rect2(Vector2(-pad, -pad), size + Vector2(pad, pad) * 2.0)
	var dash: float = 7.0
	var gap: float = 5.0
	var pts: PackedVector2Array = PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
		rect.position,
	])
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var length: float = a.distance_to(b)
		if length < 1.0:
			continue
		var dir: Vector2 = (b - a) / length
		var t: float = 0.0
		var draw_on: bool = true
		while t < length:
			var seg: float = minf(dash if draw_on else gap, length - t)
			if draw_on:
				draw_line(a + dir * t, a + dir * (t + seg), col, width)
			t += seg
			draw_on = not draw_on


## Slice 7 spend-vs-save: tiny warm wax seal + soft edge shimmer. Not the keyword blink.
func _draw_will_save_glint() -> void:
	if spent or (not _will_save_glint and not _will_keep_shimmer):
		return
	var pulse: float = 0.55 + 0.45 * absf(sin(_glow_t * TAU / 2.4))
	if JUICE_UI.reduce_motion_enabled(self):
		pulse = 0.7
	if _will_keep_shimmer:
		var edge := Color(1.0, 0.92, 0.72, 0.18 + 0.16 * pulse)
		draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), edge, false, 1.5)
	if _will_save_glint and _will_glint_tex != null:
		var side: float = 18.0
		var at := Vector2(size.x - side - 3.0, size.y - side - 3.0)
		var col := Color(1.0, 0.86, 0.55, 0.35 + 0.30 * pulse)
		draw_texture_rect(_will_glint_tex, Rect2(at, Vector2(side, side)), false, col)


func _ensure_stone() -> void:
	if _stone != null:
		return
	_stone = ColorRect.new()
	_stone.name = "FreezeIce"
	_stone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stone.z_index = 6
	_stone.color = Color.WHITE
	_stone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh: Shader = load("res://shaders/freeze_overlay.gdshader") as Shader
	if sh == null:
		sh = load("res://shaders/petrify_overlay.gdshader") as Shader
	if sh != null:
		var mat := ShaderMaterial.new()
		mat.shader = sh
		var stone_tex: Texture2D = load("res://assets/dungeon/ui/freeze_ice_overlay.png") as Texture2D
		if stone_tex == null:
			stone_tex = load("res://assets/dungeon/ui/petrify_stone.png") as Texture2D
		if stone_tex != null:
			mat.set_shader_parameter("stone_tex", stone_tex)
		mat.set_shader_parameter("amount", 0.52)
		mat.set_shader_parameter("stone_tint", Vector3(0.70, 1.00, 1.45))
		_stone.material = mat
	_stone.visible = false
	_overlay_host().add_child(_stone)


func _ensure_frost_frame() -> void:
	if _frost_frame != null:
		return
	_frost_frame = TextureRect.new()
	_frost_frame.name = "FrozenCardFrame"
	_frost_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frost_frame.z_index = 8
	_frost_frame.texture_filter = TEXTURE_FILTER_NEAREST
	_frost_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frost_frame.stretch_mode = TextureRect.STRETCH_SCALE
	_frost_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tex: Texture2D = load("res://assets/dungeon/ui/frozen_card_frame_172x148.png") as Texture2D
	if tex != null:
		_frost_frame.texture = tex
	_frost_frame.visible = false
	_overlay_host().add_child(_frost_frame)


func _show_frost_frame(on: bool) -> void:
	_ensure_frost_frame()
	if _frost_frame == null:
		return
	var host: Control = _overlay_host()
	if host != null and _frost_frame.get_parent() != host:
		_frost_frame.reparent(host)
		_frost_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frost_frame.visible = on and not _petrify_dummy


func _sync_petrify_content() -> void:
	## Frozen items keep their normal colors so the name, art, and stats stay readable.
	var tint := Color.WHITE
	if _face != null:
		_face.modulate = tint
	if _title != null:
		_title.modulate = tint
	if _choice_badge != null:
		_choice_badge.modulate = tint
	if _num != null:
		_num.modulate = tint
	if _or != null:
		_or.modulate = tint


func _apply_stone_tint(tint: Vector3) -> void:
	if _petrify_mat != null:
		_petrify_mat.set_shader_parameter("stone_tint", tint)
	if _stone != null:
		var mat: ShaderMaterial = _stone.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("stone_tint", tint)


func _show_stone_overlay(on: bool) -> void:
	_ensure_stone()
	if _stone == null:
		return
	var host: Control = _overlay_host()
	if host != null and _stone.get_parent() != host:
		_stone.reparent(host)
		_stone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stone.visible = on
	var mat: ShaderMaterial = _stone.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("amount", 0.28 if _petrify_dummy else 0.52)
	_stone.modulate = Color.WHITE if on else Color(1, 1, 1, 0)


func _ensure_petrify_shader() -> void:
	if _petrify_mat != null:
		return
	var sh: Shader = load("res://shaders/freeze.gdshader") as Shader
	if sh == null:
		sh = load("res://shaders/petrify.gdshader") as Shader
	if sh == null:
		return
	_petrify_mat = ShaderMaterial.new()
	_petrify_mat.shader = sh
	var stone: Texture2D = load("res://assets/dungeon/ui/freeze_ice_overlay.png") as Texture2D
	if stone == null:
		stone = load("res://assets/dungeon/ui/petrify_stone.png") as Texture2D
	if stone != null:
		_petrify_mat.set_shader_parameter("stone_tex", stone)
	_petrify_mat.set_shader_parameter("creep", 0.0)
	_petrify_mat.set_shader_parameter("mix_amt", 1.0)
	_petrify_mat.set_shader_parameter("stone_tint", Vector3(0.70, 1.00, 1.45))


func _ensure_shatter() -> void:
	if _shatter != null:
		return
	_shatter = AnimatedSprite2D.new()
	_shatter.name = "ThawFx"
	_shatter.centered = true
	_shatter.scale = Vector2(4, 4)
	_shatter.texture_filter = TEXTURE_FILTER_NEAREST
	_shatter.visible = false
	var frames := SpriteFrames.new()
	frames.add_animation("shatter")
	frames.set_animation_speed("shatter", 20.0)
	frames.set_animation_loop("shatter", false)
	for i in 5:
		var p := "res://assets/ui/anim/freeze_thaw_f%s.png" % i
		if not ResourceLoader.exists(p):
			p = "res://assets/ui/anim/petrify_shatter_f%s.png" % i
		if ResourceLoader.exists(p):
			frames.add_frame("shatter", load(p) as Texture2D)
	_shatter.sprite_frames = frames
	add_child(_shatter)


func set_title(text: String) -> void:
	if _title == null:
		return
	_title.text = COPY.apply_names(text)


func set_ability_bb(bb: String) -> void:
	if _ability == null:
		return
	var raw: String = COPY.apply_names(bb.strip_edges())
	_ability.text = "[center]%s[/center]" % raw
	_ability.visible = _showcase and raw != ""
	## Showcase already prints the full Ability. Never also show the Shift equation.
	if _showcase and _ability.visible and _formula_on:
		show_formula(false)
	_fit_showcase_height()


func is_showcase() -> bool:
	return _showcase


## True when this plate already shows the draft Ability line (icons + words).
func has_showcase_ability() -> bool:
	if not _showcase or _ability == null or not _ability.visible:
		return false
	var raw: String = _ability.text.strip_edges()
	return raw != "" and raw != "[center][/center]"


func set_steal_cursor(tex: Texture2D) -> void:
	_steal_tex = tex


func drop_steal_cursor() -> void:
	if _steal_tex != null:
		Input.set_custom_mouse_cursor(null)


func set_pass_swipe(on: bool) -> void:
	_pass_swipe = on


## Frozen picture for a loot-pick flight. No hover lift, inspect, or clicks.
func lock_flight_look() -> void:
	_hot = false
	_holding = false
	if _lift != null:
		_lift.kill()
		_lift = null
	scale = Vector2.ONE
	_apply_style(false)
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	if _steal_tex != null:
		Input.set_custom_mouse_cursor(null)
	if mouse_entered.is_connected(_on_in):
		mouse_entered.disconnect(_on_in)
	if mouse_exited.is_connected(_on_out):
		mouse_exited.disconnect(_on_out)
	if gui_input.is_connected(_on_gui):
		gui_input.disconnect(_on_gui)
	_ignore_mouse_tree(self)


func _ignore_mouse_tree(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignore_mouse_tree(c)


func set_relic_slab(on: bool) -> void:
	## Pick-2 / soup only. Turns on compact floating slab anatomy (see set_showcase).
	_relic_slab = on
	set_showcase(on)


func is_relic_slab() -> bool:
	return _relic_slab and _showcase


func set_showcase(on: bool) -> void:
	_showcase = on
	if not on:
		_relic_slab = false
	if _rank_pips != null:
		_sync_rank_pips()
	_pass_swipe = on
	var slab: bool = on and _relic_slab
	var plate_w: float = RELIC_W if slab else SHOW_W
	var plate_h: float = RELIC_H if slab else SHOW_H
	var body_w: float = RELIC_BODY_W if slab else 196.0
	custom_minimum_size = Vector2(plate_w, plate_h) if on else Vector2(CARD_W, CARD_H)
	## Relic slabs never wear the hotbar "new" star — it floated outside the outer frame.
	if slab:
		set_new_star(false)
	_ensure_relic_chrome(slab)
	if _title:
		_title.max_font_size = 20 if slab else (22 if on else IDLE_TITLE_FONT_MAX)
		_title.min_font_size = 12 if on else IDLE_TITLE_FONT_MIN
		_title.custom_minimum_size = Vector2(
			body_w if on else CARD_W - 14.0,
			RELIC_TITLE_H if slab else (48.0 if on else IDLE_TITLE_H)
		)
		_title.max_lines = 2
		## Key item titles on relic slabs use Crimson Pro Bold; hotbar / classic stay theme Nunito.
		if _title.has_method("set_card_title_face"):
			_title.set_card_title_face(slab, 20 if slab else 22)
		else:
			_title.fit()
	## Hide the idle-only sprite nudge in showcase; restore it when back to hotbar.
	if _col != null:
		var nudge_n: Node = _col.get_node_or_null("SpriteNudge")
		if nudge_n != null and nudge_n is Control:
			(nudge_n as Control).visible = not on
			(nudge_n as Control).custom_minimum_size = Vector2.ZERO if on else Vector2(0, IDLE_SPRITE_NUDGE)
	if _rank:
		_rank.visible = false
		_rank.add_theme_font_size_override("font_size", 15 if on else 12)
		_rank.custom_minimum_size = Vector2(body_w if on else CARD_W - 14.0, 0)
	if _rarity_ribbon != null:
		_rarity_ribbon.visible = slab
		_rarity_ribbon.custom_minimum_size = Vector2(0, RELIC_RIBBON_H) if slab else Vector2.ZERO
	if _pick_btn != null:
		_pick_btn.visible = slab
		_pick_btn.custom_minimum_size = Vector2(body_w, RELIC_PICK_H) if slab else Vector2.ZERO
	if _relic_spacer != null:
		_relic_spacer.visible = slab
	if _art_frame != null:
		_art_frame.visible = slab
	if _icon:
		## Slab art sits centred in its own framed plate, not stretched across the card.
		_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if slab else Control.SIZE_FILL
		_icon.custom_minimum_size = (
			Vector2(RELIC_ICON, RELIC_ICON) if slab
			else (Vector2(128, 128) if on else _idle_icon_size())
		)
	if _num_host:
		_num_host.custom_minimum_size = (
			Vector2(body_w, RELIC_FACE_H) if slab
			else (Vector2(196, 58) if on else Vector2(CARD_W - 14.0, IDLE_FACE_HOST_MIN_H))
		)
		_num_host.size_flags_vertical = Control.SIZE_SHRINK_CENTER if on else Control.SIZE_EXPAND_FILL
	if _col != null:
		## Slabs stack from the top so the spacer can pin Pick to the bottom edge.
		_col.alignment = BoxContainer.ALIGNMENT_CENTER if (on and not slab) else BoxContainer.ALIGNMENT_BEGIN
		_col.add_theme_constant_override("separation", 4 if slab else 1)
		if slab:
			## Relic anatomy: ribbon → title → framed art → hotbar icons → rules → Pick.
			_order_relic_slab_col()
		elif on:
			_order_classic_showcase_col()
	if _face != null and _face.has_method("set_offer_mode"):
		## Relic slabs use the exact hotbar compact icon row (not offer 48px).
		_face.set_offer_mode(on and not slab)
		## Rebuild so hotbar 43px vs offer 48px sticks after a mode flip.
		if not _glyph_rows.is_empty() and _face.has_method("set_rows"):
			_face.set_rows(_glyph_rows)
	if _num:
		_num.add_theme_font_size_override("font_size", 48 if on else 32)
	if _ghost:
		_ghost.add_theme_font_size_override("font_size", 48 if on else 32)
	if _eq:
		_eq.add_theme_font_size_override("normal_font_size", 16 if on else 11)
		_eq.add_theme_font_size_override("bold_font_size", 16 if on else 11)
	if _ability:
		## Cause 9: reveal / draft body was 15/13 — boost showcase to 16–18, idle chip to 15.
		var body_px: int = 16 if slab else (18 if on else 15)
		_ability.add_theme_font_size_override("normal_font_size", body_px)
		_ability.add_theme_font_size_override("bold_font_size", body_px)
		_ability.custom_minimum_size = Vector2(body_w if on else 196.0, 0)
		## Nunito body on slabs (Crimson is title-only).
		if slab:
			const GF := preload("res://scripts/ui/game_fonts.gd")
			GF.dress_rtl(_ability, body_px)
		_ability.visible = on and _ability.text.strip_edges() != "" and _ability.text != "[center][/center]"
		## Draft plates keep one body line; never stack the Shift equation under it.
		if on and _ability.visible and _formula_on:
			show_formula(false)
	_sync_words()
	_fit_showcase_height()
	_sync_lock_shade()
	_apply_style(_hot)


func _order_relic_slab_col() -> void:
	if _col == null:
		return
	## Right way up (Nathan F5, 2026-12-26): rarity ribbon → title → framed art at the
	## top, hotbar icons → full rules text in the middle, Pick pinned to the bottom.
	## Anything else still in the column (words line, equation) stays between the
	## rules text and the spacer, so nothing can ever land under Pick.
	var top: Array = [_rarity_ribbon, _title, _icon, _num_host, _ability]
	var i := 0
	for n in top:
		if n != null and n.get_parent() == _col:
			_col.move_child(n, i)
			i += 1
	if _relic_spacer != null and _relic_spacer.get_parent() == _col:
		_col.move_child(_relic_spacer, _col.get_child_count() - 1)
	if _pick_btn != null and _pick_btn.get_parent() == _col:
		_col.move_child(_pick_btn, _col.get_child_count() - 1)


## Build the Pick-2 rarity ribbon, art frame, bottom spacer and Pick button once;
## all of them stay hidden off relic mode so hotbar cards are untouched.
func _ensure_relic_chrome(slab: bool) -> void:
	if _col == null:
		return
	if not slab and _rarity_ribbon == null:
		return
	if _rarity_ribbon == null:
		_rarity_ribbon = PanelContainer.new()
		_rarity_ribbon.name = "RarityRibbon"
		_rarity_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rarity_ribbon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_rarity_lab = Label.new()
		_rarity_lab.name = "RarityLabel"
		_rarity_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_rarity_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_rarity_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		GameFonts.dress_body(_rarity_lab, 13, true)
		_rarity_lab.add_theme_color_override("font_outline_color", Color("100e0c"))
		_rarity_lab.add_theme_constant_override("outline_size", 3)
		_rarity_ribbon.add_child(_rarity_lab)
		_col.add_child(_rarity_ribbon)
	if _art_frame == null and _icon != null:
		_art_frame = Panel.new()
		_art_frame.name = "ArtFrame"
		_art_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_art_frame.show_behind_parent = true
		_art_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_art_frame.offset_left = -RELIC_ART_FRAME_PAD
		_art_frame.offset_top = -RELIC_ART_FRAME_PAD
		_art_frame.offset_right = RELIC_ART_FRAME_PAD
		_art_frame.offset_bottom = RELIC_ART_FRAME_PAD
		_icon.add_child(_art_frame)
	if _relic_spacer == null:
		_relic_spacer = Control.new()
		_relic_spacer.name = "RelicSpacer"
		_relic_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_relic_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_col.add_child(_relic_spacer)
	if _pick_btn == null:
		_pick_btn = Button.new()
		_pick_btn.name = "PickButton"
		_pick_btn.text = COPY.text("picker.pick.quick", "Pick")
		_pick_btn.focus_mode = Control.FOCUS_NONE
		_pick_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_pick_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		GameFonts.dress_body(_pick_btn, 16, true)
		_pick_btn.add_theme_color_override("font_color", Color("f4ede3"))
		_pick_btn.add_theme_color_override("font_hover_color", Color("fff6dc"))
		_pick_btn.add_theme_color_override("font_outline_color", Color("100e0c"))
		_pick_btn.add_theme_constant_override("outline_size", 3)
		_pick_btn.pressed.connect(func() -> void:
			if _playable:
				picked.emit()
		)
		_col.add_child(_pick_btn)
	_rarity_ribbon.visible = slab
	_relic_spacer.visible = slab
	_pick_btn.visible = slab
	if _art_frame != null:
		_art_frame.visible = slab
	if slab:
		_skin_relic_pick_btn()
		_skin_rarity_ribbon(_tier)


func _skin_rarity_ribbon(tier: int) -> void:
	if _rarity_ribbon == null or _rarity_lab == null:
		return
	var t: int = clampi(tier, 1, 3)
	var metal: Color = preload("res://scripts/ui/rank_colors.gd").unique_metal() if _unique else preload("res://scripts/ui/rank_colors.gd").metal(t)
	var name_s: String = COPY.unique_rank_name() if _unique else COPY.item_rank_name(t)
	## Never invent the locked rank word — Common / Uncommon / Rare / Unique only.
	if name_s.findn("tier") >= 0:
		name_s = COPY.unique_rank_name() if _unique else ["Common", "Uncommon", "Rare"][t - 1]
	_rarity_lab.text = name_s
	_rarity_lab.add_theme_color_override("font_color", metal.lightened(0.12))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(metal.r, metal.g, metal.b, 0.22)
	sb.border_color = metal
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	_rarity_ribbon.add_theme_stylebox_override("panel", sb)
	if _art_frame != null:
		var fr := StyleBoxFlat.new()
		fr.bg_color = Color(0.05, 0.035, 0.025, 0.55)
		fr.border_color = Color(metal.r, metal.g, metal.b, 0.85)
		fr.set_border_width_all(2)
		fr.set_corner_radius_all(8)
		_art_frame.add_theme_stylebox_override("panel", fr)


func _skin_relic_pick_btn() -> void:
	if _pick_btn == null:
		return
	var metal: Color = preload("res://scripts/ui/rank_colors.gd").metal(clampi(_tier, 1, 3))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2a1a10")
	sb.border_color = metal
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	_pick_btn.add_theme_stylebox_override("normal", sb)
	var hot := sb.duplicate() as StyleBoxFlat
	hot.bg_color = Color("3a2818")
	hot.border_color = metal.lightened(0.15)
	_pick_btn.add_theme_stylebox_override("hover", hot)
	_pick_btn.add_theme_stylebox_override("pressed", hot)
	_pick_btn.add_theme_stylebox_override("focus", sb)


func _order_classic_showcase_col() -> void:
	if _col == null:
		return
	## title → icon → face host → ability (legacy gate / Will look).
	var seq: Array = []
	if _title != null and _title.get_parent() == _col:
		seq.append(_title)
	if _icon != null and _icon.get_parent() == _col:
		seq.append(_icon)
	if _num_host != null and _num_host.get_parent() == _col:
		seq.append(_num_host)
	if _ability != null and _ability.get_parent() == _col:
		seq.append(_ability)
	var i := 0
	for n in seq:
		_col.move_child(n, i)
		i += 1


## Grow the draft plate when body text wraps taller than the plate (never clip the rim).
## Relic slabs keep clear bottom padding above the rank pips (Dec 24 Chakram overflow).
func _fit_showcase_height() -> void:
	if not _showcase:
		return
	if not is_inside_tree():
		## Wait to be put on screen. Asking again with call_deferred never ends for a card
		## thrown away before that (an offer closed the moment it opened): it crashed the game.
		if not tree_entered.is_connected(_fit_showcase_height):
			tree_entered.connect(_fit_showcase_height, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		return
	var plate_w: float = RELIC_W if _relic_slab else SHOW_W
	var plate_h: float = RELIC_H if _relic_slab else SHOW_H
	var body_w: float = RELIC_BODY_W if _relic_slab else 196.0
	## Rank pips sit on the bottom edge; leave air so multi-line Long ability never collides.
	var pip_pad: float = 18.0 if _relic_slab else 0.0
	custom_minimum_size = Vector2(plate_w, plate_h)
	## RichTextLabel fit_content needs a laid-out width before min height is real.
	if _ability != null and _ability.visible:
		_ability.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_ability.fit_content = true
		_ability.scroll_active = false
		_ability.custom_minimum_size = Vector2(body_w, 0)
		_ability.size = Vector2(body_w, 0)
		## Force a content pass so get_content_height is honest for Chakram-length explainers.
		_ability.reset_size()
	reset_size()
	var need: float = get_combined_minimum_size().y + pip_pad
	if _ability != null and _ability.visible:
		## Pick sits under the rules text on a slab: keep room for it too.
		var under: float = (RELIC_PICK_H + 12.0) if (_relic_slab and _pick_btn != null and _pick_btn.visible) else 0.0
		need = maxf(need, _ability.get_content_height() + (_ability.position.y if _ability.position.y > 0.0 else 120.0) + under + pip_pad)
	if need > plate_h + 0.5:
		custom_minimum_size = Vector2(plate_w, need)
		size = Vector2(plate_w, need)
	else:
		## Still reserve pip pad on the default relic height so short text stays clear.
		if _relic_slab and pip_pad > 0.0:
			custom_minimum_size = Vector2(plate_w, plate_h + pip_pad)
			size = Vector2(plate_w, plate_h + pip_pad)


func set_live(number_text: String, _note: String = "", can_use: bool = true) -> void:
	if _num == null:
		return
	var prev_shown: String = _shown
	var or_bits: PackedStringArray = _or_parts(number_text)
	var wordy: bool = number_text.length() > 2 and not number_text.is_valid_int()
	var face: int = 48 if _showcase else 32
	if card_id == "toll":
		## Toll's countdown is the whole card: show it large.
		face = 64 if _showcase else 48
	_num.add_theme_font_size_override("font_size", 18 if wordy else face)
	if _ghost:
		_ghost.add_theme_font_size_override("font_size", 18 if wordy else face)
	if _sai_busy and number_text != "" and number_text != _shown:
		_pending_live = number_text
		_playable = can_use and not spent
		if _used != null:
			_used.visible = spent
		_sync_lock_shade()
		return
	if or_bits.size() == 2:
		_shown = number_text
		_num.visible = false
		_num.text = number_text
		if _ghost:
			_ghost.visible = false
		if _or:
			_or.visible = not _formula_on
			_or.text = "[center][color=#e06c75]%s[/color] OR [color=#6bb3d9]%s[/color][/center]" % [or_bits[0], or_bits[1]]
	elif not _formula_on:
		if _or:
			_or.visible = false
		if _ghost:
			_ghost.visible = not _mode_tags_on
		_num.visible = number_text != "" and not _mode_tags_on
		if number_text != "" and number_text != _shown and _shown != "":
			_dissolve(_shown, number_text)
		else:
			_num.text = number_text
			_shown = number_text
	else:
		_shown = number_text
		_num.text = number_text
		if _or:
			_or.visible = false
	if not _showcase and prev_shown != "" and number_text != "" and number_text != prev_shown:
		_edge_on = true
		_edge_old = prev_shown
		_edge_new = number_text
	if _mode_tags_on:
		_num.visible = false
		if _ghost:
			_ghost.visible = false
		if _or:
			_or.visible = false
	if _glow or _aura or _log_focus or _danger:
		pass
	elif _petrified and not _petrify_dummy:
		modulate = Color.WHITE
	elif spent:
		modulate = Color(0.86, 0.84, 0.80, 1.0)
	else:
		modulate = Color.WHITE
	_playable = can_use and not spent
	if _used != null:
		_used.visible = spent
	_sync_lock_shade()
	if _mark != null and not _formula_on:
		var beside: bool = _mark_sits_beside(number_text)
		_mark.visible = (not _mode_tags_on) and _mark.texture != null and (number_text == "" or beside)
		_mark.modulate.a = 0.95
		_layout_mark(number_text)
	_layout_atk_pip()
	_layout_cube_stats()
	_apply_glyph_vis()
	if _shrouded:
		_sync_shroud_vis()


func set_glyphs(rows: Array) -> void:
	_glyph_rows = rows
	if _face != null and _face.has_method("set_rows"):
		_face.set_rows(rows)
	_apply_glyph_vis()
	if _shrouded:
		_sync_shroud_vis()


func _apply_glyph_vis() -> void:
	## Cube curse owns the face band ([skull] N) — never stack ItemFace glyphs over it.
	var on := not _glyph_rows.is_empty() and not _formula_on and not _mode_tags_on and not _shrouded and not _cube_stats_on
	if _face != null:
		_face.visible = on
	if not on:
		return
	if _num:
		_num.visible = false
	if _or:
		_or.visible = false
	if _ghost:
		_ghost.visible = false
	if _atk_pip:
		_atk_pip.visible = false
	if _mark:
		_mark.visible = false


func _or_parts(number_text: String) -> PackedStringArray:
	var bits: PackedStringArray = number_text.split(" OR ", false)
	if bits.size() != 2:
		return PackedStringArray()
	if not str(bits[0]).is_valid_int() or not str(bits[1]).is_valid_int():
		return PackedStringArray()
	return bits


func set_rank(text: String) -> void:
	if _rank == null:
		return
	_rank.text = text
	_rank.visible = false


func set_hp_cost(text: String) -> void:
	var shown: String = text.strip_edges()
	if shown == "":
		if _hp_cost:
			_hp_cost.visible = false
		return
	if _hp_cost == null:
		_hp_cost = HBoxContainer.new()
		_hp_cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hp_cost.add_theme_constant_override("separation", 2)
		_hp_cost.z_index = 6
		var heart := TextureRect.new()
		heart.custom_minimum_size = Vector2(16, 16)
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		heart.texture_filter = TEXTURE_FILTER_NEAREST
		heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heart.texture = HEARTS.full()
		_hp_cost.add_child(heart)
		var lab := Label.new()
		lab.name = "Cost"
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lab.add_theme_font_size_override("font_size", 16)
		lab.add_theme_color_override("font_color", Color("e8a0a0"))
		lab.add_theme_color_override("font_outline_color", Color("100e0c"))
		lab.add_theme_constant_override("outline_size", 4)
		_hp_cost.add_child(lab)
		_overlay_host().add_child(_hp_cost)
	var cost: Label = _hp_cost.get_node_or_null("Cost") as Label
	if cost:
		cost.text = shown
	_hp_cost.visible = true
	var face_w: float = SHOW_W if _showcase else CARD_W
	var face_h: float = SHOW_H if _showcase else CARD_H
	_hp_cost.position = Vector2(maxf(4.0, face_w - 58.0), face_h - 34.0)


func set_choice_badge(text: String) -> void:
	var shown: String = text.strip_edges()
	if shown == "":
		if _choice_badge:
			_choice_badge.visible = false
		return
	var lab: Label = _ensure_corner_badge(true)
	lab.text = shown
	lab.visible = true
	var font: Font = lab.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	var w: float = 36.0
	if font:
		w = font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var face_w: float = SHOW_W if _showcase else CARD_W
	var face_h: float = SHOW_H if _showcase else CARD_H
	## Net: park the 1/2/3 chip in the bottom-right face corner so it stays
	## clear of the centered burst (and of New! on the bottom-left). Knife
	## keeps the short top-right chip above its dual face glyphs.
	if card_id == "net" and not _showcase:
		lab.position = Vector2(maxf(4.0, face_w - w - 10.0), face_h - 20.0)
	else:
		lab.position = Vector2(maxf(4.0, face_w - w - 8.0), 2.0)


## Marked transform target — tin dashed rim + bottom-right stamp + always-on preview chip.
## preview_name / preview_tex: last Common copy face (empty → "Spin → Last Common").
func set_junkie_mark(on: bool, tex: Texture2D = null, preview_name: String = "", preview_tex: Texture2D = null) -> void:
	_junkie_on = on
	if on:
		## Mark chrome wins over Kept (same card can be both).
		_sync_junkie_kept_markers(false)
		_ensure_junkie_icon()
		if tex != null and _junkie_icon != null:
			_junkie_icon.texture = tex
		if _junkie_icon:
			_junkie_icon.visible = true
			_junkie_icon.tooltip_text = "On Spin, Junkie turns this Item into your last Common Used"
		_place_junkie_icon()
		_set_junkie_preview(preview_name, preview_tex)
		## Rest state is galvanized tin — WARN only on hover escalation / pick flash.
		if not _junkie_warn and _aura_role == AURA_WARN and not _decay_warn and not _gaze_warn:
			set_aura_role(AURA_OFF)
	else:
		if _junkie_icon != null:
			_junkie_icon.visible = false
		_clear_junkie_preview()
		_junkie_warn = false
	_apply_style(_hot)
	queue_redraw()


## Hover Junkie / Spin / this Marked card → escalate tin rim to AURA_WARN red.
func set_junkie_warn(on: bool) -> void:
	_junkie_warn = on and _junkie_on
	if _junkie_warn:
		if _aura_role != AURA_WARN:
			set_aura_role(AURA_WARN)
	elif _junkie_on and _aura_role == AURA_WARN and not _decay_warn and not _gaze_warn:
		set_aura_role(AURA_OFF)
	queue_redraw()


## Kept Common while Junkie aura is live — sage rim + TL pip + KEPT pill (never a plate wash).
## pip_tex: kw_junkie_mark / stamp scaled into the Decay pip slot. Edge strip stays hidden.
func set_junkie_kept(on: bool, pip_tex: Texture2D = null) -> void:
	_junkie_kept_on = on and not _junkie_on
	if _junkie_kept_edge != null:
		_junkie_kept_edge.visible = false
	if _junkie_kept_on:
		_ensure_junkie_pip()
		if pip_tex != null and _junkie_pip != null:
			_junkie_pip.texture = pip_tex
		_ensure_junkie_kept_badge()
		_sync_junkie_kept_markers(true)
	else:
		_sync_junkie_kept_markers(false)
	_apply_style(_hot)
	queue_redraw()


## Hover callout on a Kept Common ("Kept by Junkie.").
func set_junkie_kept_hint(on: bool) -> void:
	if on and _junkie_kept_on and not _junkie_on:
		_set_warn_chip("Kept by Junkie.")
	else:
		_clear_warn_chip_if("Kept by Junkie.")


func play_junkie_pick() -> void:
	set_junkie_mark(true)
	_junkie_flash = 1.0
	_junkie_warn = true
	if _aura_role != AURA_WARN:
		set_aura_role(AURA_WARN)
	pivot_offset = size * 0.5
	scale = Vector2(1.2, 1.2)
	if _junkie_punch != null:
		_junkie_punch.kill()
	_junkie_punch = create_tween()
	_junkie_punch.tween_property(self, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	## Lid-clank pick burst (6 frames ≈ 0.5 s at ~11 fps).
	var frames: Array = DUNGEON_ART.new().fx_frames("junkie_pick")
	if not frames.is_empty() and not FX_BUDGET.hold_low_priority_idles():
		FX_ONESHOT.play(self, frames, get_global_rect().get_center(), 3.0, 11.0, false, 82)
	queue_redraw()


## Layer transform swirl while the card flips (Merchant-style squash).
func play_junkie_transform(midpoint: Callable = Callable()) -> void:
	var frames: Array = DUNGEON_ART.new().fx_frames("junkie_transform")
	if not frames.is_empty() and not FX_BUDGET.hold_low_priority_idles():
		FX_ONESHOT.play(self, frames, get_global_rect().get_center(), 3.0, 11.0, false, 83)
	if has_method("play_flip_transform"):
		await play_flip_transform(midpoint)
	elif midpoint.is_valid():
		midpoint.call()


func _ensure_junkie_overlay() -> void:
	## Plain Control host so PanelContainer does not stretch pip / stamp children.
	if _junkie_overlay != null:
		return
	_junkie_overlay = Control.new()
	_junkie_overlay.name = "JunkieOverlay"
	_junkie_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_junkie_overlay.clip_contents = false
	_junkie_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_junkie_overlay.z_index = 9
	add_child(_junkie_overlay)


func _ensure_junkie_pip() -> void:
	if _junkie_pip != null:
		return
	_ensure_junkie_overlay()
	_junkie_pip = TextureRect.new()
	_junkie_pip.name = "JunkiePip"
	_junkie_pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_junkie_pip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_junkie_pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_junkie_pip.texture_filter = TEXTURE_FILTER_NEAREST
	_junkie_pip.z_index = 9
	_junkie_pip.custom_minimum_size = Vector2(12, 12)
	_junkie_pip.modulate = Color(1, 1, 1, 0.95)
	## Exact Decay pip slot — never collides with centered titles.
	_junkie_pip.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_junkie_pip.offset_left = 2
	_junkie_pip.offset_top = 2
	_junkie_pip.offset_right = 14
	_junkie_pip.offset_bottom = 14
	for path in [
		"res://assets/ui/keyword/kw_junkie_mark.png",
		"res://assets/dungeon/ui/junkie_stamp.png",
	]:
		if ResourceLoader.exists(path):
			_junkie_pip.texture = load(path) as Texture2D
			break
	_junkie_pip.tooltip_text = "Kept by Junkie."
	_junkie_pip.visible = false
	_junkie_overlay.add_child(_junkie_pip)


func _ensure_junkie_kept_badge() -> void:
	if _junkie_kept_badge != null:
		return
	_ensure_junkie_overlay()
	_junkie_kept_badge = Label.new()
	_junkie_kept_badge.name = "JunkieKeptBadge"
	_junkie_kept_badge.text = "KEPT"
	_junkie_kept_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_junkie_kept_badge.add_theme_font_size_override("font_size", 9)
	_junkie_kept_badge.add_theme_color_override("font_color", Color("f0e6d8"))
	_junkie_kept_badge.add_theme_color_override("font_outline_color", Color("100e0c"))
	_junkie_kept_badge.add_theme_constant_override("outline_size", 3)
	_junkie_kept_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_junkie_kept_badge.z_index = 11
	_junkie_kept_badge.tooltip_text = "Kept by Junkie."
	_junkie_kept_badge.visible = false
	_junkie_overlay.add_child(_junkie_kept_badge)
	if not resized.is_connected(_place_junkie_kept_badge):
		resized.connect(_place_junkie_kept_badge)
	_place_junkie_kept_badge()


func _place_junkie_kept_badge() -> void:
	if _junkie_kept_badge == null:
		return
	## Compact bottom-right pill, clear of face stat pips / New! star.
	var face_w: float = size.x if size.x > 1.0 else (SHOW_W if _showcase else CARD_W)
	var face_h: float = size.y if size.y > 1.0 else (SHOW_H if _showcase else CARD_H)
	var font: Font = _junkie_kept_badge.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	var w: float = 28.0
	if font:
		w = font.get_string_size("KEPT", HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 4.0
	_junkie_kept_badge.size = Vector2(w, 12.0)
	_junkie_kept_badge.position = Vector2(maxf(4.0, face_w - w - 4.0), face_h - 16.0)


func _sync_junkie_kept_markers(show: bool) -> void:
	var on: bool = show and _junkie_kept_on and not _junkie_on and not spent
	if _junkie_pip != null:
		_junkie_pip.visible = on
	if _junkie_kept_badge != null:
		_junkie_kept_badge.visible = on
		if on:
			_place_junkie_kept_badge()


func _ensure_junkie_icon() -> void:
	if _junkie_icon != null:
		return
	_ensure_junkie_overlay()
	_junkie_icon = TextureRect.new()
	_junkie_icon.name = "JunkieIcon"
	_junkie_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_junkie_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_junkie_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_junkie_icon.texture_filter = TEXTURE_FILTER_NEAREST
	_junkie_icon.z_index = 17
	_junkie_icon.custom_minimum_size = Vector2(18, 18)
	for path in [
		"res://assets/dungeon/ui/junkie_stamp.png",
		"res://assets/dungeon/extra/junkie.png",
		"res://assets/dungeon/anim/facing/junkie_facing_idle_f0.png",
	]:
		if ResourceLoader.exists(path):
			_junkie_icon.texture = load(path) as Texture2D
			break
	_junkie_overlay.add_child(_junkie_icon)
	if not resized.is_connected(_place_junkie_icon):
		resized.connect(_place_junkie_icon)
	_place_junkie_icon()


func _place_junkie_icon() -> void:
	if _junkie_icon == null:
		return
	## Bottom-right, above the transform preview chip — clear of title + face stats.
	var face_w: float = size.x if size.x > 1.0 else (SHOW_W if _showcase else CARD_W)
	var face_h: float = size.y if size.y > 1.0 else (SHOW_H if _showcase else CARD_H)
	var chip_h: float = 16.0 if (_junkie_preview != null and _junkie_preview.visible) else 0.0
	var top: float = face_h - 20.0 - chip_h
	_junkie_icon.anchor_left = 0.0
	_junkie_icon.anchor_top = 0.0
	_junkie_icon.anchor_right = 0.0
	_junkie_icon.anchor_bottom = 0.0
	_junkie_icon.position = Vector2(face_w - 20.0, top)
	_junkie_icon.size = Vector2(18, 18)


func _ensure_junkie_preview() -> void:
	if _junkie_preview != null:
		return
	_ensure_junkie_overlay()
	_junkie_preview = HBoxContainer.new()
	_junkie_preview.name = "JunkiePreview"
	_junkie_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_junkie_preview.z_index = 12
	_junkie_preview.add_theme_constant_override("separation", 2)
	_junkie_preview_icon = TextureRect.new()
	_junkie_preview_icon.name = "Icon"
	_junkie_preview_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_junkie_preview_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_junkie_preview_icon.texture_filter = TEXTURE_FILTER_NEAREST
	_junkie_preview_icon.custom_minimum_size = Vector2(12, 12)
	_junkie_preview_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_junkie_preview.add_child(_junkie_preview_icon)
	_junkie_preview_lab = Label.new()
	_junkie_preview_lab.name = "Lab"
	_junkie_preview_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_junkie_preview_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_junkie_preview_lab.add_theme_font_size_override("font_size", 9)
	_junkie_preview_lab.add_theme_color_override("font_color", Color("f0e6d8"))
	_junkie_preview_lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	_junkie_preview_lab.add_theme_constant_override("outline_size", 3)
	_junkie_preview_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_junkie_preview_lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_junkie_preview_lab.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_junkie_preview_lab.clip_text = true
	_junkie_preview.add_child(_junkie_preview_lab)
	_junkie_overlay.add_child(_junkie_preview)
	if not resized.is_connected(_place_junkie_preview):
		resized.connect(_place_junkie_preview)
	_place_junkie_preview()


func _place_junkie_preview() -> void:
	if _junkie_preview == null:
		return
	## Same bottom band as WarnChip — single-line, never overflows the card.
	var face_w: float = size.x if size.x > 1.0 else (SHOW_W if _showcase else CARD_W)
	var face_h: float = size.y if size.y > 1.0 else (SHOW_H if _showcase else CARD_H)
	_junkie_preview.position = Vector2(3.0, face_h - 16.0)
	_junkie_preview.size = Vector2(maxf(24.0, face_w - 6.0), 14.0)


func _set_junkie_preview(preview_name: String, preview_tex: Texture2D = null) -> void:
	_ensure_junkie_preview()
	var shown: String = preview_name.strip_edges()
	if shown == "":
		_junkie_preview_icon.visible = false
		_junkie_preview_icon.texture = null
		_junkie_preview_lab.text = "Spin → Last Common"
	else:
		_junkie_preview_icon.texture = preview_tex
		_junkie_preview_icon.visible = preview_tex != null
		_junkie_preview_lab.text = "→ %s" % shown
	_junkie_preview.visible = true
	_place_junkie_preview()
	_place_junkie_icon()


func _clear_junkie_preview() -> void:
	if _junkie_preview != null:
		_junkie_preview.visible = false
	if _junkie_preview_lab != null:
		_junkie_preview_lab.text = ""
	if _junkie_preview_icon != null:
		_junkie_preview_icon.texture = null
		_junkie_preview_icon.visible = false


## Legacy API retained for callers / selftests — edge strip stays unused under Decay chrome.
func _ensure_junkie_kept_edge() -> void:
	if _junkie_kept_edge != null:
		return
	_junkie_kept_edge = TextureRect.new()
	_junkie_kept_edge.name = "JunkieKeptEdge"
	_junkie_kept_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_junkie_kept_edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_junkie_kept_edge.stretch_mode = TextureRect.STRETCH_SCALE
	_junkie_kept_edge.texture_filter = TEXTURE_FILTER_NEAREST
	_junkie_kept_edge.z_index = 12
	_junkie_kept_edge.custom_minimum_size = Vector2(16, 4)
	var path := "res://assets/dungeon/ui/junkie_kept_edge.png"
	if ResourceLoader.exists(path):
		_junkie_kept_edge.texture = load(path) as Texture2D
	_junkie_kept_edge.visible = false
	_overlay_host().add_child(_junkie_kept_edge)


func _place_junkie_kept_edge() -> void:
	if _junkie_kept_edge == null:
		return
	_junkie_kept_edge.visible = false


func set_cabinet_badge(on: bool, label: String, tip: String = "") -> void:
	if not on:
		if _cabinet_badge:
			_cabinet_badge.visible = false
		return
	var lab: Label = _ensure_corner_badge(false)
	lab.text = label
	lab.tooltip_text = tip
	lab.visible = true
	lab.position = Vector2(4.0, (SHOW_H if _showcase else CARD_H) - 16.0)


## Tiny gold star, top-right. No loop, no text. Prefer hud/new_star (28×28), else unique_star.
## Never parent the TextureRect on the PanelContainer root — that stretches it to the
## full content rect (giant pixel star). Host under a plain Control like DecayOverlay.
## Holder stays on the card root (clip_contents=false) so the ~4 px overhang is not clipped
## by Chrome / pad margins. hotbar_panel / hotbar_wrap also leave clip_contents false.
func new_star_control() -> Control:
	if _new_star != null and is_instance_valid(_new_star) and _new_star.visible:
		return _new_star
	return null


func set_new_star(on: bool) -> void:
	## Pick-2 relic slabs: never show the collection star (it floated outside the outer frame).
	if _relic_slab:
		if _new_star != null:
			_new_star.visible = false
		return
	if not on:
		if _new_star != null:
			_new_star.visible = false
		return
	var host: Control = _new_star_host()
	if _new_star == null:
		_new_star = TextureRect.new()
		_new_star.name = "NewStar"
		_new_star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_new_star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_new_star.stretch_mode = TextureRect.STRETCH_SCALE
		## STOP so the New! hover tip works; holder still ignores so empty chrome passes through.
		_new_star.mouse_filter = Control.MOUSE_FILTER_STOP
		## Above unplayable hatch (z 12) so the corner mark stays readable.
		_new_star.z_index = 14
		var tex: Texture2D = null
		if ResourceLoader.exists("res://assets/ui/hud/new_star.png"):
			tex = load("res://assets/ui/hud/new_star.png") as Texture2D
		elif ResourceLoader.exists("res://assets/ui/trophy_board/unique_star.png"):
			tex = load("res://assets/ui/trophy_board/unique_star.png") as Texture2D
		_new_star.texture = tex
		host.add_child(_new_star)
	elif _new_star.get_parent() != host:
		## Migrate stars created under card root / Chrome before this fix.
		var old_parent: Node = _new_star.get_parent()
		if old_parent != null:
			old_parent.remove_child(_new_star)
		host.add_child(_new_star)
	_new_star.visible = _new_star.texture != null
	if _new_star.visible:
		_new_star.mouse_filter = Control.MOUSE_FILTER_STOP
		_new_star.tooltip_text = COPY.text(
			"combat.new_mark.tip",
			"Survive without using this item, and we'll add it to the collection."
		)
	_place_new_star()
	if _new_star.texture == null:
		## Last-ditch glyph — never Tier/ATK text.
		var host_w: float = SHOW_W if _showcase else (size.x if size.x > 8.0 else CARD_W)
		if _cabinet_badge == null or not _cabinet_badge.visible:
			set_cabinet_badge(
				true,
				"*",
				COPY.text(
					"combat.new_mark.tip",
					"Survive without using this item, and we'll add it to the collection."
				)
			)
			if _cabinet_badge:
				_cabinet_badge.position = Vector2(host_w - 16.0, 2.0)


## PanelContainer stretches this host to the stylebox content rect; the star keeps 28×28.
func _new_star_host() -> Control:
	if _new_star_holder != null and is_instance_valid(_new_star_holder):
		return _new_star_holder
	_new_star_holder = Control.new()
	_new_star_holder.name = "NewStarHolder"
	_new_star_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_new_star_holder.clip_contents = false
	_new_star_holder.z_index = 14
	_new_star_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_new_star_holder)
	if not resized.is_connected(_place_new_star):
		resized.connect(_place_new_star)
	return _new_star_holder


func _place_new_star() -> void:
	if _new_star == null or not is_instance_valid(_new_star) or not _new_star.visible:
		return
	if _relic_slab:
		_new_star.visible = false
		return
	var star_sz := 28.0
	var host_w: float = SHOW_W if _showcase else (size.x if size.x > 8.0 else CARD_W)
	## Card-root top-right overhang (slot_w − 24, −4), converted into holder space.
	## Holder fills the panel stylebox content rect, so subtract content margins.
	var inset := Vector2.ZERO
	var sb: StyleBox = get_theme_stylebox("panel")
	if sb != null:
		inset = Vector2(sb.get_margin(SIDE_LEFT), sb.get_margin(SIDE_TOP))
	_new_star.custom_minimum_size = Vector2(star_sz, star_sz)
	_new_star.size = Vector2(star_sz, star_sz)
	_new_star.position = Vector2(host_w - 24.0, -4.0) - inset


func _ensure_corner_badge(choice: bool) -> Label:
	var existing: Label = _choice_badge if choice else _cabinet_badge
	if existing != null:
		return existing
	var lab := Label.new()
	lab.mouse_filter = Control.MOUSE_FILTER_STOP
	lab.add_theme_font_size_override("font_size", 11)
	lab.add_theme_color_override("font_color", Color("f8f2ea"))
	lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	lab.add_theme_constant_override("outline_size", 4)
	lab.z_index = 8
	lab.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and _playable:
			picked.emit()
			lab.accept_event()
	)
	_overlay_host().add_child(lab)
	if choice:
		_choice_badge = lab
	else:
		_cabinet_badge = lab
	return lab


func set_palette(fill: Color, metal: Color, tier: int = 1) -> void:
	_fill = fill
	_rim = metal
	_tier = maxi(1, tier)
	_apply_style(_hot)
	_tick_shimmer()
	_sync_rank_pips()
	## Relic ribbon tracks rank so Common / Uncommon / Rare stays current.
	if _relic_slab:
		_skin_rarity_ribbon(_tier)
		_skin_relic_pick_btn()


func set_curse(on: bool) -> void:
	_curse = on
	_apply_style(_hot)
	queue_redraw()
	_sync_rank_pips()


func set_unique(on: bool) -> void:
	_unique = on
	if _unique:
		_rim = preload("res://scripts/ui/rank_colors.gd").unique_metal()
	_apply_style(_hot)
	queue_redraw()
	_sync_rank_pips()
	if _relic_slab:
		_skin_rarity_ribbon(_tier)


## Separate token/curse dud category: muted slate/plum plate + corner bleh badge.
func set_dud(on: bool) -> void:
	_dud = on
	if _dud:
		_ensure_dud_badge()
		if _dud_badge != null:
			_dud_badge.visible = true
	elif _dud_badge != null:
		_dud_badge.visible = false
	_apply_style(_hot)
	queue_redraw()
	_sync_rank_pips()


func _ensure_dud_badge() -> void:
	if _dud_badge != null:
		return
	_dud_badge = TextureRect.new()
	_dud_badge.name = "DudBleh"
	_dud_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dud_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dud_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dud_badge.texture_filter = TEXTURE_FILTER_NEAREST
	_dud_badge.custom_minimum_size = Vector2(18, 18)
	_dud_badge.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_dud_badge.offset_left = 2
	_dud_badge.offset_top = 2
	_dud_badge.offset_right = 20
	_dud_badge.offset_bottom = 20
	_dud_badge.z_index = 10
	var bleh: Texture2D = null
	if ResourceLoader.exists("res://assets/ui/hud/dud_bleh.png"):
		bleh = load("res://assets/ui/hud/dud_bleh.png") as Texture2D
	if bleh == null and ResourceLoader.exists("res://assets/ui/keyword/kw_curse.png"):
		bleh = load("res://assets/ui/keyword/kw_curse.png") as Texture2D
	_dud_badge.texture = bleh
	_overlay_host().add_child(_dud_badge)


## 1, 2 or 3 pips on the bottom edge, so the rank is not told by the rim's colour alone.
func _sync_rank_pips() -> void:
	if _rank_pips == null:
		_rank_pips = CUES.put_on(self)
	## Pick-2 relic slabs say the rank on the ribbon; the two-row hotbar keeps its pips.
	if _relic_slab:
		_rank_pips.show_rank(0, _rim, false)
		_rank_pips.visible = false
		return
	_rank_pips.visible = true
	if _curse or _dud:
		_rank_pips.show_rank(0, _rim, _showcase)
	elif _unique:
		## One lamp pip, not three Rare pips.
		_rank_pips.show_rank(1, _rim, _showcase)
	else:
		_rank_pips.show_rank(_tier, _rim, _showcase)


func set_shroud(on: bool) -> void:
	_shrouded = on
	_shroud_anim = false
	_ensure_shroud_haze()
	if _shroud_haze != null:
		_shroud_haze.visible = on
		_shroud_haze.modulate = Color.WHITE
	if _shroud_mark != null:
		_shroud_mark.visible = on
		_shroud_mark.modulate = Color.WHITE
	_sync_shroud_vis()
	_sync_words()
	queue_redraw()


## 0 = the real card, 1 = the full curse veil. Used while Dark Matter closes over a card.
func set_shroud_cover(amount: float) -> void:
	var t := clampf(amount, 0.0, 1.0)
	if t >= 0.98:
		set_shroud(true)
		return
	_shroud_anim = true
	_ensure_shroud_haze()
	if _shroud_haze != null:
		_shroud_haze.visible = true
		_shroud_haze.modulate = Color(1, 1, 1, t)
	if _shroud_mark != null:
		var mark_a := clampf((t - 0.45) / 0.55, 0.0, 1.0)
		_shroud_mark.visible = mark_a > 0.05
		_shroud_mark.modulate = Color(1, 1, 1, mark_a)
	var hide := 1.0 - t
	if _title != null:
		_title.modulate = Color(1, 1, 1, hide)
	if _icon != null and not _petrified:
		_icon.modulate = Color(hide, hide, hide, hide)
	if _face != null:
		_face.modulate = Color(1, 1, 1, hide)


## 0 = still veiled, 1 = the item underneath is showing. Dark Matter click peel.
func set_shroud_peel(open_amount: float) -> void:
	var t := clampf(open_amount, 0.0, 1.0)
	if t <= 0.02:
		set_shroud(true)
		return
	if t >= 0.98:
		_shroud_anim = false
		set_shroud(false)
		return
	_shroud_anim = true
	_shrouded = true
	_ensure_shroud_haze()
	if _shroud_haze != null:
		_shroud_haze.visible = true
		_shroud_haze.modulate = Color(1, 1, 1, 1.0 - t)
	if _shroud_mark != null:
		_shroud_mark.visible = true
		_shroud_mark.modulate = Color(1, 1, 1, 1.0 - t)
	if _title != null:
		_title.visible = true
		_title.modulate = Color(1, 1, 1, t)
	if _icon != null and not _petrified:
		_icon.visible = true
		_icon.modulate = Color(1, 1, 1, t)
	if _face != null:
		_face.visible = true
		_face.modulate = Color(1, 1, 1, t)
	if _num != null:
		_num.visible = true
		_num.modulate = Color(1, 1, 1, t)


func is_shrouded() -> bool:
	return _shrouded


func _ensure_shroud_haze() -> void:
	if _shroud_haze != null and is_instance_valid(_shroud_haze):
		return
	## Solid black veil + drawn wisps so the card is fully unidentifiable as a curse.
	_shroud_haze = Control.new()
	_shroud_haze.name = "ShroudHaze"
	_shroud_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shroud_haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shroud_haze.visible = false
	_shroud_haze.z_index = 14
	_shroud_haze.clip_contents = true
	_shroud_haze.draw.connect(_draw_shroud_veil)
	_shroud_haze.resized.connect(func() -> void:
		if _shroud_haze != null:
			_shroud_haze.queue_redraw()
	)
	_overlay_host().add_child(_shroud_haze)
	_shroud_mark = Label.new()
	_shroud_mark.name = "ShroudMark"
	_shroud_mark.text = "?"
	_shroud_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shroud_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_shroud_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shroud_mark.add_theme_font_size_override("font_size", 42)
	_shroud_mark.add_theme_color_override("font_color", Color(0.55, 0.48, 0.58, 0.92))
	_shroud_mark.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.06, 1.0))
	_shroud_mark.add_theme_constant_override("outline_size", 6)
	_shroud_mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shroud_mark.visible = false
	_shroud_mark.z_index = 15
	_overlay_host().add_child(_shroud_mark)


func _draw_shroud_veil() -> void:
	if _shroud_haze == null:
		return
	var w: float = _shroud_haze.size.x
	var h: float = _shroud_haze.size.y
	if w < 2.0 or h < 2.0:
		return
	## Full cover — no art / title / numbers peek through.
	_shroud_haze.draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.01, 0.04, 1.0))
	## Soft void wisps so it reads as Shrouded, not a blank plate.
	var ink := Color(0.18, 0.12, 0.22, 0.55)
	var cx: float = w * 0.5
	var cy: float = h * 0.52
	for i in 5:
		var r: float = 10.0 + float(i) * 9.0
		var a0: float = 0.35 + float(i) * 0.55
		_shroud_haze.draw_arc(Vector2(cx, cy), r, a0, a0 + PI * 1.15, 18, ink, 2.2, true)
	var rim := Color(0.08, 0.05, 0.12, 0.85)
	_shroud_haze.draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), rim, false, 2.0)


func _sync_shroud_vis() -> void:
	## Hide every identity cue while shrouded; restore on clear via next paint/set_live.
	if _shroud_anim:
		return
	if not _shrouded:
		if _title != null:
			_title.modulate = Color.WHITE
		if _icon != null and not _petrified:
			_icon.modulate = Color.WHITE
		if _face != null:
			_face.modulate = Color.WHITE
		return
	if _title != null:
		_title.modulate = Color(1, 1, 1, 0)
	if _rank != null:
		_rank.visible = false
	if _icon != null:
		_icon.modulate = Color(0, 0, 0, 0)
	if _face != null:
		_face.modulate = Color(1, 1, 1, 0)
		_face.visible = false
	if _num != null:
		_num.visible = false
	if _ghost != null:
		_ghost.visible = false
	if _or != null:
		_or.visible = false
	if _eq != null:
		_eq.visible = false
	if _mark != null:
		_mark.visible = false
	if _atk_pip != null:
		_atk_pip.visible = false
	if _plus != null:
		_plus.visible = false
	if _ban != null:
		_ban.visible = false
	if _ability != null:
		_ability.visible = false
	if _hp_cost != null:
		_hp_cost.visible = false
	if _echo_mark != null:
		_echo_mark.visible = false
	if _cabinet_badge != null:
		_cabinet_badge.visible = false
	if _choice_badge != null:
		_choice_badge.visible = false
	if _warn_chip != null:
		_warn_chip.visible = false
	if _bag_stamp != null:
		_bag_stamp.visible = false
	if _bounty_check != null:
		_bounty_check.visible = false
	if _source_stamp != null:
		_source_stamp.visible = false
	if _formula_on:
		_formula_on = false


func _tier_shine() -> Color:
	if _unique:
		return preload("res://scripts/ui/rank_colors.gd").UNIQUE_WICK
	if _tier >= 3:
		return Color("ffe6a8")
	if _tier == 2:
		return Color("f4f7fb")
	return Color("d4894e")


func _want_process() -> bool:
	return true


func set_atk_pip(on: bool) -> void:
	_atk_pip_on = on and kind == "ATK" and not _cube_stats_on
	_layout_atk_pip()


func set_cube_stats(atk_n: int, hp_n: int) -> void:
	_cube_atk_n = atk_n
	_cube_hp_n = hp_n
	_cube_stats_on = atk_n >= 0 and hp_n >= 0
	_ensure_cube_corner_pips()
	_layout_cube_stats()
	if _cube_stats_on:
		_atk_pip_on = false
		_layout_atk_pip()
	## Boss-meld plate whenever this is the Cube curse (even if stats refresh).
	_apply_style(_hot)


func play_cube_stat_pop() -> void:
	## Pulse corner ATK/HP numbers when the Cube Curse grows +1/+1.
	if not _cube_stats_on:
		play_update_pulse("mint")
		return
	play_update_pulse("mint")
	for lab in [_cube_atk_lab, _cube_hp_lab, _num]:
		if lab == null or not is_instance_valid(lab):
			continue
		lab.pivot_offset = lab.size * 0.5
		var tw := create_tween()
		tw.tween_property(lab, "scale", Vector2(1.28, 1.28), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(lab, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _ensure_cube_corner_pips() -> void:
	## Live monster-style ATK (BL) + HP (BR) pips on the Cube sprite, like wheel bosses.
	if _icon == null:
		return
	if _cube_atk_host != null and is_instance_valid(_cube_atk_host):
		return
	_icon.clip_contents = false
	const PIP := 22.0
	_cube_atk_host = Control.new()
	_cube_atk_host.name = "CubeAtkPip"
	_cube_atk_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cube_atk_host.visible = false
	_cube_atk_host.z_index = 4
	_icon.add_child(_cube_atk_host)
	_cube_atk_pip = TextureRect.new()
	_cube_atk_pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cube_atk_pip.texture_filter = TEXTURE_FILTER_NEAREST
	_cube_atk_pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cube_atk_pip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cube_atk_pip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists("res://assets/ui/icons/atk_burst_single_s24_2x.png"):
		_cube_atk_pip.texture = load("res://assets/ui/icons/atk_burst_single_s24_2x.png")
	elif _atk_pip != null and _atk_pip.texture != null:
		_cube_atk_pip.texture = _atk_pip.texture
	_cube_atk_host.add_child(_cube_atk_pip)
	_cube_atk_lab = Label.new()
	_cube_atk_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cube_atk_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cube_atk_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cube_atk_lab.add_theme_font_size_override("font_size", 14)
	_cube_atk_lab.add_theme_color_override("font_color", Color.WHITE)
	_cube_atk_lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	_cube_atk_lab.add_theme_constant_override("outline_size", 3)
	_cube_atk_lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cube_atk_host.add_child(_cube_atk_lab)

	_cube_hp_host = Control.new()
	_cube_hp_host.name = "CubeHpPip"
	_cube_hp_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cube_hp_host.visible = false
	_cube_hp_host.z_index = 4
	_icon.add_child(_cube_hp_host)
	_cube_hp_pip = TextureRect.new()
	_cube_hp_pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cube_hp_pip.texture_filter = TEXTURE_FILTER_NEAREST
	_cube_hp_pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cube_hp_pip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cube_hp_pip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cube_hp_pip.texture = HEARTS.full()
	_cube_hp_host.add_child(_cube_hp_pip)
	_cube_hp_lab = Label.new()
	_cube_hp_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cube_hp_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cube_hp_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cube_hp_lab.add_theme_font_size_override("font_size", 14)
	_cube_hp_lab.add_theme_color_override("font_color", Color.WHITE)
	_cube_hp_lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	_cube_hp_lab.add_theme_constant_override("outline_size", 3)
	_cube_hp_lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cube_hp_host.add_child(_cube_hp_lab)
	## Default corner slots; `_layout_cube_stats` repositions from live icon size.
	_cube_atk_host.position = Vector2(0.0, IDLE_ICON - PIP)
	_cube_atk_host.size = Vector2(PIP, PIP)
	_cube_hp_host.position = Vector2(IDLE_ICON - PIP, IDLE_ICON - PIP)
	_cube_hp_host.size = Vector2(PIP, PIP)


func _layout_cube_stats() -> void:
	_ensure_cube_corner_pips()
	var on: bool = _cube_stats_on and not _formula_on and not _mode_tags_on and not _shrouded
	if _cube_atk_host != null:
		_cube_atk_host.visible = on
	if _cube_hp_host != null:
		_cube_hp_host.visible = on
	if not on:
		_apply_glyph_vis()
		return
	## Face band: Bag-like [skull] + bold HP only — hide stacked glyphs / dual row clutter.
	if _face != null:
		_face.visible = false
	if _ghost != null:
		_ghost.visible = false
	if _or != null:
		_or.visible = false
	if _atk_pip != null:
		_atk_pip.visible = false
	if _num != null:
		_num.visible = true
		_num.text = str(maxi(0, _cube_hp_n))
		_num.add_theme_font_size_override("font_size", 32 if not _showcase else 48)
		_num.add_theme_color_override("font_color", Color("f0e6d8"))
		_num.add_theme_color_override("font_outline_color", Color("100e0c"))
		_num.add_theme_constant_override("outline_size", 3)
		_shown = _num.text
	if _mark != null:
		## Prefer Defeat skull pip; fall back to whatever kind mark was supplied.
		if ResourceLoader.exists("res://assets/ui/icons/pips/pip_skull_s24_2x.png"):
			_mark.texture = load("res://assets/ui/icons/pips/pip_skull_s24_2x.png")
		_mark.visible = _mark.texture != null
		_mark.modulate.a = 0.95
		_layout_mark(_num.text if _num != null else str(maxi(0, _cube_hp_n)))
	if _cube_atk_lab != null:
		_cube_atk_lab.text = str(maxi(0, _cube_atk_n))
		_cube_atk_lab.pivot_offset = _cube_atk_lab.size * 0.5
	if _cube_hp_lab != null:
		_cube_hp_lab.text = str(maxi(0, _cube_hp_n))
		_cube_hp_lab.pivot_offset = _cube_hp_lab.size * 0.5
	## Pin pips to the sprite's lower corners (wheel-boss language).
	if _icon != null and _cube_atk_host != null and _cube_hp_host != null:
		var iw: float = maxf(_icon.size.x, IDLE_ICON)
		var ih: float = maxf(_icon.size.y, IDLE_ICON)
		var pip: float = 22.0 if not _showcase else 28.0
		_cube_atk_host.position = Vector2(-1.0, ih - pip + 1.0)
		_cube_atk_host.size = Vector2(pip, pip)
		_cube_hp_host.position = Vector2(iw - pip + 1.0, ih - pip + 1.0)
		_cube_hp_host.size = Vector2(pip, pip)


func _layout_atk_pip() -> void:
	if _atk_pip == null or _num == null or _num_host == null:
		return
	if _cube_stats_on:
		_atk_pip.visible = false
		return
	var show: bool = _atk_pip_on and _atk_pip.texture != null and not _formula_on and _num.visible and _num.text.strip_edges() != "" and _num.text != "—" and (_or == null or not _or.visible)
	_atk_pip.visible = show
	_num.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_num.offset_left = 0.0
	_num.offset_top = 0.0
	_num.offset_right = 0.0
	_num.offset_bottom = 0.0
	_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not show:
		_num.add_theme_color_override("font_color", _num_col)
		_num.add_theme_constant_override("outline_size", 3)
		return
	_num.add_theme_font_size_override("font_size", 22)
	_num.add_theme_color_override("font_color", Color("f0e6d8"))
	_num.add_theme_color_override("font_outline_color", Color("100e0c"))
	_num.add_theme_constant_override("outline_size", 2)
	if _ghost:
		_ghost.add_theme_font_size_override("font_size", 22)
		_ghost.add_theme_color_override("font_color", Color("f0e6d8"))
		_ghost.add_theme_constant_override("outline_size", 2)
	var host_w: float = _num_host.size.x
	var host_h: float = _num_host.size.y
	if host_w < 8.0:
		host_w = CARD_W - 14.0
	if host_h < 8.0:
		host_h = IDLE_FACE_HOST_MIN_H
	var icon := 48.0
	if _atk_pip.texture != null:
		icon = float(_atk_pip.texture.get_width())
	var left: float = (host_w - icon) * 0.5
	var top: float = (host_h - icon) * 0.5
	_atk_pip.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_atk_pip.offset_left = left
	_atk_pip.offset_top = top
	_atk_pip.offset_right = left + icon
	_atk_pip.offset_bottom = top + icon
	_atk_pip.z_index = 0
	_num.z_index = 1


func _mark_sits_beside(number_text: String) -> bool:
	var shown: String = number_text.strip_edges()
	if shown == "" or shown == "—" or shown == "-":
		return false
	return kind == "DEFEAT" or kind == "HP" or kind == "BLK" or kind == "FLEE"


func _layout_mark(number_text: String) -> void:
	if _mark == null:
		return
	var beside: bool = _mark_sits_beside(number_text)
	## Idle marks track the +50% face glyph scale when glyphs are off (petrify countdown, etc.).
	var s: float = 1.5 if not _showcase else 1.0
	if beside:
		_mark.offset_left = -40.0 * s
		_mark.offset_top = -16.0 * s
		_mark.offset_right = -8.0 * s
		_mark.offset_bottom = 16.0 * s
	else:
		_mark.offset_left = -18.0 * s
		_mark.offset_top = -18.0 * s
		_mark.offset_right = 18.0 * s
		_mark.offset_bottom = 18.0 * s


func set_rim_glow(on: bool) -> void:
	_rim_glow = on
	_apply_style(_hot)


func set_draft_glow(on: bool) -> void:
	## Gate / door offer may still pass true (THE SHINY). Hotbar Brand New /
	## uncollected callers must pass false — matte plates, no pulse/halo.
	_glow = on
	set_process(_want_process())
	if not on and not _playable and not _aura and not _danger:
		_glow_t = 0.0
		if not spent:
			modulate = Color.WHITE
	## Wave 2 Batch C-2: keep the face number (e.g. "2") above the gold selection outline.
	if _num_host != null:
		_num_host.z_index = 24 if on else 0
	if _num != null:
		_num.z_index = 25 if on else 1
	_apply_style(_hot)


func set_log_focus(on: bool) -> void:
	_log_focus = on
	set_process(_want_process())
	if not on and not _glow and not _playable and not _aura and not _danger:
		_glow_t = 0.0
		if not spent:
			modulate = Color.WHITE
	_apply_style(_hot)


## Warm wax-seal glint for items that still pay first-time Will if brought home.
## Subtle — never the keyword golden blink aura.
func set_will_save_glint(on: bool) -> void:
	if on == _will_save_glint:
		return
	_will_save_glint = on
	if on and _will_glint_tex == null:
		var path := "res://assets/dungeon/home/overlays/wax_seal.png"
		if ResourceLoader.exists(path):
			_will_glint_tex = load(path) as Texture2D
	if on:
		set_process(true)
	queue_redraw()


func set_will_keep_shimmer(on: bool) -> void:
	if on == _will_keep_shimmer:
		return
	_will_keep_shimmer = on
	if on:
		set_process(true)
	queue_redraw()


func set_aura(on: bool) -> void:
	## Compat shim — overloaded ember becomes READY role.
	set_aura_role(AURA_READY if on else AURA_OFF)


func set_aura_role(role: String) -> void:
	## READY / WARN / CHOICE / "" — one aura at a time (caller applies priority).
	var next: String = role.strip_edges().to_lower()
	if next != AURA_READY and next != AURA_WARN and next != AURA_CHOICE:
		next = AURA_OFF
	_aura_role = next
	_aura = next == AURA_READY
	if next == AURA_READY:
		_start_ready_pulse()
	else:
		_stop_ready_pulse()
	set_process(_want_process())
	if next == AURA_OFF and not _glow and not _playable and not _log_focus and not _danger and not _toss_pick:
		_glow_t = 0.0
		if not spent and not _petrified:
			modulate = Color.WHITE
	_apply_style(_hot)
	queue_redraw()


func _start_ready_pulse() -> void:
	if _aura_pulse_tw != null and is_instance_valid(_aura_pulse_tw):
		return
	_glow_t = 0.0


func _stop_ready_pulse() -> void:
	if _aura_pulse_tw != null and is_instance_valid(_aura_pulse_tw):
		_aura_pulse_tw.kill()
		_aura_pulse_tw = null


func set_upgrade_offer(on: bool) -> void:
	_upgrade_offer = on
	set_process(true)
	if not on and _hot:
		_apply_style(true)
	queue_redraw()


func set_offer_pick(on: bool) -> void:
	## Cube's two snacks. Stronger than a static CHOICE ring so they read as "these two".
	_offer_pick = on and not spent
	if _offer_pick:
		_offer_dim = false
		_sync_offer_veil()
		if _aura_role != AURA_WARN:
			set_aura_role(AURA_CHOICE)
	set_process(true)
	_apply_style(_hot)
	queue_redraw()


func set_offer_dim(on: bool) -> void:
	## Cube feed only. Does not grey via set_selector_dim (Look H / FX cleanup keep that a no-op).
	_offer_dim = on and not _offer_pick and not spent
	if not spent and not _petrified and not _offer_dim:
		modulate = Color.WHITE
	_sync_offer_veil()
	_apply_style(_hot)
	queue_redraw()


func _sync_offer_veil() -> void:
	if not _offer_dim:
		if _offer_veil != null:
			_offer_veil.visible = false
		return
	if _offer_veil == null:
		_offer_veil = ColorRect.new()
		_offer_veil.name = "CubeOfferDim"
		_offer_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_offer_veil.color = Color(0.07, 0.06, 0.05, 0.58)
		_offer_veil.z_index = 18
		_offer_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_overlay_host().add_child(_offer_veil)
	_offer_veil.visible = true


func set_toss_pick(on: bool) -> void:
	_toss_pick = on
	if on:
		_playable = true
		# Migrate toss-pick toward CHOICE language (Direction A).
		if _aura_role != AURA_WARN:
			set_aura_role(AURA_CHOICE)
	set_process(_want_process())
	if not on and not _glow and not _playable and not _aura and not _log_focus and not _danger:
		_glow_t = 0.0
		if not spent:
			modulate = Color.WHITE
	_apply_style(_hot)


func set_waiting_entry(on: bool) -> void:
	if on:
		if not _waiting_entry:
			_wait_base_y = position.y
		_waiting_entry = true
		z_index = 22
		pivot_offset = size * 0.5
	else:
		if _waiting_entry:
			position.y = _wait_base_y
			rotation = 0.0
		_waiting_entry = false
		z_index = 0
		if not _hot and not _playable:
			scale = Vector2.ONE
	set_process(_want_process())
	queue_redraw()


## Full-hand offer: sit at `at` and bob until the player throws something away.
## Repeat calls with the same anchor leave the bob alone.
func park_waiting(at: Vector2, sz: Vector2) -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	anchor_right = 0.0
	anchor_bottom = 0.0
	size = sz
	pivot_offset = sz * 0.5
	var same: bool = _waiting_entry and absf(position.x - at.x) < 0.5 and absf(_wait_base_y - at.y) < 0.5
	if not same:
		position = at
		_wait_base_y = at.y
		rotation = 0.0
	_waiting_entry = true
	z_index = 22
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(_want_process())
	queue_redraw()


func set_danger(on: bool) -> void:
	## Toll at 1, Spinning Top at 6, and Slice 3 self-HP-cost lethal. Hex uses mint instead.
	_danger = on
	if on:
		_hex_good = false
	set_process(_want_process())
	if not on and not _glow and not _playable and not _aura and not _log_focus:
		_glow_t = 0.0
		if not spent:
			modulate = Color.WHITE
	_apply_style(_hot)


## Slice 3: blinking skull when using this card spends the last HP (no confirm modal).
func set_lethal_skull(on: bool) -> void:
	_lethal_skull = on
	if not on:
		if _lethal_skull_tex != null:
			_lethal_skull_tex.visible = false
		return
	if _lethal_skull_tex == null:
		_lethal_skull_tex = TextureRect.new()
		_lethal_skull_tex.name = "LethalSkull"
		_lethal_skull_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lethal_skull_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_lethal_skull_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_lethal_skull_tex.texture_filter = TEXTURE_FILTER_NEAREST
		_lethal_skull_tex.custom_minimum_size = Vector2(22, 22)
		_lethal_skull_tex.size = Vector2(22, 22)
		_lethal_skull_tex.z_index = 8
		const PIP_SKULL := "res://assets/ui/icons/pips/pip_skull_hp_s24_2x.png"
		if ResourceLoader.exists(PIP_SKULL):
			_lethal_skull_tex.texture = load(PIP_SKULL) as Texture2D
		_overlay_host().add_child(_lethal_skull_tex)
	var face_w: float = SHOW_W if _showcase else CARD_W
	_lethal_skull_tex.position = Vector2(maxf(4.0, face_w - 26.0), 4.0)
	_lethal_skull_tex.visible = true
	set_process(_want_process())


func set_hex_good(on: bool) -> void:
	## Hex@1 mint payoff — never shares Toll's crimson.
	_hex_good = on
	if on:
		_danger = false
		set_num_color(COL_HEX_GOOD)
	set_process(_want_process())
	_apply_style(_hot)
	queue_redraw()


func set_passive_icons(plus_tex: Texture2D, ban_tex: Texture2D, on: bool) -> void:
	if _plus != null:
		_plus.texture = plus_tex
		_plus.visible = on and plus_tex != null and not _formula_on
		_plus.modulate = Color("e07a7a")
	if _ban != null:
		_ban.texture = ban_tex
		_ban.visible = on and ban_tex != null and not _formula_on
		_ban.modulate = Color("e8c36a")


func set_guarding(on: bool) -> void:
	_guarding = on
	_sync_lock_shade()
	_tween_sink(false)
	_tick_shimmer()


func set_playable(on: bool) -> void:
	_playable = on and (not spent or _toss_pick)
	set_process(true)
	_sync_lock_shade()
	_apply_style(_hot)
	_tween_sink(false)
	_tick_shimmer()


func set_condition_unplayable(on: bool) -> void:
	_condition_unplayable = on and not _showcase
	_sync_hatch()


func set_cancel_pick(on: bool) -> void:
	_cancel_pick = on
	if not on:
		_cancel_corner = false
	_ensure_cancel_mark()
	_place_cancel_mark()
	if _cancel_disc != null:
		_cancel_disc.visible = on
	if _cancel_x != null:
		_cancel_x.visible = on
	queue_redraw()


## Wastebasket: queued discard seat — crimson rim, pop-scale lift, discard badge, × unselect cue.
func set_waste_selected(on: bool) -> void:
	var want: bool = on and not spent
	if want == _waste_selected:
		_sync_waste_markers()
		## Keep the popped scale even if hotbar refresh rewrote scale.
		if want:
			pivot_offset = Vector2(size.x * 0.5, size.y * 0.85)
			scale = Vector2(1.07, 1.07)
		return
	if want:
		_waste_selected = true
		z_index = maxi(z_index, 12)
		## Pop + slight upward feel via scale from bottom-biased pivot.
		pivot_offset = Vector2(size.x * 0.5, size.y * 0.85)
		scale = Vector2(1.07, 1.07)
		tooltip_text = "Click again to unselect"
		if _aura_role != AURA_WARN:
			_glow_t = 0.0
	else:
		_waste_selected = false
		tooltip_text = ""
		pivot_offset = size * 0.5
		if not _waiting_entry and not _hot and not _playable:
			scale = Vector2.ONE
		if z_index == 12:
			z_index = 0
	_sync_waste_markers()
	set_process(_want_process())
	_apply_style(_hot)
	queue_redraw()


func is_waste_selected() -> bool:
	return _waste_selected


func _sync_waste_markers() -> void:
	if not _waste_selected:
		if _waste_badge != null:
			_waste_badge.visible = false
		if _waste_unselect != null:
			_waste_unselect.visible = false
		return
	_ensure_waste_markers()
	if _waste_badge != null:
		_waste_badge.visible = true
	if _waste_unselect != null:
		_waste_unselect.visible = true
	_place_waste_markers()


func _ensure_waste_markers() -> void:
	if _waste_badge != null and _waste_unselect != null:
		return
	var host: Control = _overlay_host()
	if _waste_badge == null:
		_waste_badge = TextureRect.new()
		_waste_badge.name = "WasteDiscardBadge"
		_waste_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_waste_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_waste_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_waste_badge.texture_filter = TEXTURE_FILTER_NEAREST
		_waste_badge.z_index = 26
		if ResourceLoader.exists(WASTE_DISCARD_ICON):
			_waste_badge.texture = load(WASTE_DISCARD_ICON) as Texture2D
		host.add_child(_waste_badge)
	if _waste_unselect == null:
		_waste_unselect = Label.new()
		_waste_unselect.name = "WasteUnselect"
		_waste_unselect.text = "×"
		_waste_unselect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_waste_unselect.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_waste_unselect.add_theme_font_size_override("font_size", 18)
		_waste_unselect.add_theme_color_override("font_color", Color("f0e6d8"))
		_waste_unselect.add_theme_color_override("font_outline_color", Color("100e0c"))
		_waste_unselect.add_theme_constant_override("outline_size", 4)
		_waste_unselect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_waste_unselect.z_index = 27
		_waste_unselect.tooltip_text = "Click again to unselect"
		host.add_child(_waste_unselect)
	if not resized.is_connected(_place_waste_markers):
		resized.connect(_place_waste_markers)
	_place_waste_markers()


func _place_waste_markers() -> void:
	if _waste_badge == null and _waste_unselect == null:
		return
	var face_w: float = SHOW_W if _showcase else CARD_W
	if _waste_badge != null:
		_waste_badge.size = Vector2(28, 28)
		_waste_badge.position = Vector2(4.0, 4.0)
	if _waste_unselect != null:
		_waste_unselect.size = Vector2(22, 22)
		_waste_unselect.position = Vector2(maxf(4.0, face_w - 26.0), 2.0)


func set_cancel_corner(on: bool) -> void:
	## Top-right X while Look H mode panel is open (starter seat only).
	_cancel_corner = on and _cancel_pick
	_place_cancel_mark()
	queue_redraw()


func set_selector_dim(on: bool) -> void:
	## Flag still marks "this seat is not a legal pick" for cancel / pulse skips.
	## Do not grey or vignette it — CHOICE aura on the legal seats is the tell.
	_selector_dim = on
	if not spent and not _petrified:
		modulate = Color.WHITE
	_sync_hatch()
	_tween_sink(false)
	_apply_style(_hot)
	_sync_selector_veil()
	queue_redraw()


func _sync_selector_veil() -> void:
	if _selector_veil != null:
		_selector_veil.visible = false


func _draw_selector_veil() -> void:
	pass


## Look H superseded in-chrome tags. Always clear; ignore `rows`.
func set_mode_tags(_rows: Array = []) -> void:
	_mode_tag_rows.clear()
	_mode_tags_on = false
	if _mode_tag_box != null:
		for child in _mode_tag_box.get_children():
			_mode_tag_box.remove_child(child)
			child.queue_free()
		_mode_tag_box.visible = false
		_mode_tag_box.custom_minimum_size = Vector2.ZERO
	if _icon != null and not _showcase:
		_icon.custom_minimum_size = _idle_icon_size()
	if _num_host != null and not _showcase:
		_num_host.visible = true
		_num_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_num_host.custom_minimum_size = Vector2(CARD_W - 14.0, IDLE_FACE_HOST_MIN_H)
	_place_cancel_mark()
	queue_redraw()


func _ensure_cancel_mark() -> void:
	if _cancel_disc != null and _cancel_x != null:
		return
	var host: Control = _overlay_host()
	_cancel_disc = ColorRect.new()
	_cancel_disc.name = "CancelDisc"
	_cancel_disc.color = Color("100e0c", 0.72)
	_cancel_disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cancel_disc.z_index = 24
	_cancel_disc.visible = false
	host.add_child(_cancel_disc)
	_cancel_x = TextureRect.new()
	_cancel_x.name = "CancelX"
	_cancel_x.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cancel_x.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cancel_x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cancel_x.texture_filter = TEXTURE_FILTER_NEAREST
	_cancel_x.z_index = 25
	var x_path := "res://assets/ui/map/map_close_x_normal.png"
	if ResourceLoader.exists(x_path):
		_cancel_x.texture = load(x_path) as Texture2D
	_cancel_x.visible = false
	host.add_child(_cancel_x)
	_place_cancel_mark()
	if not resized.is_connected(_place_cancel_mark):
		resized.connect(_place_cancel_mark)


func _place_cancel_mark() -> void:
	if _cancel_disc == null or _cancel_x == null:
		return
	## Look H mode choose: X top-right on the starter. Hand pick / wheel: centered.
	if _cancel_corner and not _showcase:
		_cancel_disc.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_cancel_disc.offset_left = -28.0
		_cancel_disc.offset_top = 4.0
		_cancel_disc.offset_right = -4.0
		_cancel_disc.offset_bottom = 28.0
		_cancel_x.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_cancel_x.offset_left = -26.0
		_cancel_x.offset_top = 6.0
		_cancel_x.offset_right = -6.0
		_cancel_x.offset_bottom = 26.0
	else:
		_cancel_disc.set_anchors_preset(Control.PRESET_CENTER)
		_cancel_disc.offset_left = -22.0
		_cancel_disc.offset_top = -22.0
		_cancel_disc.offset_right = 22.0
		_cancel_disc.offset_bottom = 22.0
		_cancel_x.set_anchors_preset(Control.PRESET_CENTER)
		_cancel_x.offset_left = -20.0
		_cancel_x.offset_top = -20.0
		_cancel_x.offset_right = 20.0
		_cancel_x.offset_bottom = 20.0


func _process(delta: float) -> void:
	if _decay_warn and _decay_spread_t < DECAY_SPREAD_SEC:
		_decay_spread_t = minf(DECAY_SPREAD_SEC, _decay_spread_t + delta)
		_sync_decay_rot()
	if _junkie_flash > 0.0:
		_junkie_flash = maxf(0.0, _junkie_flash - delta * 1.6)
		queue_redraw()
	_shimmer_clock += delta
	if _waiting_entry:
		_tick_waiting_hover()
	# Attack/slash heavy: pause shimmer and breathe so the hotbar does not
	# compete with the banner. Active sai/marble item FX still tick.
	if FX_BUDGET.hold_low_priority_idles() and not _sai_busy and not _marble_busy and _junkie_flash <= 0.0 and not _waiting_entry:
		return
	if _glow or _aura or _aura_role != AURA_OFF or _log_focus or _danger or _hex_good or _hot or _toss_pick or _offer_pick or _upgrade_offer or _gaze_warn or _decay_warn or _decay_link or _decay_solo or _gaze_entry or _junkie_kept_on or _junkie_on or _waste_selected or _will_save_glint or _will_keep_shimmer or _lethal_skull:
		_glow_t += delta
		_style_wait -= delta
		if _style_wait <= 0.0:
			_style_wait = 0.05
			_apply_style(_hot)
		if _will_save_glint or _will_keep_shimmer:
			queue_redraw()
		if _lethal_skull and _lethal_skull_tex != null and _lethal_skull_tex.visible:
			var blink: float = 0.45 + 0.55 * absf(sin(_glow_t * TAU / 0.55))
			_lethal_skull_tex.modulate = Color(1.0, 0.92, 0.88, blink)
	elif _cube_boss_plate():
		## Keep the outer Boss danger rim breathing without rewriting the plate every frame.
		_style_wait -= delta
		if _style_wait <= 0.0:
			_style_wait = 0.08
			queue_redraw()
	_tick_shimmer()
	_tick_breathe()
	_place_fx()


## A few plain words under the picture for new players ("3 Attack, or 1 and Keep").
## "" hides them. Never on draft or soup plates (they show the full Ability) or while
## the card is shrouded (the words would name it).
func set_words(text: String) -> void:
	_words_text = text.strip_edges()
	_sync_words()


func _words_on() -> bool:
	return _words_text != "" and not _showcase and not _shrouded


func _idle_icon_size() -> Vector2:
	var side: float = IDLE_ICON - WORDS_H if _words_on() else IDLE_ICON
	return Vector2(side, side)


func _sync_words() -> void:
	if _col == null or _icon == null:
		return
	var on: bool = _words_on()
	if on and _words == null:
		_words = Label.new()
		_words.name = "NewPlayerWords"
		_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_words.autowrap_mode = TextServer.AUTOWRAP_OFF
		_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_words.clip_text = true
		_words.custom_minimum_size = Vector2(CARD_W - 14.0, WORDS_H)
		_words.add_theme_font_size_override("font_size", 11)
		_words.add_theme_color_override("font_color", Color("f0e6d8"))
		_words.add_theme_color_override("font_outline_color", Color("100e0c"))
		_words.add_theme_constant_override("outline_size", 3)
		_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_col.add_child(_words)
		_col.move_child(_words, _icon.get_index() + 1)
	if _words != null:
		_words.text = _words_text
		_words.visible = on
	if not _showcase:
		_icon.custom_minimum_size = _idle_icon_size()


func set_formula(bb: String) -> void:
	_formula = bb


func show_formula(on: bool) -> void:
	## Shrouded cards never show Shift equation — that would identify them.
	if _shrouded:
		_formula_on = false
		if _eq != null:
			_eq.visible = false
		_sync_shroud_vis()
		return
	## Draft / soup showcase already shows Ability under the face glyphs.
	## Hover / Shift must not inject a second text block (explainer) on top.
	if on and has_showcase_ability():
		on = false
	_formula_on = on and _formula != ""
	if _eq == null:
		return
	_eq.text = "[center]%s[/center]" % _formula
	_eq.visible = _formula_on
	var or_on: bool = _or_parts(_shown).size() == 2
	_num.visible = not _formula_on and _shown != "" and not or_on
	if _or:
		_or.visible = not _formula_on and or_on
	if _plus != null:
		_plus.visible = (not _formula_on) and _plus.texture != null
	if _ban != null:
		_ban.visible = (not _formula_on) and _ban.texture != null
	_ghost.visible = not _formula_on
	if _mark != null:
		var beside: bool = kind == "DEFEAT" and _shown.is_valid_int()
		_mark.visible = (not _formula_on) and _mark.texture != null and (_shown == "" or beside)
	_layout_atk_pip()
	_layout_cube_stats()
	_apply_glyph_vis()


func _dissolve(old_s: String, new_s: String) -> void:
	_ghost.text = old_s
	_ghost.position = Vector2.ZERO
	_ghost.scale = Vector2.ONE
	_ghost.modulate = Color(1, 1, 1, 1)
	_num.text = new_s
	_num.modulate = Color(1, 1, 1, 0)
	_shown = new_s
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_ghost, "modulate:a", 0.0, 0.2)
	tw.tween_property(_ghost, "position:y", -18.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_ghost, "scale", Vector2(1.18, 1.18), 0.2)
	tw.tween_property(_num, "modulate:a", 1.0, 0.18).set_delay(0.05)


func toss(slow: bool = false) -> void:
	var start: Vector2 = global_position
	var host: Node = get_tree().root
	reparent(host, true)
	global_position = start
	z_index = 80
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_meta("tossing", true)
	var frames: Array = DUNGEON_ART.new().fx_frames("defeat_poof")
	var spr: AnimatedSprite2D = FX_ONESHOT.play(host, frames, get_global_rect().get_center(), 3.0, 14.0, false, 81)
	if spr:
		spr.modulate = Color("d2b48c")
	var dur: float = 1.15 if slow else 0.5
	var tw := create_tween()
	tw.set_parallel(true)
	var side: float = 1.0 if randf() > 0.5 else -1.0
	tw.tween_property(self, "global_position", start + Vector2(side * 260.0, -210.0), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation", side * 1.35, dur)
	tw.tween_property(self, "modulate:a", 0.0, dur)
	tw.finished.connect(queue_free, CONNECT_ONE_SHOT)
	await _await_bound_tween(tw)
	if is_instance_valid(self):
		queue_free()


func take_value_edge() -> Dictionary:
	if not _edge_on:
		return {}
	_edge_on = false
	return {"old": _edge_old, "new": _edge_new}


func mark_became_legal(now: bool) -> bool:
	if not _legal_known:
		_legal_known = true
		_legal_now = now
		return false
	var rose: bool = now and not _legal_now
	_legal_now = now
	return rose


func play_update_pulse(tone: String, delay: float = 0.0) -> void:
	## Shared hotbar reaction: tint, lift, settle. Toll is larger.
	if _showcase or _shrouded or _waiting_entry:
		return
	if _pulse_tw != null and is_instance_valid(_pulse_tw):
		_pulse_tw.kill()
	var tw := create_tween()
	_pulse_tw = tw
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_callback(_run_update_pulse.bind(tone))


func _run_update_pulse(tone: String) -> void:
	if not is_instance_valid(self) or _showcase or _shrouded or _waiting_entry:
		return
	# PR-A #26: number roll nudge, ring ripple, 1.12 pop; tone colours preserved.
	var lift := 6.0
	var pop := 1.12
	var up := 0.06
	var down := 0.08
	var tint := Color(0.62, 0.82, 1.0) # ice-blue = Block default
	match tone:
		"bad":
			tint = Color(1.0, 0.55, 0.55) # red = Attack
		"mint":
			tint = Color(0.70, 0.96, 0.82) # green = Heal
		"light":
			tint = Color(0.70, 0.96, 0.82)
			lift = 3.0
			pop = 1.06
		"toll":
			tint = Color(0.86, 0.22, 0.22)
			lift = 12.0
			pop = 1.14
			up = 0.08
			down = 0.12
		_:
			tint = Color(0.62, 0.82, 1.0)
	var base := position
	var old_pivot := pivot_offset
	pivot_offset = size * 0.5
	# Number roll tick (old→new feel).
	if _num != null and _num.visible and not JUICE.reduce_motion_on(self):
		var ntw := create_tween()
		ntw.tween_property(_num, "position:y", _num.position.y - 4.0, 0.05)
		ntw.tween_property(_num, "position:y", _num.position.y, 0.08)
	var tw := create_tween()
	_pulse_tw = tw
	tw.tween_property(self, "position", base + Vector2(0, -lift), up).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "scale", Vector2(pop, pop), up).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "modulate", tint, up * 0.45)
	tw.tween_property(self, "position", base, down).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "scale", Vector2.ONE, down).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "modulate", Color.WHITE, down)
	tw.finished.connect(_end_update_pulse.bind(old_pivot), CONNECT_ONE_SHOT)
	# Ring ripple (procedural circle burst).
	if not JUICE.reduce_motion_on(self):
		_spawn_pulse_ring(tint)


func _end_update_pulse(old_pivot: Vector2) -> void:
	if not is_instance_valid(self):
		return
	pivot_offset = old_pivot
	scale = Vector2.ONE
	if _petrified and not _petrify_dummy:
		modulate = Color.WHITE
	elif spent:
		modulate = Color(0.86, 0.84, 0.80, 1.0)
	else:
		modulate = Color.WHITE


func bounce() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.12, 1.12), 0.08)
	tw.tween_property(self, "scale", Vector2.ONE, 0.12)


func play_draft_pick_seal() -> void:
	## Wax press on a chosen draft card, then hold the still seal.
	_ensure_draft_stamp_fx()
	_draft_stamp_fx.visible = true
	_place_draft_fx()
	var sc: float = _draft_stamp_fx.scale.x
	_draft_stamp_fx.play("press")
	_cue_draft_pick_seal()
	if not _draft_stamp_fx.animation_finished.is_connected(_on_draft_press_done):
		_draft_stamp_fx.animation_finished.connect(_on_draft_press_done, CONNECT_ONE_SHOT)
	if JUICE.reduce_motion_on(self):
		_draft_stamp_fx.rotation = 0.0
		_draft_stamp_fx.scale = Vector2(sc, sc)
		return
	_draft_stamp_fx.rotation = deg_to_rad(-16.0)
	_draft_stamp_fx.scale = Vector2(sc * 1.7, sc * 1.7)
	pivot_offset = size * 0.5
	var slam := JUICE_UI.process_tween(self)
	if slam != null:
		slam.set_parallel(true)
		slam.tween_property(_draft_stamp_fx, "scale", Vector2(sc, sc), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		slam.tween_property(_draft_stamp_fx, "rotation", 0.0, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var rest: Vector2 = _rest_scale if _rest_scale != Vector2.ZERO else Vector2.ONE
	var card_tw := JUICE_UI.process_tween(self)
	if card_tw != null:
		card_tw.tween_property(self, "scale", Vector2(rest.x * 1.10, rest.y * 0.86), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		card_tw.tween_property(self, "scale", rest * 1.05, 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		card_tw.tween_property(self, "scale", rest, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func show_draft_leftbehind() -> void:
	## Grey X on a leftover draft card (the ones not taken).
	_ensure_draft_stamp_fx()
	_draft_stamp_fx.visible = true
	_draft_stamp_fx.play("left")
	_place_draft_fx()
	if JUICE.reduce_motion_on(self):
		return
	var sc: float = _draft_stamp_fx.scale.x
	_draft_stamp_fx.scale = Vector2(sc * 0.55, sc * 0.55)
	var tw := JUICE_UI.process_tween(self)
	if tw != null:
		tw.tween_property(_draft_stamp_fx, "scale", Vector2(sc, sc), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_recycle_return() -> void:
	## Tiny card sliding left — Recycler copy coming back onto the hotbar.
	## PR-A #28: arc fly with 360° flip + landing squash.
	_ensure_recycle_return_fx()
	_recycle_return_fx.visible = true
	_recycle_return_fx.play("return")
	_place_draft_fx()
	if not _recycle_return_fx.animation_finished.is_connected(_on_recycle_return_done):
		_recycle_return_fx.animation_finished.connect(_on_recycle_return_done, CONNECT_ONE_SHOT)
	if JUICE.reduce_motion_on(self):
		return
	pivot_offset = size * 0.5
	var start := position
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_method(
		func(t: float) -> void:
			var peak := start + Vector2(-40.0, -36.0)
			var endp := start
			position = JUICE.bezier2(start + Vector2(48, -8), peak, endp, t)
			rotation = lerpf(-TAU, 0.0, t)
			var sq: float = 1.0 + 0.12 * sin(t * PI)
			scale = Vector2(sq, 1.0 / sq),
		0.0, 1.0, 0.36
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void:
		rotation = 0.0
		scale = _rest_scale if _rest_scale != Vector2.ZERO else Vector2.ONE
		position = start
	)


func clear_draft_stamp() -> void:
	if _draft_stamp_fx:
		_draft_stamp_fx.visible = false
		_draft_stamp_fx.stop()
	if _recycle_return_fx:
		_recycle_return_fx.visible = false
		_recycle_return_fx.stop()


func _on_draft_press_done() -> void:
	if _draft_stamp_fx == null or not is_instance_valid(_draft_stamp_fx):
		return
	_draft_stamp_fx.play("seal")


func _on_recycle_return_done() -> void:
	if _recycle_return_fx == null or not is_instance_valid(_recycle_return_fx):
		return
	_recycle_return_fx.visible = false


func _ensure_draft_stamp_fx() -> void:
	if _draft_stamp_fx != null:
		return
	_draft_stamp_fx = AnimatedSprite2D.new()
	_draft_stamp_fx.name = "DraftStampFx"
	_draft_stamp_fx.centered = true
	_draft_stamp_fx.texture_filter = TEXTURE_FILTER_NEAREST
	_draft_stamp_fx.z_index = 12
	_draft_stamp_fx.visible = false
	_draft_stamp_fx.sprite_frames = _draft_stamp_frames()
	add_child(_draft_stamp_fx)
	if not resized.is_connected(_place_draft_fx):
		resized.connect(_place_draft_fx)


func _ensure_recycle_return_fx() -> void:
	if _recycle_return_fx != null:
		return
	_recycle_return_fx = AnimatedSprite2D.new()
	_recycle_return_fx.name = "RecycleReturnFx"
	_recycle_return_fx.centered = true
	_recycle_return_fx.texture_filter = TEXTURE_FILTER_NEAREST
	_recycle_return_fx.z_index = 13
	_recycle_return_fx.visible = false
	_recycle_return_fx.sprite_frames = _recycle_return_frames()
	add_child(_recycle_return_fx)
	if not resized.is_connected(_place_draft_fx):
		resized.connect(_place_draft_fx)


func _place_draft_fx() -> void:
	var sc: float = 4.0 if _showcase else 2.0
	var half: float = 8.0 * sc
	if _draft_stamp_fx != null:
		_draft_stamp_fx.scale = Vector2(sc, sc)
		var anim: String = _draft_stamp_fx.animation
		if anim == "left":
			_draft_stamp_fx.position = size * 0.5
		else:
			_draft_stamp_fx.position = Vector2(size.x - half - 6.0, size.y - half - 6.0)
	if _recycle_return_fx != null:
		_recycle_return_fx.scale = Vector2(sc, sc)
		_recycle_return_fx.position = size * 0.5


func _draft_stamp_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	## 4 frames at 0.056s each (~30% faster than the old 0.08s).
	_add_once(sf, "press", "res://assets/ui/draft/pick_seal_press_f%d.png", 4, 1.0 / 0.056)
	_add_still(sf, "seal", "res://assets/ui/draft/pick_seal.png")
	_add_still(sf, "left", "res://assets/ui/draft/draft_leftbehind.png")
	return sf


func _cue_draft_pick_seal() -> void:
	if not is_inside_tree():
		return
	var main: Node = get_tree().root.get_node_or_null("Main")
	if main == null:
		return
	var sfx = main.get("sfx")
	if sfx != null and sfx.has_method("play_event"):
		sfx.play_event(&"ui.draft_pick_seal")


func _recycle_return_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	_add_once(sf, "return", "res://assets/ui/draft/recycle_return_f%d.png", 4, 1.0 / 0.08)
	return sf


func play_recycle_tick() -> void:
	## Louder countdown punch when Recycler decrements on a discard.
	## PR-A #28: countdown pip pop with 1.2 overshoot.
	pivot_offset = size * 0.5
	z_index = 42
	var face: int = 48 if _showcase else 32
	if _num != null and _num.visible:
		_num.add_theme_font_size_override("font_size", 56 if _showcase else 52)
		_num.add_theme_constant_override("outline_size", 8)
		_num.add_theme_color_override("font_outline_color", Color("100e0c"))
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.2, 1.2), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if _num != null and _num.visible:
			_num.add_theme_font_size_override("font_size", face)
			_num.add_theme_constant_override("outline_size", 4)
	)
	tw.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		z_index = 0
	)


func cancel_hotbar_motion() -> void:
	## Grid seats own layout. Kill in-flight lift/pulse/clack before reparent.
	if _abacus_clack_tw != null and is_instance_valid(_abacus_clack_tw):
		_abacus_clack_tw.kill()
	_abacus_clack_tw = null
	if _pulse_tw != null and is_instance_valid(_pulse_tw):
		_pulse_tw.kill()
	_pulse_tw = null
	scale = Vector2.ONE
	rotation = 0.0


func play_abacus_bead_clack() -> void:
	## Bead tick while Abacus sits in a hotbar cell.
	## Never tween position or pivot: `_sync_hotbar` reparents on the same
	## item-use, and a live position tween slides the plate off its seat.
	if _showcase or _shrouded or _waiting_entry:
		return
	if _abacus_clack_tw != null and is_instance_valid(_abacus_clack_tw):
		_abacus_clack_tw.kill()
	scale = Vector2.ONE
	var ice := Color(0.62, 0.82, 1.0)
	if JUICE.reduce_motion_on(self):
		if _num != null and _num.visible:
			var ntw := create_tween()
			_abacus_clack_tw = ntw
			ntw.tween_property(_num, "modulate", ice, 0.04)
			ntw.tween_property(_num, "modulate", Color.WHITE, 0.08)
		return
	var tw := create_tween()
	_abacus_clack_tw = tw
	tw.tween_property(self, "scale", Vector2(1.08, 1.08), 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _num != null and _num.visible:
		tw.parallel().tween_property(_num, "modulate", ice, 0.05)
	tw.tween_property(self, "scale", Vector2.ONE, 0.10)
	if _num != null and _num.visible:
		tw.parallel().tween_property(_num, "modulate", Color.WHITE, 0.10)
	tw.finished.connect(func() -> void:
		if not is_instance_valid(self):
			return
		scale = Vector2.ONE
		if _num != null:
			_num.modulate = Color.WHITE
	, CONNECT_ONE_SHOT)


func play_exhaustion_fatigue() -> void:
	## Brief violet-ash shudder when Exhaustion drops into the hand.
	if _showcase or _shrouded or _waiting_entry:
		return
	pivot_offset = size * 0.5
	var ash := Color(0.55, 0.48, 0.62)
	if JUICE.reduce_motion_on(self):
		modulate = ash
		var rtw := create_tween()
		rtw.tween_property(self, "modulate", Color.WHITE, 0.12)
		return
	var base := position
	var tw := create_tween()
	tw.tween_property(self, "modulate", ash, 0.05)
	tw.parallel().tween_property(self, "position", base + Vector2(3, 1), 0.05)
	tw.tween_property(self, "position", base + Vector2(-3, 0), 0.05)
	tw.tween_property(self, "position", base + Vector2(2, 1), 0.05)
	tw.tween_property(self, "position", base, 0.06)
	tw.parallel().tween_property(self, "modulate", Color.WHITE, 0.08)


func play_keep_settle() -> void:
	## Clear Keep bounce-back into the hotbar slot after Exhaustion resolves.
	if _showcase or _shrouded or _waiting_entry:
		return
	pivot_offset = size * 0.5
	if JUICE.reduce_motion_on(self):
		bounce()
		return
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.16, 1.16), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func play_toll_zero() -> void:
	pivot_offset = size * 0.5
	z_index = 90
	if _num:
		_num.visible = true
		_num.modulate = Color.WHITE
		_num.text = "1"
		_shown = "1"
		_num.add_theme_font_size_override("font_size", 56)
		_num.add_theme_color_override("font_color", Color("f3e6ff"))
		_num.add_theme_color_override("font_outline_color", Color("3a1460"))
		_num.add_theme_constant_override("outline_size", 6)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.42, 1.42), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _await_bound_tween(tw)
	if _num:
		_dissolve("1", "0")
		_num.add_theme_font_size_override("font_size", 64)
		_num.add_theme_color_override("font_color", Color("d4a0ff"))
	_spawn_toll_burst()
	tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate", Color(0.78, 0.42, 1.0), 0.10)
	tw.tween_property(self, "scale", Vector2(1.55, 1.55), 0.16)
	await _await_bound_tween(tw)
	tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate", Color.WHITE, 0.22)
	tw.tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _await_bound_tween(tw)
	z_index = 0
	if _num:
		_num.add_theme_font_size_override("font_size", 26)
		_num.add_theme_color_override("font_color", _num_col)
		_num.add_theme_color_override("font_outline_color", Color("100e0c"))
		_num.add_theme_constant_override("outline_size", 3)


func _spawn_toll_burst() -> void:
	var host: Control = Control.new()
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.z_index = 20
	add_child(host)
	for i in range(3):
		var ring := ColorRect.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.color = Color(0.55, 0.18, 0.92, 0.55 - i * 0.12)
		var pad := 8.0 + float(i) * 10.0
		ring.size = size + Vector2(pad * 2.0, pad * 2.0)
		ring.position = Vector2(-pad, -pad)
		ring.pivot_offset = ring.size * 0.5
		host.add_child(ring)
		var tw := ring.create_tween()
		tw.set_parallel(true)
		tw.tween_property(ring, "scale", Vector2(2.4 + i * 0.35, 2.4 + i * 0.35), 0.42).set_delay(i * 0.05)
		tw.tween_property(ring, "modulate:a", 0.0, 0.42).set_delay(i * 0.05)
	var fade := host.create_tween()
	fade.tween_interval(0.55)
	fade.tween_callback(host.queue_free)


func play_transform() -> void:
	await play_flip_transform()


## Horizontal card flip. `on_mid` runs while the card is edge-on so the back
## can already be the new item. Optional durations shorten the default 0.34s
## flip (e.g. Shrapnel Gun convert VFX).
func play_flip_transform(on_mid: Callable = Callable(), dur_in: float = 0.16, dur_out: float = 0.18) -> void:
	if has_meta("tossing"):
		if on_mid.is_valid():
			on_mid.call()
		return
	var tin: float = maxf(dur_in, 0.01)
	var tout: float = maxf(dur_out, 0.01)
	pivot_offset = size * 0.5
	z_index = 48
	var tw := create_tween()
	tw.tween_property(self, "scale:x", 0.0, tin).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await _await_bound_tween(tw)
	if on_mid.is_valid():
		on_mid.call()
	if not is_instance_valid(self):
		return
	pivot_offset = size * 0.5
	tw = create_tween()
	tw.tween_property(self, "scale:x", 1.0, tout).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _await_bound_tween(tw)
	if not is_instance_valid(self):
		return
	scale = Vector2.ONE
	modulate = Color.WHITE
	z_index = 0


func adopt_identity(p_id: String, title: String, icon: Texture2D, p_kind: String, mark: Texture2D) -> void:
	_sai_busy = false
	_marble_busy = false
	_pending_live = ""
	_shown = ""
	if _marble_fx != null:
		_marble_fx.visible = false
		_marble_fx.stop()
	if _sai_fx != null:
		_sai_fx.visible = false
		_sai_fx.stop()
	card_id = p_id
	kind = p_kind
	if _icon:
		_icon.modulate.a = 1.0
		_icon.texture = icon
		var leftover_arc: Node = _icon.get_node_or_null("MoveArc")
		if leftover_arc != null:
			leftover_arc.queue_free()
	set_title(title)
	if _mark != null:
		_mark.texture = mark


func _cube_boss_plate() -> bool:
	## Gelatinous Cube curse: meld wheel Boss wedge with cursed-item plate.
	return card_id == "gelatinous_cube_curse" or _cube_stats_on


func _apply_style(hot: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = _fill.lightened(0.10) if hot else _fill
	var metal: Color = _rim.lightened(0.18) if hot else _rim
	if _cube_boss_plate():
		## Wheel Boss pack_tier-3 fill (dark crimson/obsidian) + gold Boss rim.
		## Distinct from flat plum curse plates so the hotbar Cube reads as a boss in hand.
		var boss_fill := Color(0.14, 0.05, 0.06) ## near Color(0.58,0.16,0.08) darkened
		var boss_gold := Color("e8c36a")
		sb.bg_color = boss_fill.lightened(0.08) if hot else boss_fill
		metal = boss_gold.lightened(0.12) if hot else boss_gold
	elif _curse or _dud:
		## Token/curse duds share a muted slate/plum plate so they never read as loot.
		metal = Color("100e0c")
		sb.bg_color = Color("241014") if _curse else Color("2a2430")
	elif _unique:
		var lamp: Color = preload("res://scripts/ui/rank_colors.gd").unique_metal()
		metal = lamp.lightened(0.12) if hot else lamp
	var pulse := 0.0
	if _glow:
		var period: float = 1.45 if _tier <= 1 else (1.05 if _tier == 2 else 0.72)
		pulse = 0.50 + 0.50 * absf(sin(_glow_t * TAU / period))
		metal = _rim.lerp(_tier_shine(), 0.20 + pulse * 0.55)
		sb.bg_color = _fill.lightened(0.04 if hot else 0.0)
		modulate = Color.WHITE
	elif _hex_good and not spent:
		# Hex@1 mint face — good countdown, never red.
		pulse = 0.35 + 0.25 * absf(sin(_glow_t * TAU / 1.6))
		metal = metal.lerp(COL_HEX_GOOD, 0.55 + pulse * 0.35)
		sb.bg_color = sb.bg_color.lerp(COL_HEX_GOOD.darkened(0.45), pulse * 0.22)
		modulate = Color.WHITE
	elif _upgrade_offer and not spent:
		## Merchant replace: gold plate, stronger while the pointer is on the card.
		var gold := Color("FFD84A")
		pulse = 0.35 + 0.25 * absf(sin(_glow_t * TAU / 1.3))
		if hot:
			pulse = 0.55 + 0.45 * absf(sin(_glow_t * TAU / 0.7))
		metal = metal.lerp(gold, (0.42 if not hot else 0.82) + pulse * 0.12)
		sb.bg_color = sb.bg_color.lerp(gold.darkened(0.42), (0.10 if not hot else 0.22) + pulse * 0.08)
		modulate = Color.WHITE.lerp(Color("fff1b0"), pulse * (0.18 if not hot else 0.45))
	elif _offer_pick and not spent:
		## Cube snacks: pulsing cyan so they do not blend into type-color rims.
		pulse = 0.45 + 0.50 * absf(sin(_glow_t * TAU / 1.15))
		metal = metal.lerp(COL_CHOICE, 0.58 + pulse * 0.38)
		sb.bg_color = sb.bg_color.lerp(COL_CHOICE.darkened(0.42), pulse * 0.22)
		modulate = Color.WHITE.lerp(Color("c8ecff"), pulse * 0.32)
	elif _toss_pick and not spent:
		# CHOICE language (was gold toss glow). Incoming overflow must match seated cards.
		pulse = 0.0
		metal = metal.lerp(COL_CHOICE, 0.72)
		sb.bg_color = sb.bg_color.lerp(COL_CHOICE.darkened(0.45), 0.12)
		modulate = Color.WHITE
	elif _danger and not spent:
		# Toll at 1, and Spinning Top the Spin before it is Discarded.
		pulse = 0.40 + 0.60 * absf(sin(_glow_t * TAU / 0.45))
		var blood := COL_TOLL_LETHAL
		metal = metal.lerp(blood, 0.55 + pulse * 0.45)
		sb.bg_color = sb.bg_color.lerp(blood.darkened(0.15), pulse * 0.42)
		modulate = Color.WHITE.lerp(Color("ff6a4a"), pulse * 0.55)
	elif _waste_selected and not spent:
		# Wastebasket queued discard — warm crimson, stronger than CHOICE cyan.
		pulse = 0.50 + 0.50 * absf(sin(_glow_t * TAU / 1.1))
		metal = metal.lerp(COL_WASTE, 0.62 + pulse * 0.38)
		sb.bg_color = sb.bg_color.lerp(COL_WASTE.darkened(0.28), pulse * 0.28)
		modulate = Color.WHITE.lerp(COL_WASTE_GLOW, pulse * 0.32)
	elif _aura_role == AURA_READY and not spent and not _unique:
		# READY #F2A93B solid pulse (~1.6s).
		pulse = 0.45 + 0.55 * absf(sin(_glow_t * TAU / 1.6))
		metal = metal.lerp(COL_READY, 0.50 + pulse * 0.50)
		sb.bg_color = sb.bg_color.lerp(COL_READY.darkened(0.25), pulse * 0.22)
		modulate = Color.WHITE.lerp(Color("ffd89a"), pulse * 0.28)
		if _plus != null and _plus.visible:
			_plus.modulate = Color("e07a7a").lerp(Color.WHITE, pulse * 0.55)
		if _ban != null and _ban.visible:
			_ban.modulate = Color("e8c36a").lerp(Color.WHITE, pulse * 0.55)
	elif (_decay_link or _decay_solo) and not spent and _aura_role != AURA_WARN:
		# Keep the rarity border. Decay is the rot behind the item, not a violet tint.
		modulate = Color.WHITE
	elif _junkie_kept_on and not _junkie_on and not spent and _aura_role != AURA_WARN:
		## Sage border tint only — never a sage wash over the card interior.
		metal = metal.lerp(COL_JUNKIE_SAGE, 0.28)
		modulate = Color.WHITE
	elif _junkie_on and not spent and not _junkie_warn and _aura_role != AURA_WARN:
		metal = metal.lerp(COL_JUNKIE_TIN, 0.22)
		modulate = Color.WHITE
	elif _log_focus:
		pulse = 0.55 + 0.45 * absf(sin(_glow_t * TAU / 0.8))
		var gold := Color("fff0c0")
		metal = metal.lerp(gold, 0.55 + pulse * 0.45)
		sb.bg_color = sb.bg_color.lerp(gold.darkened(0.45), pulse * 0.28)
		modulate = Color.WHITE.lerp(Color("ffe6a8"), pulse * 0.42)
	elif _unique and not spent:
		## Always-on lamp glow — slower than Rare gold, never Curse plum.
		pulse = 0.40 + 0.35 * absf(sin(_glow_t * TAU / 2.1))
		var lamp: Color = preload("res://scripts/ui/rank_colors.gd").unique_metal()
		var wick: Color = preload("res://scripts/ui/rank_colors.gd").UNIQUE_WICK
		metal = lamp.lerp(wick, 0.20 + pulse * 0.50)
		sb.bg_color = sb.bg_color.lerp(lamp.darkened(0.35), pulse * 0.10)
		modulate = Color.WHITE.lerp(wick, pulse * 0.12)
	elif _hot and not spent:
		pulse = 0.35 + 0.35 * absf(sin(_glow_t * TAU / 1.6))
		metal = metal.lerp(Color("e8c36a") if not _unique else preload("res://scripts/ui/rank_colors.gd").unique_metal(), pulse * 0.45)
		sb.bg_color = sb.bg_color.lightened(pulse * 0.08)
	sb.border_color = metal
	var bw: int = 3
	if _cube_boss_plate():
		## Boss-weight gold frame (matches pack_tier-3 wedge rim weight).
		bw = 5
	elif _unique:
		bw = 4
	elif _tier == 2:
		bw = 4
	elif _tier >= 3:
		bw = 5
	if hot:
		bw += 1
	if _glow:
		bw += int(pulse * float(_tier))
	elif _unique:
		bw += int(pulse * 2.0)
	elif _waste_selected or _aura_role == AURA_READY or _log_focus or _danger or _toss_pick or _offer_pick or _hex_good:
		bw += int(pulse * 2.0) + (1 if _waste_selected else 0)
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(8 if _showcase else 6)
	if _showcase:
		bw += 1
	if _cube_boss_plate() and not _glow:
		## Soft gold boss halo — ominous, not the flat curse plate.
		sb.shadow_color = Color(metal.r, metal.g, metal.b, 0.48 if hot else 0.36)
		sb.shadow_size = 14 if hot else 10
		if _showcase:
			sb.shadow_size += 4
	elif _glow:
		sb.shadow_color = Color(metal.r, metal.g, metal.b, 0.42 + pulse * (0.18 + 0.12 * float(_tier)))
		sb.shadow_size = (6 if _tier <= 1 else (12 if _tier == 2 else 20)) + int(pulse * (4 + _tier * 6)) + (4 if _showcase else 0)
	elif _unique:
		sb.shadow_color = Color(metal.r, metal.g, metal.b, 0.50 + pulse * 0.28)
		sb.shadow_size = 12 + int(pulse * 8.0) + (6 if _showcase else 0)
	else:
		sb.shadow_color = Color(metal.r, metal.g, metal.b, (0.55 if _tier >= 3 else 0.32) + pulse * 0.35)
		sb.shadow_size = (10 if _tier >= 3 else (6 if _tier == 2 else 4)) + int(pulse * 8.0) + (6 if _showcase else 0)
	sb.shadow_offset = Vector2.ZERO
	if not _rim_glow:
		sb.shadow_size = 0
		sb.shadow_color = Color(0, 0, 0, 0)
	elif (_decay_link or _decay_solo) and not spent and _aura_role != AURA_WARN:
		# LINK stays thin — no purple plate halo (READY keeps its pulse shadow).
		sb.shadow_size = 0
		sb.shadow_color = Color(0, 0, 0, 0)
	elif ((_junkie_kept_on and not _junkie_on) or (_junkie_on and not _junkie_warn)) and not spent and _aura_role != AURA_WARN:
		## Junkie Keep / Mark rest chrome — thin outer rings only, no plate halo.
		sb.shadow_size = 0
		sb.shadow_color = Color(0, 0, 0, 0)
	if _showcase:
		sb.content_margin_left = 6
		sb.content_margin_right = 6
		sb.content_margin_top = 8
		sb.content_margin_bottom = 6
	else:
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		sb.content_margin_top = IDLE_CONTENT_MARGIN_TOP
		sb.content_margin_bottom = 3
	if _petrified and not _petrify_dummy:
		# Option D keeps the card's normal fill and rarity border.
		modulate = Color.WHITE
	if _offer_dim and not spent:
		modulate = Color(0.62, 0.62, 0.62, 1.0)
		sb.shadow_size = 0
		sb.shadow_color = Color(0, 0, 0, 0)
	add_theme_stylebox_override("panel", sb)
	_sync_decay_markers()
	## Stylebox margins shift NewStarHolder; keep the 28×28 corner mark pinned.
	_place_new_star()
	queue_redraw()


func _draw() -> void:
	_draw_readable_frost()
	_draw_decay_rot()
	_draw_will_save_glint()
	if _cube_boss_plate():
		## Inner dark-gold sheen + outer orange Boss danger rim (wheel pack_tier-3 language).
		_draw_dashed_ring(Color("c9a04a"), 2.0, 0.42)
		var t_sec: float = float(Time.get_ticks_msec()) * 0.001
		var boss_pulse: float = 0.18 + 0.10 * absf(sin(t_sec * (TAU / 2.2)))
		var pad: float = 3.5
		var ring := StyleBoxFlat.new()
		ring.draw_center = false
		ring.bg_color = Color(0, 0, 0, 0)
		ring.border_color = Color(0.910, 0.341, 0.165, 0.22 + boss_pulse)
		ring.set_border_width_all(2)
		ring.set_corner_radius_all(10 if _showcase else 8)
		ring.draw(get_canvas_item(), Rect2(Vector2(-pad, -pad), size + Vector2(pad, pad) * 2.0))
	elif _curse or _dud:
		_draw_dashed_ring(Color("100e0c") if _curse else Color("4a4254"), 3.0, 0.35)
	## Shroud emphasis sits on top of the curse rim — void rim so it is not "just a dark card".
	if _shrouded:
		_draw_dashed_ring(Color(0.22, 0.14, 0.30, 0.95), 2.5, 0.55)
	if _junkie_on and (_junkie_warn or _junkie_flash > 0.05):
		## Marked hover / pick escalation — AURA_WARN red, distinct from rest tin.
		var jflash: float = clampf(_junkie_flash, 0.0, 1.0)
		_draw_dashed_ring(COL_WARN.lerp(Color("ffe08a"), jflash * 0.35), 3.0 + jflash * 1.0, 0.0)
	elif _junkie_on:
		## Rest Marked rim: galvanized tin dashed (not Gaze generic red).
		_draw_dashed_ring(COL_JUNKIE_TIN, 3.0, 0.0)
	if _glow:
		var period: float = 1.45 if _tier <= 1 else (1.05 if _tier == 2 else 0.72)
		var pulse: float = 0.50 + 0.50 * absf(sin(_glow_t * TAU / period))
		var pad: float = 3.0 + float(_tier) * 4.0 + pulse * (2.0 + float(_tier) * 2.5)
		var ring_col: Color = _rim.lerp(_tier_shine(), 0.25 + pulse * 0.50)
		var ring := StyleBoxFlat.new()
		ring.draw_center = false
		ring.bg_color = Color(0, 0, 0, 0)
		ring.border_color = Color(ring_col.r, ring_col.g, ring_col.b, 0.70 + pulse * 0.25)
		ring.set_border_width_all(2 + _tier)
		ring.set_corner_radius_all(12 if _showcase else 9)
		ring.shadow_color = Color(ring_col.r, ring_col.g, ring_col.b, 0.40 + pulse * 0.28)
		ring.shadow_size = 4 + _tier * 5 + int(pulse * (3 + _tier * 3))
		ring.shadow_offset = Vector2.ZERO
		ring.draw(get_canvas_item(), Rect2(Vector2(-pad, -pad), size + Vector2(pad, pad) * 2.0))
	# Aura kit rings — Petrify/Unplayable suppress outer roles.
	var show_aura: bool = not spent and not (_petrified and not _petrify_dummy)
	if show_aura and (_gaze_warn or _decay_warn or _aura_role == AURA_WARN):
		_draw_dashed_ring(COL_WARN, 3.0, 0.0)
	elif show_aura and _upgrade_offer:
		var up_pulse: float = 0.35 + 0.65 * absf(sin(_glow_t * TAU / 1.1))
		_draw_double_ring(Color("FFD84A"))
		if _hot:
			_draw_upgrade_chevrons(up_pulse)
	elif show_aura and _offer_pick:
		var snack_pulse: float = 0.45 + 0.55 * absf(sin(_glow_t * TAU / 1.15))
		_draw_solid_ring(COL_CHOICE, 3.0, snack_pulse)
		_draw_double_ring(COL_CHOICE)
	elif show_aura and _waste_selected:
		var waste_pulse: float = 0.50 + 0.50 * absf(sin(_glow_t * TAU / 1.1))
		_draw_solid_ring(COL_WASTE, 4.0, waste_pulse)
		_draw_double_ring(COL_WASTE_GLOW)
	elif show_aura and (_aura_role == AURA_CHOICE or _toss_pick):
		_draw_double_ring(COL_CHOICE)
	elif show_aura and _aura_role == AURA_READY:
		var pulse_r: float = 0.45 + 0.55 * absf(sin(_glow_t * TAU / 1.6))
		_draw_solid_ring(COL_READY, 3.0, pulse_r)
	elif show_aura and (_decay_link or _decay_solo):
		pass
	elif show_aura and _junkie_kept_on and not _junkie_on:
		## Kept Common — 2px sage outer rim (Decay LINK geometry, Junkie palette).
		_draw_link_ring(COL_JUNKIE_SAGE)
	elif show_aura and _gaze_entry:
		# Phase A: thin Basilisk rim on gazed eligible items.
		_draw_solid_ring(COL_BASILISK, 2.0, 0.0)
	if _petrified and not _petrify_dummy and _petrify_source == "basilisk":
		# Dotted scale rim while Basilisk stone holds.
		_draw_dashed_ring(COL_BASILISK, 2.5, 1.0)
	elif _petrified and not _petrify_dummy:
		pass
	# Legacy Basilisk spin countdown pips (petrify_n) — kept for hydra/legacy callers.
	if _petrified and not _petrify_dummy and _petrify_spins > 0:
		var base := Vector2(size.x - 14.0, 10.0)
		for i in 3:
			var on: bool = i < _petrify_spins
			var p: Vector2 = base + Vector2(float(i) * -14.0, 0.0)
			var col := Color("c9b9a8") if on else Color("100e0c", 0.45)
			if on and i == _petrify_spins - 1 and _pip_flash > 0.05:
				col = col.lerp(Color.WHITE, _pip_flash)
			draw_circle(p, 6.0, Color("100e0c", 0.85))
			draw_circle(p, 4.5 if on else 3.0, col)


func _draw_upgrade_chevrons(pulse: float) -> void:
	## Gold marks climb over the picture. They stay inside the card so the hover plate cannot hide them.
	var gold := Color("FFD84A")
	var ink := Color("100e0c")
	var cx: float = size.x * 0.5
	var travel: float = fposmod(_glow_t * 0.85, 1.0)
	for i in 3:
		var phase: float = fposmod(travel + float(i) * 0.33, 1.0)
		var y: float = 78.0 - phase * 40.0
		var fade: float = sin(phase * PI) * (0.65 + pulse * 0.35)
		var w: float = 16.0
		var tip := Vector2(cx, y)
		var left := Vector2(cx - w, y + 12.0)
		var right := Vector2(cx + w, y + 12.0)
		draw_line(left, tip, Color(ink.r, ink.g, ink.b, fade), 5.0, true)
		draw_line(tip, right, Color(ink.r, ink.g, ink.b, fade), 5.0, true)
		var col := Color(gold.r, gold.g, gold.b, fade)
		draw_line(left, tip, col, 2.5, true)
		draw_line(tip, right, col, 2.5, true)


## Pack / dense grids: keep hover feedback without scaling out of the cell.
func set_hover_lift(on: bool) -> void:
	_hover_lift = on
	if not on:
		if _lift != null:
			_lift.kill()
			_lift = null
		## Leave whatever scale the host set (pool/bag) alone.


func set_rest_scale(s: Vector2) -> void:
	_rest_scale = s
	if not _hot:
		scale = s


func _on_in() -> void:
	_hot = true
	_apply_style(true)
	_force_glint()
	hovered.emit()
	if spent and not _toss_pick:
		return
	## Changing pivot while scaled shifts the Control on screen — only set it when we lift.
	if not _hover_lift:
		return
	## Pack cells pre-set pivot + rest_scale; resetting pivot here is what slid Boot out of its cell.
	var pack_bump := float(get_meta("pack_hover_bump", 0.0)) if has_meta("pack_hover_bump") else 0.0
	if pack_bump <= 0.0:
		pivot_offset = size * 0.5
	if _lift != null:
		_lift.kill()
	_lift = create_tween()
	## PR-A #23: EASE_OUT BACK to 1.07 + 1.2° tilt toward cursor, shadow grows.
	## Preserve pack_hover_bump / rest_scale contract (never change pivot while scaled).
	var bump := pack_bump if pack_bump > 0.0 else (1.12 if _upgrade_offer else (1.10 if _showcase else 1.07))
	var lift_scale := _rest_scale * bump
	_lift.set_trans(Tween.TRANS_BACK)
	_lift.set_ease(Tween.EASE_OUT)
	_lift.tween_property(self, "scale", lift_scale, 0.12)
	var tilt: float = deg_to_rad(1.2)
	var mouse := KEY_POINTER.global(self)
	var mid := get_global_rect().get_center()
	if mouse.x < mid.x:
		tilt = -tilt
	_lift.parallel().tween_property(self, "rotation", tilt, 0.12)
	if _steal_tex != null:
		Input.set_custom_mouse_cursor(_steal_tex, Input.CURSOR_ARROW, Vector2(6, 4))


func _on_out() -> void:
	_hot = false
	_holding = false
	_apply_style(false)
	if _hover_lift:
		if _lift != null:
			_lift.kill()
		_lift = create_tween()
		# PR-A #23: 0.12 EASE_IN out.
		_lift.set_trans(Tween.TRANS_QUAD)
		_lift.set_ease(Tween.EASE_IN)
		_lift.tween_property(self, "scale", _rest_scale, 0.12)
		_lift.parallel().tween_property(self, "rotation", 0.0, 0.12)
	if _steal_tex != null:
		Input.set_custom_mouse_cursor(null)
	unhovered.emit()


func _spawn_pulse_ring(tint: Color) -> void:
	var ring := ColorRect.new()
	ring.name = "PulseRing"
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.color = Color(tint.r, tint.g, tint.b, 0.35)
	ring.size = size
	ring.position = Vector2.ZERO
	ring.pivot_offset = size * 0.5
	add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2(1.35, 1.35), 0.18)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, 0.18)
	tw.tween_callback(ring.queue_free)


func _on_gui(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			if OS.has_feature("editor") or PLAYTEST_FLAG.on():
				edit_wanted.emit()
			return
		if spent and not _toss_pick:
			return
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if event.pressed:
			_holding = true
			_press_from = event.global_position
			accept_event()
			return
		if not _holding:
			return
		_holding = false
		var delta: Vector2 = event.global_position - _press_from
		# Accept before emitting: a listener may free this card (pack screen click-to-remove).
		accept_event()
		if _pass_swipe and delta.x < -78.0 and absf(delta.y) < 140.0:
			passed_swipe.emit()
		else:
			picked.emit()


func sai_busy() -> bool:
	return _sai_busy


func marble_busy() -> bool:
	return _marble_busy


func set_shuriken_facing(points_left: bool) -> void:
	## Same picture. Left is a horizontal mirror of the right-facing art.
	if _icon == null:
		return
	var arc: Node = _icon.get_node_or_null("MoveArc")
	if arc != null:
		arc.queue_free()
	_icon.flip_h = points_left


func set_left_turn_mark(on: bool) -> void:
	## Captain's Wheel: same left-turn glyph as the face pip, on the sprite (Shuriken-style tell).
	if _icon == null:
		return
	var arc: Node = _icon.get_node_or_null("MoveArc")
	if not on:
		if arc != null:
			arc.queue_free()
		return
	if arc == null:
		var tr := TextureRect.new()
		tr.name = "MoveArc"
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.texture_filter = TEXTURE_FILTER_NEAREST
		tr.position = Vector2(0, 0)
		tr.size = Vector2(16, 16)
		tr.custom_minimum_size = Vector2(16, 16)
		var tex: Texture2D = ItemFace.tex_for("when_move_left")
		if tex == null:
			return
		tr.texture = tex
		_icon.add_child(tr)
	else:
		(arc as TextureRect).visible = true


func set_sai_static(pair: bool) -> void:
	_sai_busy = false
	var path: String = "res://assets/dungeon/anim/sai_pair.png" if pair else "res://assets/dungeon/anim/sai_single.png"
	if ResourceLoader.exists(path) and _icon != null:
		_icon.texture = load(path) as Texture2D
		_icon.modulate.a = 1.0
	if _sai_fx != null:
		_sai_fx.visible = false
		_sai_fx.stop()


func play_sai(old_n: int, new_n: int) -> void:
	if has_meta("tossing"):
		set_sai_static(new_n == 4)
		return
	if _sai_busy or old_n == new_n:
		return
	## Detached / not-in-tree cards (headless fuse helpers) skip juice timers.
	## Godot 4.7.2 ERROR-logs get_tree() when detached — gate with is_inside_tree().
	if not is_inside_tree():
		set_sai_static(new_n == 4)
		return
	var tree := get_tree()
	if tree == null:
		set_sai_static(new_n == 4)
		return
	_sai_busy = true
	clip_contents = false
	_ensure_sai_fx()
	if _icon:
		_icon.modulate.a = 0.0
	_sai_fx.visible = true
	var splitting: bool = old_n != 4
	if old_n == 4:
		_sai_fx.play_backwards("split")
	else:
		_sai_fx.play("split")
	# R2-B #89: ghost blade copies slide apart/together. RM: frames only.
	if not JUICE.reduce_motion_on(self):
		_play_sai_ghosts(splitting)
	await tree.create_timer(0.12).timeout
	if not is_instance_valid(self):
		return
	if _pending_live != "":
		var nxt: String = _pending_live
		_pending_live = ""
		_sai_busy = false
		set_live(nxt, "", _playable)
		_sai_busy = true
	if not is_inside_tree():
		_sai_busy = false
		set_sai_static(new_n == 4)
		return
	tree = get_tree()
	if tree == null:
		_sai_busy = false
		set_sai_static(new_n == 4)
		return
	await tree.create_timer(0.24).timeout
	if not is_instance_valid(self):
		return
	_sai_busy = false
	set_sai_static(new_n == 4)
	if is_inside_tree() and not JUICE.reduce_motion_on(self) and _icon != null:
		var glint := create_tween()
		_icon.modulate = Color(1.5, 1.5, 1.5, 1.0)
		glint.tween_property(_icon, "modulate", Color.WHITE, 0.1)
	if is_inside_tree():
		bounce()


func _play_sai_ghosts(splitting: bool) -> void:
	if _icon == null or _icon.texture == null:
		return
	## The ghosts ride on the picture itself, never in the card's column: as column
	## children they made the card 84px taller for the length of the flip, which grew the
	## two-row item bar and shrank the wheel for those frames (hard wheel rule).
	var parent_n: Node = _icon
	var ghosts: Array = []
	for i in 2:
		var g := TextureRect.new()
		g.name = "SaiGhost%s" % i
		g.texture = _icon.texture
		g.texture_filter = TEXTURE_FILTER_NEAREST
		g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.modulate = Color(1, 1, 1, 0.6)
		g.custom_minimum_size = _icon.size
		g.size = _icon.size
		g.position = Vector2.ZERO
		g.z_index = 20
		parent_n.add_child(g)
		ghosts.append(g)
	var mid := Vector2.ZERO
	var tw := create_tween()
	if splitting:
		tw.tween_property(ghosts[0], "position", mid + Vector2(-10, 0), 0.12).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(ghosts[1], "position", mid + Vector2(10, 0), 0.12).set_ease(Tween.EASE_OUT)
	else:
		ghosts[0].position = mid + Vector2(-10, 0)
		ghosts[1].position = mid + Vector2(10, 0)
		tw.tween_property(ghosts[0], "position", mid, 0.12).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(ghosts[1], "position", mid, 0.12).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ghosts[0], "modulate:a", 0.0, 0.12)
	tw.parallel().tween_property(ghosts[1], "modulate:a", 0.0, 0.12)
	tw.tween_callback(func() -> void:
		for g in ghosts:
			if is_instance_valid(g):
				g.queue_free()
	)


func stop_marble_idle() -> void:
	if _marble_fx == null or not _marble_fx.visible:
		return
	_marble_fx.visible = false
	_marble_fx.stop()
	if _icon:
		_icon.modulate.a = 1.0


func start_marble_idle(cats_eye: bool = false) -> void:
	if _marble_busy:
		return
	_ensure_marble_fx()
	var anim: String = "cat_idle" if cats_eye else "idle"
	if _marble_fx.sprite_frames == null or not _marble_fx.sprite_frames.has_animation(anim):
		anim = "idle"
	_marble_fx.visible = true
	_marble_fx.play(anim)
	if _icon:
		_icon.modulate.a = 0.0


func play_marble(is_atk: bool) -> void:
	if has_meta("tossing"):
		return
	_marble_busy = true
	_ensure_marble_fx()
	if _icon:
		_icon.modulate.a = 0.0
	_marble_fx.visible = true
	var swirl: String = "swirl"
	if _marble_fx.sprite_frames.has_animation("cat_swirl") and _marble_fx.animation.begins_with("cat"):
		swirl = "cat_swirl"
	if _marble_fx.sprite_frames.has_animation(swirl):
		_marble_fx.play(swirl)
		await get_tree().create_timer(0.24).timeout
	if not is_instance_valid(self):
		return
	var hold: String = "red" if is_atk else "blue"
	if _marble_fx.sprite_frames.has_animation(hold):
		_marble_fx.play(hold)
	# R2-B #88: anticipation squash + Attack/Block tint via update pulse tone.
	play_update_pulse("bad" if is_atk else "blk")
	pivot_offset = size * 0.5
	if JUICE.reduce_motion_on(self):
		await get_tree().create_timer(0.12).timeout
	else:
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(0.94, 0.94), 0.04).set_ease(Tween.EASE_IN)
		tw.tween_property(self, "scale", Vector2(1.22, 1.22), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", Vector2.ONE, 0.1)
		await get_tree().create_timer(0.12).timeout
	if is_instance_valid(self):
		_marble_busy = false


func marble_grow(_n: int) -> void:
	if _icon == null:
		return
	_icon.pivot_offset = _icon.size * 0.5
	# R2-B #88: same easing family at 1.15 peak. RM: no squash.
	if not JUICE.reduce_motion_on(self):
		var tw := create_tween()
		tw.tween_property(_icon, "scale", Vector2(0.94, 0.94), 0.04).set_ease(Tween.EASE_IN)
		tw.tween_property(_icon, "scale", Vector2(1.15, 1.15), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_icon, "scale", Vector2.ONE, 0.1)
		if _marble_fx != null:
			tw.parallel().tween_property(_marble_fx, "scale", Vector2(2.3, 2.3), 0.12)
			tw.tween_property(_marble_fx, "scale", Vector2(2, 2), 0.1)
	var old_rim: Color = _rim
	_rim = Color.WHITE
	_apply_style(_hot)
	await get_tree().create_timer(0.16).timeout
	if is_instance_valid(self):
		_rim = old_rim
		_apply_style(_hot)


func play_helm_turn() -> void:
	## R2-B #86: Captain's Wheel icon turns +45° then settles. Block-family ice-blue only via pulse.
	if _icon == null or JUICE.reduce_motion_on(self):
		return
	_icon.pivot_offset = _icon.size * 0.5
	var tw := create_tween()
	tw.tween_property(_icon, "rotation_degrees", 45.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_icon, "rotation_degrees", 0.0, 0.2).set_ease(Tween.EASE_OUT)


func marble_roll_in(from_global: Vector2, delay: float) -> void:
	if from_global == Vector2.ZERO:
		return
	# Fly a ghost owned by this card (top_level). Parenting to the tree root
	# left marbles stranded over the hotbar when the card was rebuilt.
	var dest: Vector2 = global_position + size * 0.5
	var ghost := AnimatedSprite2D.new()
	ghost.name = "MarbleRoll"
	ghost.centered = true
	ghost.texture_filter = TEXTURE_FILTER_NEAREST
	ghost.scale = Vector2(2, 2)
	ghost.z_index = 40
	ghost.z_as_relative = false
	ghost.top_level = true
	ghost.sprite_frames = _marble_frames()
	if ghost.sprite_frames.has_animation("idle"):
		ghost.play("idle")
	add_child(ghost)
	ghost.global_position = from_global
	ghost.rotation = 0.85
	ghost.modulate.a = 0.25
	var tw := ghost.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(ghost, "global_position", dest, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ghost, "rotation", 0.0, 0.22)
	tw.parallel().tween_property(ghost, "modulate:a", 1.0, 0.18)
	tw.finished.connect(ghost.queue_free, CONNECT_ONE_SHOT)
	await _await_bound_tween(tw)
func set_armed(on: bool, label_key: String = "") -> void:
	_armed = on
	if _armed_lab == null:
		_armed_lab = Label.new()
		_armed_lab.name = "ArmedChip"
		_armed_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_armed_lab.add_theme_font_size_override("font_size", 11)
		_armed_lab.add_theme_color_override("font_color", Color("ffe6a8"))
		_armed_lab.add_theme_color_override("font_outline_color", Color("100e0c"))
		_armed_lab.add_theme_constant_override("outline_size", 3)
		_armed_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_armed_lab.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_armed_lab.offset_top = 2
		_armed_lab.offset_bottom = 18
		_overlay_host().add_child(_armed_lab)
	if on and label_key != "":
		var fallback: String = "Loaded" if label_key == "status.sling_loaded" else ("Thrown" if label_key == "status.thrown" else "")
		_armed_lab.text = COPY.text(label_key, fallback)
		_armed_lab.visible = _armed_lab.text != ""
		if label_key == "status.sling_loaded":
			tooltip_text = COPY.text("status.sling_loaded_tip", "Loaded: your next Attack can hit any monster.")
		elif label_key == "status.thrown":
			tooltip_text = COPY.text("status.thrown_tip", "Thrown: 3 Attack on the next Spin.")
	else:
		_armed_lab.visible = false
		if tooltip_text.begins_with("Loaded") or tooltip_text.begins_with("Thrown"):
			tooltip_text = ""
	_tick_shimmer()


func set_thrown(on: bool) -> void:
	_thrown = on
	if _icon != null:
		_icon.rotation_degrees = -28.0 if on else 0.0
		_icon.modulate = Color(1.15, 1.05, 0.75, 1.0) if on else Color.WHITE


func set_no_effect(on: bool) -> void:
	_no_effect = on
	## Hover preview borrows the dummy stone overlay. Clearing that ghost must
	## not wipe a real Gargoyle / Hydra / Basilisk petrify (hotbar refresh and
	## hover-end both call this with false).
	if _petrified and not _petrify_dummy:
		return
	set_petrified(on, true)
	if _stone != null and on:
		_stone.modulate = Color(0.82, 0.78, 0.70, 0.6)


func _bind_rank_fx() -> void:
	_shimmer_mat = RANK_SHIMMER.make_mat(_tier, uid, Vector2(CARD_W, CARD_H))
	material = _shimmer_mat
	_tick_shimmer()


func _tick_shimmer() -> void:
	if _shimmer_mat == null:
		return
	var desat: float = _desat
	RANK_SHIMMER.apply(_shimmer_mat, _tier, uid, desat, 1.0 if _armed else 0.0, _shimmer_clock, size if size.x > 8.0 else Vector2(CARD_W, CARD_H))


func _force_glint() -> void:
	_shimmer_clock = -RANK_SHIMMER.phase_of(uid, _tier)
	_tick_shimmer()


func _tween_sink(_sink: bool) -> void:
	## Live seats stay full color. Spent keeps the used wash; petrify has its own look.
	if _glow or _aura or _log_focus or _danger or _toss_pick:
		return
	if _petrified and not _petrify_dummy:
		return
	if _stone != null and _stone.visible:
		return
	var target: Color = Color(0.86, 0.84, 0.80, 1.0) if spent else Color.WHITE
	if _sink_tw != null and is_instance_valid(_sink_tw):
		_sink_tw.kill()
	_sink_tw = create_tween()
	_sink_tw.tween_property(self, "modulate", target, 0.16)
	_desat = 0.0


func _tick_waiting_hover() -> void:
	pivot_offset = size * 0.5
	var bob: float = sin(_shimmer_clock * TAU * 0.85) * 7.0
	position.y = _wait_base_y + bob
	rotation = sin(_shimmer_clock * TAU * 0.42) * 0.05
	var s: float = 1.06 + 0.02 * sin(_shimmer_clock * TAU * 0.85)
	scale = Vector2(s, s)


func _tick_breathe() -> void:
	if _waiting_entry or _showcase or _hot or spent or not _playable or _sai_busy or _marble_busy:
		return
	## Pack / bag hosts set_rest_scale below 1 — breathe must not yank scale back to ~1.0.
	pivot_offset = size * 0.5
	var base: float = _rest_scale.x if _rest_scale.x > 0.01 else 1.0
	var s: float = base * (1.0 + 0.015 * sin(_shimmer_clock * TAU * 0.5))
	s = snappedf(s, 0.005)
	if is_equal_approx(scale.x, s):
		return
	scale = Vector2(s, s)


func _place_fx() -> void:
	var mid: Vector2 = _icon_center()
	if _sai_fx != null:
		_sai_fx.position = mid
	if _marble_fx != null:
		_marble_fx.position = mid


func _icon_center() -> Vector2:
	if _icon == null:
		return size * 0.5
	return _icon.position + _icon.size * 0.5


func _ensure_sai_fx() -> void:
	if _sai_fx != null:
		return
	_sai_fx = AnimatedSprite2D.new()
	_sai_fx.name = "SaiFx"
	_sai_fx.centered = true
	_sai_fx.scale = Vector2(2, 2)
	_sai_fx.texture_filter = TEXTURE_FILTER_NEAREST
	_sai_fx.visible = false
	_sai_fx.sprite_frames = _sai_frames()
	add_child(_sai_fx)


func _ensure_marble_fx() -> void:
	if _marble_fx != null:
		return
	_marble_fx = AnimatedSprite2D.new()
	_marble_fx.name = "MarbleFx"
	_marble_fx.centered = true
	_marble_fx.scale = Vector2(2, 2)
	_marble_fx.texture_filter = TEXTURE_FILTER_NEAREST
	_marble_fx.visible = false
	_marble_fx.sprite_frames = _marble_frames()
	add_child(_marble_fx)
	_place_fx()


func _sai_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.add_animation("split")
	sf.set_animation_speed("split", 1.0 / 0.045)
	sf.set_animation_loop("split", false)
	for i in range(8):
		var t := _anim_tex("res://assets/dungeon/anim/sai_split_f%d.png" % i)
		if t:
			sf.add_frame("split", t)
	return sf


func _marble_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	_add_loop(sf, "idle", "res://assets/dungeon/anim/marble_idle_f%d.png", 4, 1.0 / 0.18)
	_add_loop(sf, "cat_idle", "res://assets/dungeon/anim/marble_cat_idle_f%d.png", 4, 1.0 / 0.18)
	_add_once(sf, "swirl", "res://assets/dungeon/anim/marble_swirl_f%d.png", 6, 1.0 / 0.04)
	_add_still(sf, "red", "res://assets/dungeon/anim/marble_red.png")
	_add_still(sf, "blue", "res://assets/dungeon/anim/marble_blue.png")
	return sf


func _add_loop(sf: SpriteFrames, anim: String, pattern: String, n: int, fps: float) -> void:
	sf.add_animation(anim)
	sf.set_animation_speed(anim, fps)
	sf.set_animation_loop(anim, true)
	for i in range(n):
		var t := _anim_tex(pattern % i)
		if t:
			sf.add_frame(anim, t)


func _add_once(sf: SpriteFrames, anim: String, pattern: String, n: int, fps: float) -> void:
	sf.add_animation(anim)
	sf.set_animation_speed(anim, fps)
	sf.set_animation_loop(anim, false)
	for i in range(n):
		var t := _anim_tex(pattern % i)
		if t:
			sf.add_frame(anim, t)


func _add_still(sf: SpriteFrames, anim: String, path: String) -> void:
	sf.add_animation(anim)
	sf.set_animation_speed(anim, 1.0)
	sf.set_animation_loop(anim, false)
	var t := _anim_tex(path)
	if t:
		sf.add_frame(anim, t)


func _anim_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null
