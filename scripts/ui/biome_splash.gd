extends CanvasLayer
## Biome-enter story splash. Layout locked in design/biome-enter-splash/SCREEN-biome-enter-splash.md.
## Visual Picker 2026-12-24: Option A framed biome banner + Option B twist —
## Sprout left stares down the 6 seeded starting-wheel monsters across the vista.
## Wave 3 batch 5: those six are black shapes standing on his ground line, in random
## places, all looking left at him (see MONSTER_* and SPLASH_FACES below).
## 2026-12-27: sizes follow the wheel, and the monsters gather as an irregular horde.
## All player words come from PLAYER_COPY keys. Never invent copy. Never show Tier.

signal dismissed
signal play_in_done

const PLAYER_COPY := preload("res://scripts/player_copy.gd")
const BIOME_COLORS := preload("res://scripts/ui/biome_colors.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const DEV := preload("res://scripts/dev_flag.gd")
const HOLD_SKIP := preload("res://scripts/ui/hold_skip.gd")

const DESIGN := Vector2(1680.0, 1040.0)
const ART_H := 832.0
## Grew 208 → 236 (#295) → 340 for Spin-locked first-person paragraphs (≤5 lines + cue).
const BAR_H := 170.0  ## Wave 2: half height
const NARR_PAD_X := 64.0
const NARR_PAD_Y := 28.0
const NARR_LINE_PX := 42.0
const NARR_MAX_LINES := 5
const CUE_W := 280.0
const CUE_H := 28.0
const CUE_RIGHT := 56.0
const CUE_BOTTOM := 30.0
const CUE_GAP := 10.0
const SPROUT_PATH := "res://assets/dungeon/anim/player/sprout_idle_f0.png"
const SPROUT_SIDE_IDLE := "res://assets/dungeon/anim/player/sprout_side_idle_f%d.png"
const SPROUT_SIDE_PATH := "res://assets/dungeon/anim/player/sprout_side_f0.png"  ## legacy single-frame fallback
const SPROUT_SIDE_FPS := 5.0
## Visual Picker: Sprout shifted left so he stares across the 6 monsters.
## Sprout is smaller than before (was 320): 3.5x, feet still on y 737.
const SPROUT_POS := Vector2(180.0, 523.5)
const SPROUT_SIZE := Vector2(224.0, 224.0)
const SPROUT_SHADOW_POS := Vector2(304.0, 744.0)
const SPROUT_SHADOW_SIZE := Vector2(104.0, 12.0)
## Wave 3 batch 5 (#36): the six monsters of the wheel ahead stand as black shapes on
## Sprout's own ground line, in a random order with random gaps, all looking at him.
const MONSTER_SEATS := 6
## The strip of ground the monsters share: from a step clear of Sprout to the right edge.
const MONSTER_BAND_X1 := 1636.0
const SPROUT_GAP := 56.0
## The wheel is the rough gauge: each monster's visible size there, compared with Sprout's.
## The entrance scene gives the whole horde a little more presence, and its bosses more still.
const WHEEL_PATH := "res://scripts/boss_wheel.gd"
const HORDE_EMPHASIS := 1.25
const HORDE_BOSS_EMPHASIS := 1.55
## Neighbours may overlap by at most this part of the narrower one's width.
const HORDE_MAX_OVERLAP := 0.20
## Feet stand within this band of the foreground ground, around Sprout's feet.
const HORDE_DEPTH_BACK := 26.0
const HORDE_DEPTH_FRONT := 30.0
## Sprout's feet when his picture cannot be measured (frame 0: row 61 of 64, drawn 5x).
const GROUND_FALLBACK_Y := 737.0
## A pixel this solid or more is part of the shape; anything fainter is not drawn at all.
const ALPHA_CUT := 0.1
## A low band of pale mist behind the row, so a black shape still reads on dark art
## (Shadow Abyss, and the darkened corners of every area). The shapes stay pure black.
const MIST_RISE := 330.0
const MIST_SINK := 90.0
const MIST_ALPHA := 0.34
const MONSTER_IDLE_FPS := 5.0
## Over the art, Sprout and the ambient kit (absolute z -7..9); under the chrome (CHROME_Z).
const MONSTER_Z := 12
## Which way each monster's picture looks, where the art table (DUNGEON_ART.MONSTER_FACES,
## which the fight uses and this screen must not change) says otherwise. Audited by eye
## for this screen, 2026-12-27. L = drawn looking left, R = drawn looking right.
const SPLASH_FACES := {
	"mouse": "L",
	"poison_frog": "L",
	"eel": "L",
	"barkeep": "L",
	"bodyguard": "L",
	"phoenix": "L",
	"zombie": "R",
	"snitch": "R",
}
const SILHOUETTE_SHADER := "shader_type canvas_item;\nvoid fragment() {\n\tfloat a = texture(TEXTURE, UV).a;\n\tCOLOR = vec4(0.0, 0.0, 0.0, step(%s, a));\n}\n"
const LEAF_PATH := "res://assets/ui/biome_splash/cue_leaf_placeholder.png"
const LEAF_FINAL := "res://assets/ui/biome_splash/cue_leaf.png"
## Campaign tip biomes that always get a splash (narration may be blank).
const CAMPAIGN_BIOME_IDS := ["b1", "b2", "b3", "b4", "b5"]
## Chrome / narration / cue sit above BiomeAmbient near bands (absolute z 9).
const CHROME_Z := 50
const LETTER_H := 48.0
## The area name hangs clear below the top bar. The bottom bar slides in behind the
## narration panel, so neither bar ever covers a word.
const CHROME_POS := Vector2(220.0, LETTER_H + 20.0)  ## Wave 2: clear of playtest badge
const LETTER_SLIDE_S := 0.20
## An area already arrived in once: one page, one click goes in, or it goes in by itself.
const AGAIN_HOLD_S := 3.0

var _root: Control
var _letter_top: ColorRect
var _letter_bottom: ColorRect
var _art: TextureRect
var _sprout: TextureRect
var _ambient_host: Node2D
var _narration: Label
var _cue_leaf: TextureRect
var _cue_label: Label
## Hold to skip every page at once (top-right ring). A tap still turns one page.
var _hold_skip
var _chrome_biome: Label
var _chrome_dungeon: Label
var _chrome_delves: Label
var _chrome_box: VBoxContainer
var _narration_bar: Panel
var _cue_row: HBoxContainer
var _in_tween: Tween
var _cue_tween: Tween
var _page_tween: Tween
var _skipped: bool = false
var _dismissed_emitted: bool = false
var _play_in_finished: bool = false
var _built: bool = false
var _biome_id: String = ""
var _ctx: Dictionary = {}
var _hosted_ambient: Node = null
var _ambient_home: Node = null
var _ambient_home_index: int = -1
## Multi-page narration (same BG / chrome). Click advances; last page dismisses.
var _pages: PackedStringArray = PackedStringArray()
var _page_index: int = 0
var _page_swap_busy: bool = false
## Package D: portal / shortcut splash may override art and feed Nib lines.
var _art_override: String = ""
var _art_modulate: Color = Color.WHITE
var _portal_cutscene_skip: bool = false
## ctx "seen_before": this area's arrival has been shown before (main.gd remembers it).
var _seen_before: bool = false
var _skip_all: bool = false
var _nib_line_keys: PackedStringArray = PackedStringArray()
var _sprout_side_frames: Array = []
var _sprout_side_i: int = 0
var _sprout_side_t: float = 0.0
## Visual Picker: seeded starting-wheel monsters across the landscape (facing Sprout).
var _monster_host: Control
var _monster_sprites: Array = [] ## AnimatedSprite2D
## The dice for where the monsters stand. Its own generator: the game's dice are never rolled.
var _mist: TextureRect
var _layout_seed: int = 0
var _layout_seed_picked: bool = false
static var _silhouette_mat: ShaderMaterial = null
## Texture -> Rect2i of the pixels you can see. Read once per picture.
static var _visible_px_cache: Dictionary = {}
static var _wheel_ratios: Dictionary = {}
static var _catalog_ranks: Dictionary = {}
var _dungeon_art = null
var _sprout_shadow: ColorRect


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "BiomeSplash"
	set_process(true)


func _process(delta: float) -> void:
	if _sprout == null or not is_instance_valid(_sprout) or _sprout_side_frames.size() < 2:
		return
	if not visible or not _sprout.visible:
		return
	_sprout_side_t += delta
	var step: float = 1.0 / SPROUT_SIDE_FPS
	if _sprout_side_t < step:
		return
	_sprout_side_t = 0.0
	_sprout_side_i = (_sprout_side_i + 1) % _sprout_side_frames.size()
	_sprout.texture = _sprout_side_frames[_sprout_side_i]


## Seeded starting-wheel monster ids currently shown on the splash (tests / callers).
func splash_monster_ids() -> PackedStringArray:
	var out := PackedStringArray()
	if _monster_host == null:
		return out
	for spr in _monster_sprites:
		if spr == null or not is_instance_valid(spr):
			continue
		if spr.has_meta("monster_id"):
			out.append(str(spr.get_meta("monster_id")))
	return out


func sprout_position() -> Vector2:
	if _sprout == null:
		return SPROUT_POS
	return _sprout.position


func monsters_face_left() -> bool:
	for spr in _monster_sprites:
		if spr == null or not is_instance_valid(spr):
			continue
		## Right-facing art is flipped; left-facing and front-facing art is not.
		if spr is AnimatedSprite2D:
			if spr.flip_h != splash_flip_h(str(spr.get_meta("monster_id", ""))):
				return false
	return _monster_sprites.size() > 0


## L, R or F (front-facing or symmetric): the way this monster's picture looks as drawn.
static func splash_face(monster_id: String) -> String:
	var id := monster_id.strip_edges()
	var face := str(SPLASH_FACES.get(id, DUNGEON_ART.MONSTER_FACES.get(id, "F")))
	return face if face == "L" or face == "R" else "F"


## True when the picture must be mirrored here so the monster looks left, at Sprout.
static func splash_flip_h(monster_id: String) -> bool:
	return splash_face(monster_id) == "R"


## One shared material: every pixel of the picture that can be seen is drawn pure black,
## whatever the frame, and nothing fainter than ALPHA_CUT is drawn at all.
static func silhouette_material() -> ShaderMaterial:
	if _silhouette_mat == null:
		var sh := Shader.new()
		sh.code = SILHOUETTE_SHADER % str(ALPHA_CUT)
		_silhouette_mat = ShaderMaterial.new()
		_silhouette_mat.shader = sh
	return _silhouette_mat


## What the silhouette material makes of one pixel of the art (the shader, in GDScript).
static func silhouette_pixel(src: Color) -> Color:
	return Color(0.0, 0.0, 0.0, 1.0 if src.a >= ALPHA_CUT else 0.0)


## True when every monster on screen is drawn through the black-shape material.
func monsters_fully_black() -> bool:
	for spr in _monster_sprites:
		if spr == null or not is_instance_valid(spr):
			continue
		var ci := spr as CanvasItem
		if ci.material != silhouette_material() or ci.modulate != Color.BLACK or ci.self_modulate != Color.WHITE:
			return false
	return _monster_sprites.size() > 0


## The pixels of a picture that can be seen (alpha at or over ALPHA_CUT), in its own pixels.
## The whole picture when it cannot be read.
static func visible_px(tex: Texture2D) -> Rect2i:
	if tex == null:
		return Rect2i()
	if _visible_px_cache.has(tex):
		return _visible_px_cache[tex]
	var full := Rect2i(Vector2i.ZERO, Vector2i(tex.get_size()))
	var out := full
	var img: Image = tex.get_image()
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		var w: int = img.get_width()
		var h: int = img.get_height()
		var x0: int = w
		var y0: int = h
		var x1: int = -1
		var y1: int = -1
		for y in h:
			for x in w:
				if img.get_pixel(x, y).a >= ALPHA_CUT:
					x0 = mini(x0, x)
					y0 = mini(y0, y)
					x1 = maxi(x1, x)
					y1 = maxi(y1, y)
		if x1 >= x0 and y1 >= y0:
			out = Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)
	_visible_px_cache[tex] = out
	return out


## True when the picture has no outline of its own: what can be seen of it is one solid
## rectangle (nearly every pixel inside its bounds is drawn).
static func is_plain_box(tex: Texture2D) -> bool:
	if tex == null:
		return false
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return false
	if img.is_compressed():
		img.decompress()
	var px: Rect2i = visible_px(tex)
	if px.size.x < 1 or px.size.y < 1:
		return false
	var solid := 0
	for y in range(px.position.y, px.end.y):
		for x in range(px.position.x, px.end.x):
			if img.get_pixel(x, y).a >= ALPHA_CUT:
				solid += 1
	return float(solid) >= 0.97 * float(px.size.x * px.size.y)


## The y of the ground: the lowest pixel of Sprout that can be seen, over all his frames.
func ground_y() -> float:
	var r: Rect2 = sprout_visible_rect()
	return r.end.y if r.size.y > 0.0 else GROUND_FALLBACK_Y


## Sprout as he is seen on screen (his picture has clear space around him).
func sprout_visible_rect() -> Rect2:
	if _sprout == null or not is_instance_valid(_sprout):
		return Rect2()
	var texes: Array = _sprout_side_frames.duplicate()
	if texes.is_empty() and _sprout.texture != null:
		texes = [_sprout.texture]
	var out := Rect2()
	for t in texes:
		var tex := t as Texture2D
		if tex == null:
			continue
		var size: Vector2 = tex.get_size()
		if size.x < 1.0 or size.y < 1.0:
			continue
		## STRETCH_KEEP_ASPECT_CENTERED inside the TextureRect.
		var k: float = minf(_sprout.size.x / size.x, _sprout.size.y / size.y)
		var origin: Vector2 = _sprout.position + (_sprout.size - size * k) * 0.5
		var px: Rect2i = visible_px(tex)
		var r := Rect2(origin + Vector2(px.position) * k, Vector2(px.size) * k)
		out = r if out.size == Vector2.ZERO else out.merge(r)
	return out


## Monster i as it is seen on screen: every frame of its idle together, mirror included.
func monster_visible_rect(i: int) -> Rect2:
	if i < 0 or i >= _monster_sprites.size():
		return Rect2()
	var spr := _monster_sprites[i] as AnimatedSprite2D
	if spr == null or not is_instance_valid(spr):
		return Rect2()
	var rel: Rect2 = spr.get_meta("visible_rel", Rect2())
	if spr.flip_h:
		rel = Rect2(Vector2(-rel.end.x, rel.position.y), rel.size)
	return Rect2(spr.position + rel.position * spr.scale.x, rel.size * spr.scale.x)


func monster_count() -> int:
	return _monster_sprites.size()


func layout_seed() -> int:
	return _layout_seed


## Stand the same monsters somewhere else. No seed (or a negative one) rolls a fresh one.
func reshuffle(new_seed: int = -1) -> void:
	_layout_seed = new_seed if new_seed >= 0 else _fresh_layout_seed()
	_layout_seed_picked = true
	_layout_monsters()


func _fresh_layout_seed() -> int:
	## A generator of its own: the game's shared dice (and main.gd's) are not touched.
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	return int(dice.randi() & 0x7fffffff)


## Visible width and height of a monster on the wheel, divided by Sprout's visible height there.
## Uses the same textures and drawing sizes as boss_wheel.gd; clear padding is ignored.
static func wheel_ratio(monster_id: String, art) -> Vector2:
	if _wheel_ratios.has(monster_id):
		return _wheel_ratios[monster_id]
	if art == null:
		return Vector2.ZERO
	var wheel: Script = load(WHEEL_PATH) as Script
	if wheel == null:
		return Vector2.ZERO
	var consts: Dictionary = wheel.get_script_constant_map()
	var seat_scale: float = float(consts.get("WHEEL_SPRITE_SCALE", 2.0))
	var hero_px: float = float(wheel.call("hub_sprout_draw_px"))
	var hero_h := 0.0
	for t in art.sprout_anim("idle"):
		var ht := t as Texture2D
		if ht != null and ht.get_height() > 0:
			hero_h = maxf(hero_h, float(visible_px(ht).size.y) * hero_px / float(ht.get_height()))
	if hero_h <= 0.0:
		return Vector2.ZERO
	var frames: Array = art._seat_frames_for(monster_id, {})
	if monster_id == "shadow_puppet":
		frames = art.monster_idle(monster_id)
	if frames.is_empty():
		frames = art.monster_idle(monster_id)
	if frames.is_empty():
		return Vector2.ZERO
	var first := frames[0] as Texture2D
	if first == null:
		return Vector2.ZERO
	var dest: Vector2 = first.get_size() * seat_scale
	var w := 0.0
	var h := 0.0
	for t in frames:
		var tex := t as Texture2D
		if tex == null or tex.get_width() <= 0 or tex.get_height() <= 0:
			continue
		var px: Rect2i = visible_px(tex)
		w = maxf(w, float(px.size.x) * dest.x / float(tex.get_width()))
		h = maxf(h, float(px.size.y) * dest.y / float(tex.get_height()))
	var out := Vector2(w, h) / hero_h
	_wheel_ratios[monster_id] = out
	return out


static func splash_emphasis(monster_id: String) -> float:
	if _catalog_ranks.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
		if typeof(parsed) == TYPE_DICTIONARY:
			for m in (parsed as Dictionary).get("monsters", []):
				if typeof(m) == TYPE_DICTIONARY:
					_catalog_ranks[str(m.get("id", ""))] = int(m.get("tier", 1))
	return HORDE_BOSS_EMPHASIS if int(_catalog_ranks.get(monster_id, 1)) >= 3 else HORDE_EMPHASIS


## Left edges for an irregular horde: shuffled order, some neighbours slightly overlapping,
## others with uneven gaps. Shrinks everyone together only if the horde cannot fit.
static func layout_lefts(widths: Array, x0: float, x1: float, layout_seed_n: int) -> Dictionary:
	var n: int = widths.size()
	var lefts: Array = []
	lefts.resize(n)
	if n == 0:
		return {"lefts": lefts, "shrink": 1.0}
	var dice := RandomNumberGenerator.new()
	dice.seed = layout_seed_n
	var order: Array = range(n)
	for i in range(n - 1, 0, -1):
		var j: int = dice.randi_range(0, i)
		var tmp = order[i]
		order[i] = order[j]
		order[j] = tmp
	var room: float = maxf(1.0, x1 - x0)
	var total := 0.0
	for w in widths:
		total += float(w)
	## Negative gaps are overlaps. Start with a mix, guaranteeing some overlap.
	var gaps: Array = []
	var limits: Array = []
	var overlap_at: int = dice.randi_range(0, maxi(0, n - 2))
	for k in range(n - 1):
		var narrow: float = minf(float(widths[order[k]]), float(widths[order[k + 1]]))
		limits.append(narrow * HORDE_MAX_OVERLAP)
		if k == overlap_at or dice.randf() < 0.62:
			gaps.append(-narrow * dice.randf_range(0.07, 0.16))
		else:
			gaps.append(dice.randf_range(8.0, 36.0))
	var used := total
	for g in gaps:
		used += float(g)
	if used > room:
		## Close the gaps and overlap a little more before shrinking anyone.
		var capacity := 0.0
		for k in gaps.size():
			capacity += float(gaps[k]) + float(limits[k])
		var need: float = used - room
		var take: float = minf(1.0, need / capacity) if capacity > 0.0 else 0.0
		for k in gaps.size():
			gaps[k] = float(gaps[k]) - (float(gaps[k]) + float(limits[k])) * take
		used -= capacity * take
	var shrink := 1.0
	if used > room:
		shrink = maxf(0.1, room / used)
		for k in gaps.size():
			gaps[k] = float(gaps[k]) * shrink
		used *= shrink
	## Spread part of any spare room unevenly; keep the horde gathered toward Sprout.
	var spare: float = maxf(0.0, room - used)
	var lead: float = minf(spare, dice.randf_range(0.0, 45.0))
	spare -= lead
	var spread: float = spare * dice.randf_range(0.65, 0.9)
	var parts: Array = []
	var parts_sum := 0.0
	for k in range(n - 1):
		var v: float = dice.randf_range(0.0, 1.0)
		v = v * v if float(gaps[k]) < 0.0 else v + 0.35
		parts.append(v)
		parts_sum += v
	for k in parts.size():
		if parts_sum > 0.0:
			gaps[k] = float(gaps[k]) + spread * float(parts[k]) / parts_sum
	var x: float = x0 + lead
	for k in n:
		var idx: int = order[k]
		lefts[idx] = x
		x += float(widths[idx]) * shrink
		if k < n - 1:
			x += float(gaps[k])
	return {"lefts": lefts, "shrink": shrink}


func monsters_idle_playing() -> bool:
	for spr in _monster_sprites:
		if spr == null or not is_instance_valid(spr):
			continue
		if spr is AnimatedSprite2D:
			var anim: AnimatedSprite2D = spr as AnimatedSprite2D
			if anim.sprite_frames == null:
				continue
			if anim.sprite_frames.get_frame_count("idle") > 1 and not anim.is_playing():
				return false
	return _monster_sprites.size() > 0


func play_in(biome_id: String, ctx: Dictionary) -> void:
	_biome_id = str(biome_id)
	_ctx = ctx.duplicate(true) if typeof(ctx) == TYPE_DICTIONARY else {}
	_art_override = str(_ctx.get("art_override", ""))
	var mod_v: Variant = _ctx.get("art_modulate", Color.WHITE)
	_art_modulate = mod_v as Color if mod_v is Color else Color.WHITE
	_portal_cutscene_skip = bool(_ctx.get("portal_cutscene_skip", false))
	_seen_before = bool(_ctx.get("seen_before", false))
	_skip_all = false
	_nib_line_keys = PackedStringArray()
	var raw_lines: Variant = _ctx.get("nib_lines", [])
	if typeof(raw_lines) == TYPE_ARRAY or typeof(raw_lines) == TYPE_PACKED_STRING_ARRAY:
		for raw_k in raw_lines:
			var k := str(raw_k)
			if k != "":
				_nib_line_keys.append(k)
	_skipped = false
	_dismissed_emitted = false
	_play_in_finished = false
	_page_index = 0
	_page_swap_busy = false
	## A new arrival stands the monsters afresh.
	_layout_seed_picked = false
	_build()
	if _hold_skip != null:
		_hold_skip.arm()
	_root.modulate.a = 0.0
	visible = true
	_prepare_letterbox_in()
	var reduce := JuiceUi.reduce_motion_enabled(self)
	## Soft push-in on art for portal/shortcut overrides (SCREEN §7.1).
	if _art != null and _art_override != "":
		_art.pivot_offset = _art.size * 0.5
		_art.scale = Vector2(1.03, 1.03)
		if not reduce:
			var push := JuiceUi.process_tween(self)
			push.set_trans(Tween.TRANS_SINE)
			push.tween_property(_art, "scale", Vector2.ONE, 4.0)
	if reduce:
		_snap_letterbox_in()
		_snap_chrome_title_in()
		_root.modulate.a = 1.0
		_finish_play_in()
	else:
		_play_letterbox_and_title_in()
	_in_tween = JuiceUi.process_tween(self)
	_in_tween.set_trans(Tween.TRANS_SINE)
	_in_tween.set_ease(Tween.EASE_IN_OUT)
	_in_tween.tween_property(_root, "modulate:a", 1.0, 0.4 if _art_override != "" else 0.35)
	_in_tween.finished.connect(_on_play_in_tween_finished, CONNECT_ONE_SHOT)
	if _seen_before and get_tree() != null:
		get_tree().create_timer(AGAIN_HOLD_S, true, false, true).timeout.connect(_dismiss_from_input)
	await play_in_done


func wait_dismissed() -> void:
	if _skipped or _dismissed_emitted:
		return
	await dismissed


func play_out() -> void:
	if _in_tween != null and is_instance_valid(_in_tween):
		_in_tween.kill()
		_in_tween = null
	if _cue_tween != null and is_instance_valid(_cue_tween):
		_cue_tween.kill()
		_cue_tween = null
	if _page_tween != null and is_instance_valid(_page_tween):
		_page_tween.kill()
		_page_tween = null
	## Detach ambient first so the splash fade does not dim particles; the same
	## kit continues on the play field with no rebuild / preprocess flash.
	detach_ambient()
	if _root == null or not is_instance_valid(_root):
		queue_free()
		return
	var start_a: float = _root.modulate.a
	var reduce := JuiceUi.reduce_motion_enabled(self)
	if not reduce:
		await _play_letterbox_and_title_out()
	else:
		_snap_letterbox_out()
	# Never jump alpha up — fade from whatever the skip left.
	var tw := JuiceUi.process_tween(self)
	if reduce:
		_root.modulate.a = 0.0
	else:
		tw.tween_property(_root, "modulate:a", 0.0, 0.20)
		await JuiceUi.await_tween(self, tw)
	# Guard: play_out must not raise alpha above start_a at any point.
	if is_instance_valid(_root) and _root.modulate.a > start_a + 0.001:
		_root.modulate.a = start_a
	queue_free()


## Host the shared BiomeAmbient over splash art (in front of art, behind chrome).
## Prefer reparenting the live kit over a second particle system.
func attach_ambient(ambient: Node) -> void:
	if ambient == null or not is_instance_valid(ambient):
		return
	if not _built:
		_build()
	if _ambient_host == null or not is_instance_valid(_ambient_host):
		return
	if _hosted_ambient == ambient:
		return
	detach_ambient()
	_hosted_ambient = ambient
	_ambient_home = ambient.get_parent()
	_ambient_home_index = ambient.get_index() if _ambient_home != null else -1
	if _ambient_home != null:
		_ambient_home.remove_child(ambient)
	_ambient_host.add_child(ambient)
	if ambient.has_method("setup"):
		ambient.call("setup", Vector2(DESIGN.x, ART_H))
	if ambient.has_method("mouse_filter_ignore_tree"):
		ambient.call("mouse_filter_ignore_tree")


func detach_ambient() -> void:
	if _hosted_ambient == null:
		return
	var ambient: Node = _hosted_ambient
	_hosted_ambient = null
	if is_instance_valid(ambient) and ambient.get_parent() == _ambient_host:
		_ambient_host.remove_child(ambient)
	if is_instance_valid(ambient) and _ambient_home != null and is_instance_valid(_ambient_home):
		_ambient_home.add_child(ambient)
		if _ambient_home_index >= 0:
			var max_i: int = maxi(0, _ambient_home.get_child_count() - 1)
			_ambient_home.move_child(ambient, mini(_ambient_home_index, max_i))
		if ambient.has_method("setup"):
			ambient.call("setup", Vector2(DESIGN.x, DESIGN.y))
	_ambient_home = null
	_ambient_home_index = -1


func hosted_ambient() -> Node:
	return _hosted_ambient


func ambient_emitting() -> bool:
	if _hosted_ambient == null or not is_instance_valid(_hosted_ambient):
		return false
	if _hosted_ambient.has_method("total_particle_amount"):
		if int(_hosted_ambient.call("total_particle_amount")) <= 0:
			return false
	if _hosted_ambient.has_method("is_enabled") and not bool(_hosted_ambient.call("is_enabled")):
		return false
	## Any kit emitter still on counts as "emitting during splash".
	for name in ["FarSpores", "HollowFireflies"]:
		var p: Node = _hosted_ambient.get_node_or_null(name)
		if p is CPUParticles2D and (p as CPUParticles2D).emitting:
			return true
	var near_l: Node = _hosted_ambient.find_child("NearMossL", true, false)
	if near_l is CPUParticles2D and (near_l as CPUParticles2D).emitting:
		return true
	return false


func narration_text() -> String:
	if _narration == null:
		return ""
	return str(_narration.text)


func narration_page_index() -> int:
	return _page_index


func narration_page_count() -> int:
	return _pages.size()


func chrome_texts() -> Dictionary:
	return {
		"biome": str(_chrome_biome.text) if _chrome_biome else "",
		"dungeon": str(_chrome_dungeon.text) if _chrome_dungeon else "",
		"delves": str(_chrome_delves.text) if _chrome_delves else "",
		"continue": str(_cue_label.text) if _cue_label else "",
	}


func was_skipped() -> bool:
	return _skipped


func current_alpha() -> float:
	if _root == null:
		return 0.0
	return _root.modulate.a


static func biome_slug(biome_name: String) -> String:
	return str(biome_name).strip_edges().to_lower().replace(" ", "_")


## Legacy single-string key (unused fallback only once .p1/.p2/.p3 exist).
static func narration_key_for_name(biome_name: String) -> String:
	return "splash.biome.%s" % biome_slug(biome_name)


static func narration_page_key(biome_name: String, page: int) -> String:
	return "splash.biome.%s.p%d" % [biome_slug(biome_name), page]


## Ordered page texts for a biome. Prefers .p1/.p2/.p3; legacy single key is fallback only.
## A page left blank in the script editor is skipped, so an area can arrive in one or two lines.
static func narration_pages_for_name(biome_name: String) -> PackedStringArray:
	var pages := PackedStringArray()
	for i in range(1, 4):
		var key := narration_page_key(biome_name, i)
		if PLAYER_COPY.has_key(key):
			var line: String = PLAYER_COPY.text(key, "")
			if line.strip_edges() != "":
				pages.append(line)
	if pages.is_empty():
		var legacy := narration_key_for_name(biome_name)
		if PLAYER_COPY.has_key(legacy):
			pages.append(PLAYER_COPY.text(legacy, ""))
	return pages


static func art_short_for_name(biome_name: String) -> String:
	var parts: PackedStringArray = str(biome_name).strip_edges().to_lower().split(" ")
	if parts.is_empty() or parts[0] == "":
		return "verdant"
	return str(parts[0])


## True when any page key exists (.p1 preferred; any .pN counts). Legacy alone does not.
static func has_narration(biome_name: String) -> bool:
	for i in range(1, 4):
		if PLAYER_COPY.has_key(narration_page_key(biome_name, i)):
			return true
	return false


## Campaign map→biome enter for tip biomes b1–b5. Endless / unknown skip splash.
static func shows_for_biome(biome_id: String) -> bool:
	return str(biome_id).strip_edges() in CAMPAIGN_BIOME_IDS


func _on_play_in_tween_finished() -> void:
	_in_tween = null
	_finish_play_in()


func _layout_letterbox_bars() -> void:
	if _letter_top == null or _letter_bottom == null:
		return
	_letter_top.size = Vector2(DESIGN.x, LETTER_H)
	_letter_bottom.size = Vector2(DESIGN.x, LETTER_H)
	_letter_bottom.position = Vector2(0, DESIGN.y - LETTER_H)


func _prepare_letterbox_in() -> void:
	_layout_letterbox_bars()
	if _letter_top:
		_letter_top.position = Vector2(0, -LETTER_H)
	if _letter_bottom:
		_letter_bottom.position = Vector2(0, DESIGN.y)
	if _chrome_box:
		_chrome_box.pivot_offset = Vector2(120, 40)
		_chrome_box.scale = Vector2(1.08, 1.08)
		_chrome_box.modulate.a = 0.0


func _snap_letterbox_in() -> void:
	_layout_letterbox_bars()
	if _letter_top:
		_letter_top.position = Vector2.ZERO
	if _letter_bottom:
		_letter_bottom.position = Vector2(0, DESIGN.y - LETTER_H)


func _snap_chrome_title_in() -> void:
	if _chrome_box == null:
		return
	_chrome_box.scale = Vector2.ONE
	_chrome_box.modulate.a = 1.0


func _play_letterbox_and_title_in() -> void:
	_layout_letterbox_bars()
	var tw := JuiceUi.process_tween(self)
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _letter_top:
		tw.tween_property(_letter_top, "position:y", 0.0, LETTER_SLIDE_S)
	if _letter_bottom:
		tw.tween_property(_letter_bottom, "position:y", DESIGN.y - LETTER_H, LETTER_SLIDE_S)
	if _chrome_box:
		tw.tween_property(_chrome_box, "modulate:a", 1.0, LETTER_SLIDE_S * 1.2)
		tw.tween_property(_chrome_box, "scale", Vector2.ONE, LETTER_SLIDE_S * 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _play_letterbox_and_title_out() -> void:
	var chrome_y0 := _chrome_box.position.y if _chrome_box else 0.0
	var tw := JuiceUi.process_tween(self)
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if _letter_top:
		tw.tween_property(_letter_top, "position:y", -LETTER_H, LETTER_SLIDE_S)
	if _letter_bottom:
		tw.tween_property(_letter_bottom, "position:y", DESIGN.y, LETTER_SLIDE_S)
	if _chrome_box:
		tw.tween_property(_chrome_box, "position:y", chrome_y0 - 12.0, LETTER_SLIDE_S)
		tw.tween_property(_chrome_box, "modulate:a", 0.0, LETTER_SLIDE_S)
	await JuiceUi.await_tween(self, tw)


func _snap_letterbox_out() -> void:
	if _letter_top:
		_letter_top.position.y = -LETTER_H
	if _letter_bottom:
		_letter_bottom.position.y = DESIGN.y
	if _chrome_box:
		_chrome_box.modulate.a = 0.0


func _finish_play_in() -> void:
	if _play_in_finished:
		return
	_play_in_finished = true
	play_in_done.emit()


## Click / skip input: advance page, or dismiss on the last page (same cue stays).
## Slice 7 portal cutscenes: first click dismisses the whole splash (BoardSequences
## then jumps wake/map → reveal → house).
func _request_skip() -> void:
	if _dismissed_emitted:
		return
	## Click anytime: finish an in-flight soft swap so the next page can start.
	if _page_tween != null and is_instance_valid(_page_tween):
		_page_tween.kill()
		_page_tween = null
		_page_swap_busy = false
		if _narration != null and is_instance_valid(_narration):
			if _page_index >= 0 and _page_index < _pages.size():
				_narration.text = str(_pages[_page_index])
			_narration.modulate.a = 1.0
			_layout_narration_bar()
	## Still dissolving in: snap to full alpha so page advance stays readable.
	if _in_tween != null and is_instance_valid(_in_tween):
		_in_tween.kill()
		_in_tween = null
		if _root != null and is_instance_valid(_root):
			_root.modulate.a = 1.0
		_finish_play_in()
	elif not _play_in_finished:
		if _root != null and is_instance_valid(_root):
			_root.modulate.a = 1.0
		_finish_play_in()
	## Portal cutscene, or an area seen before: one click skips the rest of the pages.
	if _portal_cutscene_skip or _seen_before or _skip_all:
		_dismiss_from_input()
		return
	if _pages.size() > 0 and _page_index < _pages.size() - 1:
		_advance_page()
		return
	_dismiss_from_input()


func _dismiss_from_input() -> void:
	if _dismissed_emitted:
		return
	_skipped = true
	_dismissed_emitted = true
	if _hold_skip != null:
		_hold_skip.disarm()
	if _in_tween != null and is_instance_valid(_in_tween):
		_in_tween.kill()
		_in_tween = null
	if _page_tween != null and is_instance_valid(_page_tween):
		_page_tween.kill()
		_page_tween = null
	# Always unblock play_in (idempotent). Skip may land before, during, or after the dissolve.
	_finish_play_in()
	dismissed.emit()


func _advance_page() -> void:
	if _pages.is_empty() or _page_index >= _pages.size() - 1:
		_dismiss_from_input()
		return
	_page_index += 1
	_apply_page_text(true)


func _apply_page_text(soft_swap: bool) -> void:
	if _narration == null:
		return
	var next_text := ""
	if _page_index >= 0 and _page_index < _pages.size():
		next_text = str(_pages[_page_index])
	if not soft_swap or next_text == str(_narration.text):
		_narration.text = next_text
		_narration.modulate.a = 1.0
		_layout_narration_bar()
		return
	_page_swap_busy = true
	if _page_tween != null and is_instance_valid(_page_tween):
		_page_tween.kill()
		_page_tween = null
	## Soft text swap only — whole-splash dissolve stays for enter/exit.
	_page_tween = create_tween()
	_page_tween.set_trans(Tween.TRANS_SINE)
	_page_tween.set_ease(Tween.EASE_IN_OUT)
	_page_tween.tween_property(_narration, "modulate:a", 0.0, 0.12)
	_page_tween.tween_callback(func() -> void:
		if _narration == null or not is_instance_valid(_narration):
			return
		_narration.text = next_text
		_layout_narration_bar()
	)
	_page_tween.tween_property(_narration, "modulate:a", 1.0, 0.16)
	_page_tween.finished.connect(func() -> void:
		_page_tween = null
		_page_swap_busy = false
	, CONNECT_ONE_SHOT)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _is_skip_event(event):
		get_viewport().set_input_as_handled()
		## Esc skips the whole arrival, every page, any time.
		_skip_all = event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE
		_request_skip()


func _on_root_gui_input(event: InputEvent) -> void:
	if _is_skip_event(event):
		get_viewport().set_input_as_handled()
		_request_skip()


func _is_skip_event(event: InputEvent) -> bool:
	## B1-09: mouse wheel does not advance / skip intro splash pages.
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			return false
		return mb.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventScreenTouch and event.pressed:
		return true
	if event is InputEventKey and event.pressed and not event.echo:
		return true
	return false


func _build() -> void:
	if _built and _root != null and is_instance_valid(_root):
		_apply_copy()
		return
	_built = true
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_root_gui_input)
	_root.modulate.a = 0.0
	add_child(_root)

	## Opaque full-viewport floor so the fight wheel/hotbar under this layer never
	## peeks through gaps (taller expand viewports) or while art fades in/out.
	## Matches project.godot default_clear_color / letterbox bars.
	var backing := ColorRect.new()
	backing.name = "FullBacking"
	backing.color = Color(0.102, 0.09, 0.078, 1.0)
	backing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backing.z_as_relative = false
	backing.z_index = -30
	_root.add_child(backing)

	var bar_col := Color(0.102, 0.09, 0.078, 1.0)
	_letter_top = ColorRect.new()
	_letter_top.name = "LetterboxTop"
	_letter_top.color = bar_col
	_letter_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letter_top.z_as_relative = false
	_letter_top.z_index = 60
	_root.add_child(_letter_top)
	_letter_bottom = ColorRect.new()
	_letter_bottom.name = "LetterboxBottom"
	_letter_bottom.color = bar_col
	_letter_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letter_bottom.z_as_relative = false
	_letter_bottom.z_index = CHROME_Z - 1
	_root.add_child(_letter_bottom)
	_layout_letterbox_bars()

	## Art stack sits below BiomeAmbient absolute z (−7…9). Chrome sits above (CHROME_Z).
	_art = TextureRect.new()
	_art.name = "Art"
	_art.position = Vector2(0, 0)
	_art.size = Vector2(DESIGN.x, ART_H)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.z_as_relative = false
	_art.z_index = -20
	_art.texture = _resolve_bg_tex()
	## Slice 7: per-biome tint over Crystal (or white when Pixel owns the frame).
	_art.modulate = _art_modulate
	_root.add_child(_art)

	var vignette := TextureRect.new()
	vignette.name = "Vignette"
	vignette.position = Vector2(0, 0)
	vignette.size = Vector2(DESIGN.x, ART_H)
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.z_as_relative = false
	vignette.z_index = -19
	vignette.texture = _make_vignette()
	_root.add_child(vignette)

	var fade := TextureRect.new()
	fade.name = "BottomFade"
	## Sit just above the narration bar top so the blend still meets the taller panel.
	fade.position = Vector2(0, DESIGN.y - BAR_H - 44.0)
	fade.size = Vector2(DESIGN.x, 72)
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.z_as_relative = false
	fade.z_index = -18
	fade.texture = _make_bottom_fade()
	_root.add_child(fade)

	## Ground mist: over the art, its dark corners and Sprout's shadow, behind Sprout and the monsters.
	_mist = TextureRect.new()
	_mist.name = "GroundMist"
	_mist.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mist.stretch_mode = TextureRect.STRETCH_SCALE
	_mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mist.z_as_relative = false
	_mist.z_index = -17
	_mist.visible = false

	_sprout_shadow = ColorRect.new()
	_sprout_shadow.name = "SproutShadow"
	_sprout_shadow.color = Color(0x12 / 255.0, 0x26 / 255.0, 0x1b / 255.0, 0.6)
	_sprout_shadow.position = SPROUT_SHADOW_POS
	_sprout_shadow.size = SPROUT_SHADOW_SIZE
	_sprout_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprout_shadow.z_as_relative = false
	_sprout_shadow.z_index = -17
	_root.add_child(_sprout_shadow)
	## Same depth as the shadow and added after it: the mist drifts over the shadow.
	_root.add_child(_mist)

	_sprout = TextureRect.new()
	_sprout.name = "Sprout"
	## Visual Picker: left of the vista so he stares down the six monsters.
	_sprout.position = SPROUT_POS
	_sprout.size = SPROUT_SIZE
	_sprout.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprout.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprout.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprout.z_as_relative = false
	_sprout.z_index = -16
	_sprout_side_frames.clear()
	_sprout_side_i = 0
	_sprout_side_t = 0.0
	for i in 4:
		var side_path: String = SPROUT_SIDE_IDLE % i
		if ResourceLoader.exists(side_path):
			var side_tex: Texture2D = load(side_path) as Texture2D
			if side_tex != null:
				_sprout_side_frames.append(side_tex)
	if not _sprout_side_frames.is_empty():
		_sprout.texture = _sprout_side_frames[0]
	elif ResourceLoader.exists(SPROUT_SIDE_PATH):
		_sprout.texture = load(SPROUT_SIDE_PATH)
	elif ResourceLoader.exists(SPROUT_PATH):
		_sprout.texture = load(SPROUT_PATH)
	_root.add_child(_sprout)
	## His shadow lies under the feet you can see, on the ground line the monsters share.
	var seen: Rect2 = sprout_visible_rect()
	if seen.size.x > 0.0:
		_sprout_shadow.position = Vector2(seen.get_center().x - SPROUT_SHADOW_SIZE.x * 0.5, seen.end.y - SPROUT_SHADOW_SIZE.y * 0.5)

	## Seeded starting-wheel monsters across the landscape (behind chrome, over art).
	## Above the shared ambient kit too (its haze and motes reach z 9): a haze drawn over
	## a black shape would tint it, and these must stay pure black.
	_monster_host = Control.new()
	_monster_host.name = "MonsterVista"
	_monster_host.position = Vector2.ZERO
	_monster_host.size = Vector2(DESIGN.x, ART_H)
	_monster_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_monster_host.z_as_relative = false
	_monster_host.z_index = MONSTER_Z
	_root.add_child(_monster_host)

	## Shared BiomeAmbient reparents here: in front of art/sprout, behind chrome.
	## No duplicate one-off particle system (old Verdant fireflies removed).
	_ambient_host = Node2D.new()
	_ambient_host.name = "AmbientHost"
	_ambient_host.z_as_relative = false
	_ambient_host.z_index = 0
	_root.add_child(_ambient_host)

	_chrome_box = VBoxContainer.new()
	_chrome_box.name = "Chrome"
	_chrome_box.position = CHROME_POS
	_chrome_box.add_theme_constant_override("separation", 8)
	_chrome_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chrome_box.z_as_relative = false
	_chrome_box.z_index = CHROME_Z
	_root.add_child(_chrome_box)

	## One wood plate: the area name, with "Dungeon N" written small under it.
	## (Two loose boxes in the corner read like test readouts.)
	var plate_col := VBoxContainer.new()
	plate_col.name = "TitleCol"
	plate_col.add_theme_constant_override("separation", 0)
	plate_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chrome_biome = _chrome_label(true)
	plate_col.add_child(_chrome_biome)
	_chrome_dungeon = _chrome_label(false)
	_chrome_dungeon.name = "DungeonLine"
	plate_col.add_child(_chrome_dungeon)
	_chrome_box.add_child(_wrap_plate(plate_col, true))
	## Trip count: author-only readout. Hidden in player builds, kept for the editor.
	_chrome_delves = _chrome_label(false)
	var count_plate := _wrap_plate(_chrome_delves, false)
	count_plate.name = "TripCountPlate"
	count_plate.visible = DEV.on()
	_chrome_box.add_child(count_plate)

	_narration_bar = Panel.new()
	_narration_bar.name = "NarrationBar"
	_narration_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_narration_bar.z_as_relative = false
	_narration_bar.z_index = CHROME_Z
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = Color("1A120E")
	bar_style.border_color = Color("7A4E2B")
	bar_style.border_width_top = 6
	## Even content margins so 2–5 line narrations share the same inset.
	bar_style.content_margin_left = 20
	bar_style.content_margin_right = 20
	bar_style.content_margin_top = 20
	bar_style.content_margin_bottom = 20
	_narration_bar.add_theme_stylebox_override("panel", bar_style)
	_root.add_child(_narration_bar)

	var inner := Panel.new()
	inner.name = "NarrationInner"
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 20
	inner.offset_top = 20
	inner.offset_right = -20
	inner.offset_bottom = -20
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inner_style := StyleBoxFlat.new()
	inner_style.bg_color = Color("211610")
	inner_style.border_color = Color("3B2618")
	inner_style.set_border_width_all(4)
	inner.add_theme_stylebox_override("panel", inner_style)
	_narration_bar.add_child(inner)

	_narration = Label.new()
	_narration.name = "Narration"
	_narration.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_narration.max_lines_visible = NARR_MAX_LINES
	_narration.add_theme_font_size_override("font_size", 36)
	_narration.add_theme_constant_override("line_spacing", 6)
	_narration.add_theme_color_override("font_color", Color("E9D3A1"))
	_narration.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_narration.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_narration.z_as_relative = false
	_narration.z_index = CHROME_Z
	_root.add_child(_narration)

	_cue_row = HBoxContainer.new()
	_cue_row.name = "Cue"
	_cue_row.alignment = BoxContainer.ALIGNMENT_END
	_cue_row.add_theme_constant_override("separation", 8)
	_cue_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cue_row.z_as_relative = false
	_cue_row.z_index = CHROME_Z
	_root.add_child(_cue_row)

	_cue_leaf = TextureRect.new()
	_cue_leaf.name = "CueLeaf"
	_cue_leaf.custom_minimum_size = Vector2(24, 24)
	_cue_leaf.size = Vector2(24, 24)
	_cue_leaf.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cue_leaf.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cue_leaf.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cue_leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var leaf_path := LEAF_FINAL if ResourceLoader.exists(LEAF_FINAL) else LEAF_PATH
	if ResourceLoader.exists(leaf_path):
		_cue_leaf.texture = load(leaf_path)
	_cue_row.add_child(_cue_leaf)

	_cue_label = Label.new()
	_cue_label.name = "CueLabel"
	_cue_label.add_theme_font_size_override("font_size", 17)
	_cue_label.add_theme_color_override("font_color", Color("EFE0B6"))
	_cue_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cue_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cue_row.add_child(_cue_label)

	_hold_skip = HOLD_SKIP.new()
	_hold_skip.name = "HoldSkip"
	_hold_skip.z_as_relative = false
	## Polish: the top letterbox bar sits at z 60, so the hold-to-skip cue at CHROME_Z (50)
	## was hidden behind it. Draw it on the bar, like the other top chrome.
	_hold_skip.z_index = 61
	_root.add_child(_hold_skip)
	_hold_skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_hold_skip.offset_left = -CUE_RIGHT - HOLD_SKIP.SIZE.x
	_hold_skip.offset_right = -CUE_RIGHT
	_hold_skip.offset_top = 20.0
	_hold_skip.offset_bottom = 20.0 + HOLD_SKIP.SIZE.y
	_hold_skip.completed.connect(_dismiss_from_input)

	_apply_copy()
	_layout_narration_bar()
	_start_leaf_bob()


func _apply_copy() -> void:
	var biome_name := str(_ctx.get("biome_name", ""))
	var dungeon_n := int(_ctx.get("dungeon_index", 1))
	var delves_n := int(_ctx.get("delves", 0))
	if _chrome_biome:
		_chrome_biome.text = PLAYER_COPY.fill("splash.chrome.biome", {"name": biome_name}, biome_name)
		## Crimson Pro Bold biome title on opaque cream plaque — dark ink, cream outline.
		GAME_FONTS.dress_card_title(_chrome_biome, 32)
		_chrome_biome.add_theme_color_override("font_color", Color("2a1810"))
		_chrome_biome.add_theme_constant_override("outline_size", 3)
		_chrome_biome.add_theme_color_override("font_outline_color", Color("fff3d6"))
		_chrome_biome.modulate = Color(1, 1, 1, 1)
	if _chrome_dungeon:
		_chrome_dungeon.text = PLAYER_COPY.fill("splash.chrome.dungeon", {"n": dungeon_n}, "Dungeon %s" % dungeon_n)
		## Nunito subtitle — dark on cream plaque, full alpha.
		GAME_FONTS.dress_body(_chrome_dungeon, 17, true)
		_chrome_dungeon.add_theme_color_override("font_color", Color("3a2414"))
		_chrome_dungeon.add_theme_constant_override("outline_size", 2)
		_chrome_dungeon.add_theme_color_override("font_outline_color", Color("fff3d6"))
		_chrome_dungeon.modulate = Color(1, 1, 1, 1)
	if _chrome_delves:
		_chrome_delves.text = PLAYER_COPY.fill("splash.chrome.delves", {"n": delves_n}, "Outings: %s" % delves_n)
		GAME_FONTS.dress_body(_chrome_delves, 17, false)
	if _cue_label:
		if _seen_before:
			_cue_label.text = PLAYER_COPY.text("splash.chrome.again", "click to go in")
		else:
			_cue_label.text = PLAYER_COPY.text("splash.chrome.continue", "click anytime")
		GAME_FONTS.dress_body(_cue_label, 17, false)
	## Seeded starting-wheel monsters (skip on portal/shortcut art overrides).
	_rebuild_monster_vista()
	## Package D portal/shortcut: explicit Nib keys. Else biome .p1/.p2/.p3 pages.
	if _nib_line_keys.size() > 0:
		_pages = PackedStringArray()
		var nib_vars: Dictionary = _ctx.get("nib_vars", {}) if typeof(_ctx.get("nib_vars", {})) == TYPE_DICTIONARY else {}
		for key in _nib_line_keys:
			var k := str(key)
			var line := PLAYER_COPY.fill(k, nib_vars, "")
			## Per-biome key missing → fall back to generic nib.portal.* / nib.shortcut.*.
			if line.strip_edges() == "":
				var generic := _generic_nib_key(k)
				if generic != "" and generic != k:
					line = PLAYER_COPY.fill(generic, nib_vars, PLAYER_COPY.text(generic, ""))
			if line.strip_edges() != "":
				_pages.append(line)
	else:
		_pages = narration_pages_for_name(biome_name)
	## Been here before: the first page is enough.
	if _seen_before and _pages.size() > 1:
		_pages = _pages.slice(0, 1)
	if _page_index < 0 or (_pages.size() > 0 and _page_index >= _pages.size()):
		_page_index = 0
	if _narration:
		## Missing Spin pages → blank Label (still show splash). Never invent copy.
		_apply_page_text(false)
	## attach_ambient may _build() before play_in fills _ctx; re-resolve art here.
	if _art:
		_art.texture = _resolve_bg_tex()
	if _built:
		_layout_narration_bar()


## Size the narration bar for up to 5 lines with even padding; widen the label
## so wrap uses most of the panel. Cue stays bottom-right and clear of text.
func _layout_narration_bar() -> void:
	if _narration_bar == null or _narration == null:
		return
	var bar_y: float = DESIGN.y - BAR_H
	_narration_bar.position = Vector2(0, bar_y)
	_narration_bar.size = Vector2(DESIGN.x, BAR_H)

	var text_w: float = DESIGN.x - NARR_PAD_X * 2.0
	## Pin wrap width first; Label has no get_content_height — measure via lines.
	_narration.size = Vector2(text_w, NARR_LINE_PX * float(NARR_MAX_LINES))
	var content_h: float = _measure_narration_height()
	_narration.size = Vector2(text_w, content_h)

	var cue_band: float = CUE_H + CUE_BOTTOM
	var text_zone_top: float = bar_y + NARR_PAD_Y
	var text_zone_bot: float = bar_y + BAR_H - cue_band - CUE_GAP
	var text_zone_h: float = maxf(0.0, text_zone_bot - text_zone_top)
	## Center 1–5 line blocks in the text zone so every biome gets even padding.
	var narr_y: float = text_zone_top + maxf(0.0, (text_zone_h - content_h) * 0.5)
	## Clamp so the last line never crosses into the cue band / bar border.
	var max_narr_y: float = text_zone_bot - content_h
	if max_narr_y < text_zone_top:
		narr_y = text_zone_top
		_narration.size = Vector2(text_w, maxf(NARR_LINE_PX, text_zone_h))
	else:
		narr_y = clampf(narr_y, text_zone_top, max_narr_y)
	_narration.position = Vector2(NARR_PAD_X, narr_y)

	if _cue_row != null:
		_cue_row.position = Vector2(DESIGN.x - CUE_RIGHT - CUE_W, bar_y + BAR_H - CUE_BOTTOM - CUE_H)
		_cue_row.size = Vector2(CUE_W, CUE_H)


## Label does not expose get_content_height; lines × line_height is the fit measure.
func _measure_narration_height() -> float:
	if _narration == null:
		return NARR_LINE_PX
	var lines: int = _narration.get_line_count()
	if lines < 1:
		lines = 1
	lines = mini(lines, NARR_MAX_LINES)
	var line_h: float = float(_narration.get_line_height())
	if line_h < 1.0:
		line_h = NARR_LINE_PX
	## Never taller than the room above the cue; line_h is the real font's, not a guess.
	var max_h: float = BAR_H - NARR_PAD_Y - CUE_H - CUE_BOTTOM - CUE_GAP
	return minf(float(lines) * line_h, max_h)


func narration_rect() -> Rect2:
	if _narration == null:
		return Rect2()
	return Rect2(_narration.position, _narration.size)


func narration_bar_rect() -> Rect2:
	if _narration_bar == null:
		return Rect2()
	return Rect2(_narration_bar.position, _narration_bar.size)


func cue_rect() -> Rect2:
	if _cue_row == null:
		return Rect2()
	return Rect2(_cue_row.position, _cue_row.size)


func narration_line_count() -> int:
	if _narration == null:
		return 0
	return _narration.get_line_count()


func narration_content_height() -> float:
	return _measure_narration_height()


func _chrome_label(plate: bool) -> Label:
	var lab := Label.new()
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if plate:
		## Option A: Crimson Pro Bold key title (wax color applied in _apply_copy).
		GAME_FONTS.dress_card_title(lab, 32)
		lab.add_theme_color_override("font_color", BIOME_COLORS.of_id("b1"))
		lab.add_theme_constant_override("outline_size", 2)
		lab.add_theme_color_override("font_outline_color", BIOME_COLORS.TITLE_OUTLINE)
	else:
		GAME_FONTS.dress_body(lab, 17, true)
		lab.add_theme_color_override("font_color", Color("EFE0B6"))
	return lab


## The six monsters of the wheel ahead, as black shapes on Sprout's ground line.
## Which monsters, and their order in splash_monster_ids(), is exactly what was handed in.
## Portal/shortcut overrides keep the art plate alone (no wheel roster).
func _rebuild_monster_vista() -> void:
	_clear_monster_vista()
	if _mist != null and is_instance_valid(_mist):
		_mist.visible = false
	if _monster_host == null or not is_instance_valid(_monster_host):
		return
	## Portal / shortcut splash art is a different plate — leave the vista empty.
	if _art_override != "":
		_monster_host.visible = false
		return
	_monster_host.visible = true
	var ids: Array = []
	var raw: Variant = _ctx.get("monsters", [])
	if typeof(raw) == TYPE_ARRAY or typeof(raw) == TYPE_PACKED_STRING_ARRAY:
		for entry in raw:
			var mid := str(entry).strip_edges()
			if mid != "":
				ids.append(mid)
	## Cap at six seats (starting wheel size).
	while ids.size() > MONSTER_SEATS:
		ids.pop_back()
	if ids.is_empty():
		return
	var art = _ensure_dungeon_art()
	for i in ids.size():
		var spr := _make_monster_sprite(str(ids[i]), art)
		if spr != null:
			_monster_host.add_child(spr)
			_monster_sprites.append(spr)
	var fixed: Variant = _ctx.get("layout_seed", null)
	if typeof(fixed) == TYPE_INT or typeof(fixed) == TYPE_FLOAT:
		_layout_seed = int(fixed)
		_layout_seed_picked = true
	elif not _layout_seed_picked:
		_layout_seed = _fresh_layout_seed()
		_layout_seed_picked = true
	_layout_monsters()


## Stand every monster on the foreground ground as an irregular horde, clear of Sprout.
func _layout_monsters() -> void:
	var n: int = _monster_sprites.size()
	if n == 0:
		return
	var sprout_r: Rect2 = sprout_visible_rect()
	var x0: float = (sprout_r.end.x if sprout_r.size.x > 0.0 else SPROUT_POS.x + SPROUT_SIZE.x) + SPROUT_GAP
	var ground: float = ground_y()
	if _mist != null and is_instance_valid(_mist):
		_mist.texture = _make_mist()
		_mist.position = Vector2(0.0, ground - MIST_RISE)
		_mist.size = Vector2(DESIGN.x, MIST_RISE + MIST_SINK)
		_mist.visible = true
	var widths: Array = []
	for spr in _monster_sprites:
		var rel: Rect2 = spr.get_meta("visible_rel", Rect2())
		var k: float = float(spr.get_meta("fit_scale", 1.0))
		spr.scale = Vector2(k, k)
		widths.append(rel.size.x * k)
	var plan: Dictionary = layout_lefts(widths, x0, MONSTER_BAND_X1, _layout_seed)
	var shrink: float = float(plan["shrink"])
	var depth := RandomNumberGenerator.new()
	depth.seed = _layout_seed + 7919
	## Alternate back and front rows in shuffled order so neighbours rarely share a line.
	var offsets: Array = []
	for i in n:
		if i % 2 == 0:
			offsets.append(depth.randf_range(-HORDE_DEPTH_BACK, -4.0))
		else:
			offsets.append(depth.randf_range(4.0, HORDE_DEPTH_FRONT))
	for i in range(n - 1, 0, -1):
		var j: int = depth.randi_range(0, i)
		var tmp = offsets[i]
		offsets[i] = offsets[j]
		offsets[j] = tmp
	for i in n:
		var spr := _monster_sprites[i] as AnimatedSprite2D
		var rel: Rect2 = spr.get_meta("visible_rel", Rect2())
		if spr.flip_h:
			rel = Rect2(Vector2(-rel.end.x, rel.position.y), rel.size)
		var k: float = float(spr.get_meta("fit_scale", 1.0)) * shrink
		spr.scale = Vector2(k, k)
		spr.position = Vector2(float(plan["lefts"][i]) - rel.position.x * k, ground + float(offsets[i]) - rel.end.y * k)
	## Monsters standing farther back are drawn first.
	var drawing: Array = _monster_sprites.duplicate()
	drawing.sort_custom(func(p, q): return monster_visible_rect(_monster_sprites.find(p)).end.y < monster_visible_rect(_monster_sprites.find(q)).end.y)
	for i in drawing.size():
		_monster_host.move_child(drawing[i], i)


func _clear_monster_vista() -> void:
	for spr in _monster_sprites:
		if spr != null and is_instance_valid(spr):
			spr.queue_free()
	_monster_sprites.clear()
	if _monster_host != null and is_instance_valid(_monster_host):
		for c in _monster_host.get_children():
			_monster_host.remove_child(c)
			c.queue_free()


func _ensure_dungeon_art():
	if _dungeon_art != null and is_instance_valid(_dungeon_art):
		return _dungeon_art
	_dungeon_art = DUNGEON_ART.new()
	## Keep off-tree; facing/wheel idle strips load via ResourceLoader.
	if _dungeon_art.has_method("setup"):
		_dungeon_art.setup()
	return _dungeon_art


func _make_monster_sprite(monster_id: String, art) -> AnimatedSprite2D:
	var frames := SpriteFrames.new()
	frames.add_animation("idle")
	frames.set_animation_loop("idle", true)
	frames.set_animation_speed("idle", MONSTER_IDLE_FPS)
	var tex_list: Array = []
	if art != null and art.has_method("monster_idle"):
		var idle: Variant = art.monster_idle(monster_id)
		if typeof(idle) == TYPE_ARRAY:
			tex_list = idle
	## A picture that fills its whole frame (the Mimic's close-up of its teeth) would be a
	## plain black box. Its older still has an outline, so that one stands in here.
	if not tex_list.is_empty() and tex_list[0] is Texture2D and is_plain_box(tex_list[0] as Texture2D):
		var stills: Variant = art.get("extra_monsters") if art != null else null
		if typeof(stills) == TYPE_DICTIONARY and (stills as Dictionary).get(monster_id) is Texture2D:
			var still_tex := (stills as Dictionary)[monster_id] as Texture2D
			if not is_plain_box(still_tex):
				tex_list = [still_tex]
	for tex in tex_list:
		if tex is Texture2D:
			frames.add_frame("idle", tex as Texture2D)
	if frames.get_frame_count("idle") < 1:
		## Last resort: still PNG from MONSTER_PNG via art.monster_still when available.
		var still: Texture2D = null
		if art != null and art.has_method("monster_still"):
			still = art.monster_still(monster_id) as Texture2D
		if still != null:
			frames.add_frame("idle", still)
		else:
			return null
	var spr := AnimatedSprite2D.new()
	spr.name = "SplashMonster_%s" % monster_id
	spr.sprite_frames = frames
	spr.centered = true
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	## What can be seen of it over every idle frame, measured from the picture's middle
	## (a centred sprite draws each frame around its own middle). Clear space around the
	## art is left out, so the feet that stand on the ground are the ones you can see.
	var rel := Rect2()
	for fi in frames.get_frame_count("idle"):
		var ft: Texture2D = frames.get_frame_texture("idle", fi)
		if ft == null:
			continue
		var px: Rect2i = visible_px(ft)
		var r := Rect2(Vector2(px.position) - ft.get_size() * 0.5, Vector2(px.size))
		rel = r if rel.size == Vector2.ZERO else rel.merge(r)
	if rel.size.x < 1.0 or rel.size.y < 1.0:
		rel = Rect2(-32.0, -32.0, 64.0, 64.0)
	var scale_n: float = 3.0
	var ratio: Vector2 = wheel_ratio(monster_id, art)
	var sprout_h: float = sprout_visible_rect().size.y
	if sprout_h <= 0.0:
		sprout_h = SPROUT_SIZE.y * 59.0 / 64.0
	if ratio.x > 0.0 and ratio.y > 0.0:
		var target: Vector2 = ratio * sprout_h * splash_emphasis(monster_id)
		## Uniform scale. When the splash uses different art (the Mimic), keep the same visual area.
		scale_n = sqrt((target.x / rel.size.x) * (target.y / rel.size.y))
	else:
		scale_n = minf(sprout_h * 0.85 / rel.size.x, sprout_h * 0.85 / rel.size.y)
	spr.scale = Vector2(scale_n, scale_n)
	## Look left, at Sprout: mirror the pictures that are drawn looking right.
	var want_flip: bool = splash_flip_h(monster_id)
	spr.flip_h = want_flip
	## A pure black shape, on every frame.
	spr.material = silhouette_material()
	spr.modulate = Color.BLACK
	spr.set_meta("monster_id", monster_id)
	spr.set_meta("want_flip_h", want_flip)
	spr.set_meta("visible_rel", rel)
	spr.set_meta("fit_scale", scale_n)
	spr.set_meta("silhouette", true)
	spr.play("idle")
	return spr


func _wrap_plate(lab: Control, plate: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## High-contrast opaque plaque so biome name reads at a glance (Dec 24 audit 24).
	## Fully opaque cream parchment + brass — never a faint translucent chip.
	var style := StyleBoxFlat.new()
	style.bg_color = Color("f0e6d8")
	style.bg_color.a = 1.0
	style.set_border_width_all(3)
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.set_corner_radius_all(6)
	if plate:
		style.border_color = Color("c9a45c")
	else:
		style.border_color = Color("8a693e")
	panel.add_theme_stylebox_override("panel", style)
	panel.modulate = Color(1, 1, 1, 1)
	panel.set_meta("parchment_plate", true)
	panel.set_meta("plaque_opaque", true)
	panel.add_child(lab)
	## Dark ink + cream outline so the biome name never fades into the art.
	for l in lab.find_children("*", "Label", true, false) + ([lab] if lab is Label else []):
		var label := l as Label
		label.add_theme_color_override("font_color", Color("2a1810"))
		label.add_theme_color_override("font_outline_color", Color("fff3d6"))
		label.add_theme_constant_override("outline_size", 3)
		label.modulate = Color(1, 1, 1, 1)
	return panel


func _start_leaf_bob() -> void:
	if _cue_leaf == null:
		return
	var base_y: float = _cue_leaf.position.y
	_cue_tween = create_tween()
	_cue_tween.set_loops()
	_cue_tween.set_trans(Tween.TRANS_SINE)
	_cue_tween.set_ease(Tween.EASE_IN_OUT)
	_cue_tween.tween_property(_cue_leaf, "position:y", base_y - 2.0, 0.4)
	_cue_tween.tween_property(_cue_leaf, "position:y", base_y, 0.4)


func _resolve_bg_tex() -> Texture2D:
	if _art_override != "" and ResourceLoader.exists(_art_override):
		var ov = load(_art_override)
		if ov != null:
			return ov
	var biome_name := str(_ctx.get("biome_name", ""))
	var short := art_short_for_name(biome_name)
	var painted := "res://assets/ui/biome_splash/bg_%s.png" % short
	var placeholder := "res://assets/ui/biome_splash/bg_%s_placeholder.png" % short
	var fallback := "res://assets/ui/biome_full/bg_wheel_%s.png" % _biome_id
	if ResourceLoader.exists(painted):
		var painted_tex = load(painted)
		if painted_tex != null:
			return painted_tex
	if ResourceLoader.exists(placeholder):
		var ph_tex = load(placeholder)
		if ph_tex != null:
			return ph_tex
	if ResourceLoader.exists(fallback):
		var fb_tex = load(fallback)
		if fb_tex != null:
			return fb_tex
	return null


func _make_vignette() -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([
		Color(11 / 255.0, 7 / 255.0, 6 / 255.0, 0.0),
		Color(11 / 255.0, 7 / 255.0, 6 / 255.0, 0.7),
	])
	g.offsets = PackedFloat32Array([0.45, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.45)
	tex.fill_to = Vector2(0.95, 0.45)
	return tex


## Clear at the top, palest at the ground line, clear again just under it. Tinted by the area.
func _make_mist() -> GradientTexture2D:
	var tint: Color = BIOME_COLORS.of_id(_biome_id).lerp(Color.WHITE, 0.6)
	var clear_c := Color(tint.r, tint.g, tint.b, 0.0)
	var g := Gradient.new()
	g.colors = PackedColorArray([clear_c, Color(tint.r, tint.g, tint.b, MIST_ALPHA), clear_c])
	g.offsets = PackedFloat32Array([0.0, MIST_RISE / (MIST_RISE + MIST_SINK), 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 16
	tex.height = 148
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	return tex


func _make_bottom_fade() -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([
		Color(11 / 255.0, 7 / 255.0, 6 / 255.0, 0.0),
		Color(11 / 255.0, 7 / 255.0, 6 / 255.0, 0.85),
	])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 16
	tex.height = 72
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	return tex


## nib.portal.ashen.1 → nib.portal.1 ; nib.shortcut.crystal.2 → nib.shortcut.2
func _generic_nib_key(key: String) -> String:
	for prefix in ["nib.portal.", "nib.shortcut."]:
		if not key.begins_with(prefix):
			continue
		var rest := key.substr(prefix.length())
		var dot := rest.find(".")
		if dot < 0:
			return key
		return prefix + rest.substr(dot + 1)
	return ""
