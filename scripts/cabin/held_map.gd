extends Control
## Sprout's point of view, holding Grandpa's map. Not a zoom of the cabin wall.
## Space (handled by the parent) closes it. Click Verdant Hollow to start a normal
## run. A later biome's wax stamp is launchable once its lever portal is open.
## Visual Picker Option A (Dec 24 2026): Illuminated Parchment Chart — gilt folio
## chrome, clear lantern route, glowing stop nodes, parchment boss hover capsules.
## Navigation / unlock / lantern progression unchanged.

signal start_asked(index: int, shortcut: bool, endless: bool)
signal cheat_asked(action: String)
signal closed

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const DEV := preload("res://scripts/dev_flag.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const AwaitUtil := preload("res://scripts/await_util.gd")
## Title and badge names printed as text, for the unlettered map (off until it exists).
const MAP_WORDS := preload("res://scripts/cabin/map_words.gd")
const CHROME := preload("res://scripts/ui/illuminated_map_chrome.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")

## Map v4 B plate (lettered parchment + goblin fists). Fall back to v3, then the
## living plate, then the older inked plate.
const HELD_PLATE := "map/held/map_in_hands_v4b.png"
const HELD_PLATE_FALLBACK := "map/held/map_in_hands_v3.png"
const HELD_PLATE_FALLBACK_INK := "map/held/map_in_hands_living.png"
const HELD_PLATE_FALLBACK_OLD := "map/held/map_in_hands.png"
const SHEET := Vector2(1680, 1040)
## Wax badge sprites (seal + dashed ring + curved name). Centre = seal centre.
## Source PNGs are 176×176; drawn at 220 with Nearest (mock_v4_b / compose_v4).
const BADGE_SIZE := Vector2(220, 220)
const BADGE_HALF := 110.0
## Route ink stops just outside each badge's dashed ring (86 × 220/176 ≈ 108).
const ROUTE_TRIM := 108.0
## Wax stamp draw/hit size (was 56; +25% with the bigger badges).
const STAMP_SIZE := 70.0
const STAMP_HALF := 35.0
## Current-seal glow under a launchable stamp (160 × 220/176 = 200).
const GLOW_SIZE := 200.0
const GLOW_HALF := 100.0
## Cabin→Verdant trail starts lower on the v3/v4 plate (no START HERE banner).
const ROUTE_CABIN_Y := 332.0
## Where the one-line note about the Lantern's road sits on the sheet.
const LANTERN_NOTE_R := Rect2(1096, 318, 330, 110)
## Stamp hit centres on the held plate (1680×1040 screen space).
## Cabin → Verdant → Crystal Cavern → Ashen → Cinder → Shadow.
const TRAIL: Array[Vector2] = [
	Vector2(816, ROUTE_CABIN_Y),
	Vector2(962, 363),
	Vector2(648, 473),
	Vector2(998, 567),
	Vector2(659, 672),
	Vector2(1020, 798),
]
## Per-biome Deadly patrol lanes (offsets from TRAIL[i+1]). Slot k = k-th telegraph id.
## Feet sit left of the wax stamp (names live to the right). Offsets ×1.15 so
## walkers clear the bigger v4 B badges (compose_v4 lane_push).
const LANES := {
	"b1": [{"at": Vector2(-120, 37), "dx": 41.0}],
	"b2": [{"at": Vector2(-124, 18), "dx": 46.0}, {"at": Vector2(-97, 101), "dx": 41.0}],
	"b3": [{"at": Vector2(-124, 18), "dx": 46.0}, {"at": Vector2(-97, 101), "dx": 41.0}],
	"b4": [{"at": Vector2(-124, 18), "dx": 46.0}, {"at": Vector2(-97, 101), "dx": 41.0}],
	"b5": [
		{"at": Vector2(-124, 9), "dx": 46.0},
		{"at": Vector2(-156, 87), "dx": 41.0},
		{"at": Vector2(-55, 115), "dx": 37.0},
	],
}
const ENDLESS_AT := Vector2(410, 856)
## Map stamp wax — shared with HUD biome title (scripts/ui/biome_colors.gd).
const _BIOME_COLORS := preload("res://scripts/ui/biome_colors.gd")
const WAX := _BIOME_COLORS.WAX
## Pool id → stamp filename slug (assets/ui/map/stamps/stamp_<slug>_<state>.png).
const POOL_SLUG := {
	"b1": "verdant_hollow",
	"b2": "crystal_cavern",
	"b3": "ashen_crypt",
	"b4": "cinder_forge",
	"b5": "shadow_abyss",
	"endless": "endless",
}
## Spin COPY-FINALS map chrome (verbatim stubs until Jam keys land).
const TIP_CLICK := "Click to set off"
const TIP_START := "START HERE"
## Retired living-plate START HERE banner rect (v3/v4 plate has no painted banner).
const START_BANNER := Rect2(805, 163, 280, 54)
const TIP_ENDLESS_SEALED := "ENDLESS · SEALED"
const TIP_ENDLESS_SEALED_SUB := "Opens when you clear the Shadow Abyss"
const TIP_ENDLESS_SEALED_SUB_LEVER := "Opens when you pull the Shadow Abyss lever"
const LABEL_UNMAPPED := "%s · unmapped"
const KNOWN_MODULATE := Color(0.62, 0.58, 0.52)
const START_BANNER_BOTTOM := Vector2(945, 217)
## Endless badge clear zone (seal centre ± half). Labels sit to the right / below.
## Badge right edge ≈ 520 at 220 px; keep side copy clear of the disc.
const ENDLESS_LABEL_RIGHT := Vector2(540, 820)
## Deepest score sits below the Endless badge (badge bottom ≈ 966).
const ENDLESS_BEST_AT := Vector2(290, 978)

var _sheet: Control
var _ink: RouteInk
## The Lantern's road: a faint glow from the cabin to the bottom, once Nib has said
## where the Lantern must go.
var _lantern_trail: LanternTrail
var _lantern_note: Label
## Small lantern on the cabin→Verdant leg while the loadout is lit.
var _lantern_route_icon: TextureRect
## Illuminated folio rim + compass (look only).
var _folio: IlluminatedFolio
## Warm lantern orbs at biome stops (unlocked / active / cleared).
var _lantern_stops: LanternStops
var _monsters: Control
var _pins: Control
## Stamp WhyNot / Launch hits sit above living monsters so hover tips still work.
var _hits: Control
var _hands: Hands
var _tip: Label
## Review reel (and similar): keep the tip up until present()/clear_sticky_tip.
var _tip_sticky: bool = false
var _cheat_box: VBoxContainer
var _rules: Dictionary = {}
var _state: Dictionary = {}
var _monsters_by_id: Dictionary = {}
var _read_only: bool = false
var _going: bool = false
var _lane_rng := RandomNumberGenerator.new()
## Living/ChatGPT plate already paints biome names, START HERE, and Endless sealed.
## Skip always-on code name Labels that would smear over that paint.
var _plate_paints_names: bool = false
## v3 wax badges already carry curved biome names — never draw code names beside seals.
var _badges_carry_names: bool = false
var _reveal_pool: String = ""
var _shortcut_reveal: String = ""
var _reduce_motion: bool = false
## Web (or selftest force): static fog/glow, no walker bob — cuts idle per-frame cost.
var _web_idle: bool = false
var _path_lines: Array = []


## Sum of per-biome patrol lanes (b1..b5). Spawn never exceeds this.
static func living_walker_budget() -> int:
	var n := 0
	for pool in LANES.keys():
		var lanes: Variant = LANES[pool]
		if typeof(lanes) == TYPE_ARRAY:
			n += (lanes as Array).size()
	return n


func setup() -> void:
	name = "HeldMap"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	var scrim := ColorRect.new()
	scrim.color = Color("1a1410")
	scrim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)
	_sheet = Control.new()
	_sheet.name = "Sheet"
	## Doop map-in-hands plate is already full 1680×1040 POV (hands baked in).
	_sheet.position = Vector2.ZERO
	_sheet.size = SHEET
	_sheet.pivot_offset = SHEET * 0.5
	_sheet.scale = Vector2.ONE
	_sheet.rotation = 0.0
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)
	var paper := TextureRect.new()
	paper.name = "HeldPlate"
	var plate_tex: Texture2D = KIT.ui_tex(HELD_PLATE)
	paper.texture = plate_tex
	## v4 B / v3 plates: badges carry names; trails are code-drawn.
	_badges_carry_names = plate_tex != null
	## Living / older inked fallbacks still paint names — hide duplicate Labels.
	_plate_paints_names = false
	if paper.texture == null:
		paper.texture = KIT.ui_tex(HELD_PLATE_FALLBACK)
		_badges_carry_names = paper.texture != null
	if paper.texture == null:
		paper.texture = KIT.ui_tex(HELD_PLATE_FALLBACK_INK)
		_plate_paints_names = paper.texture != null
		_badges_carry_names = false
	if paper.texture == null:
		paper.texture = KIT.ui_tex(HELD_PLATE_FALLBACK_OLD)
		_plate_paints_names = paper.texture != null
		_badges_carry_names = false
	if paper.texture == null:
		paper.texture = KIT.ui_tex("map/map_close_v2.png")
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.stretch_mode = TextureRect.STRETCH_KEEP
	paper.mouse_filter = Control.MOUSE_FILTER_STOP
	paper.position = Vector2.ZERO
	paper.size = SHEET
	_sheet.add_child(paper)
	if MAP_WORDS.on() and _badges_carry_names:
		var map_title: Label = MAP_WORDS.make_title(KIT.copy_text(MAP_WORDS.TITLE_COPY_KEY))
		## Illuminated chart: biome / map title uses Crimson Pro Bold.
		CHROME.dress_biome_title(map_title, MAP_WORDS.TITLE_SIZE)
		_sheet.add_child(map_title)
	## Illuminated folio rim + compass rose (under route ink, above plate).
	_folio = IlluminatedFolio.new()
	_folio.name = "IlluminatedFolio"
	_folio.size = SHEET
	_folio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_folio.z_index = 1
	_sheet.add_child(_folio)
	## Route ink draws the dashed trails (lettered plates have none printed).
	_ink = RouteInk.new()
	_ink.size = SHEET
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink.modulate = Color(1, 1, 1, 0.95 if _badges_carry_names else 0.45)
	_ink.trim_radius = ROUTE_TRIM if _badges_carry_names else 0.0
	_ink.z_index = 2
	_sheet.add_child(_ink)
	_lantern_stops = LanternStops.new()
	_lantern_stops.name = "LanternStops"
	_lantern_stops.size = SHEET
	_lantern_stops.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lantern_stops.z_index = 3
	_sheet.add_child(_lantern_stops)
	_lantern_trail = LanternTrail.new()
	_lantern_trail.name = "LanternTrail"
	_lantern_trail.size = SHEET
	_lantern_trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lantern_trail.z_index = 4
	_lantern_trail.visible = false
	_sheet.add_child(_lantern_trail)
	_lantern_note = Label.new()
	_lantern_note.name = "LanternNote"
	_lantern_note.visible = false
	_lantern_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lantern_note.z_index = 11
	## Illuminated chart: Nunito route / chrome copy on parchment.
	const LEG := preload("res://scripts/ui/text_legibility.gd")
	CHROME.dress_route_label(_lantern_note, LEG.FLOOR_MAP_NOTE, false)
	_lantern_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lantern_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lantern_note.position = LANTERN_NOTE_R.position
	_lantern_note.size = LANTERN_NOTE_R.size
	_sheet.add_child(_lantern_note)
	_lantern_route_icon = TextureRect.new()
	_lantern_route_icon.name = "LanternRouteIcon"
	_lantern_route_icon.visible = false
	_lantern_route_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lantern_route_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lantern_route_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lantern_route_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lantern_route_icon.z_index = 12
	_lantern_route_icon.size = Vector2(48, 48)
	_sheet.add_child(_lantern_route_icon)
	## Dare / daily note slips retired from the map (logic still runs in cabin/main).
	## Living Deadlies above route ink / badges. Stamp hits sit higher still so
	## WhyNot / Launch tips win when a walker overlaps the seal (Abyss Lantern tip).
	_monsters = Control.new()
	_monsters.name = "Monsters"
	_monsters.size = SHEET
	_monsters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_monsters.z_index = 6
	_sheet.add_child(_monsters)
	_pins = Control.new()
	_pins.name = "Pins"
	_pins.size = SHEET
	_pins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pins.z_index = 5
	_sheet.add_child(_pins)
	_hits = Control.new()
	_hits.name = "Hits"
	_hits.size = SHEET
	_hits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hits.z_index = 10
	_sheet.add_child(_hits)
	_tip = Label.new()
	_tip.name = "StampTip"
	_tip.visible = false
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Above the hover peel and the stamps, so the words are never behind a seal.
	_tip.z_index = 14
	const LEG_TIP := preload("res://scripts/ui/text_legibility.gd")
	CHROME.dress_route_label(_tip, LEG_TIP.FLOOR_MAP_TIP + 4, false)
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	## Autowrap stays OFF until _show_tip_at measures width; enabling wrap on a
	## zero-width Label turns the first hover into a one-glyph-per-line cream slab.
	_tip.autowrap_mode = TextServer.AUTOWRAP_OFF
	## Illuminated parchment tip plate (replaces the dark plank look).
	_tip.add_theme_stylebox_override("normal", CHROME.tip_style())
	_sheet.add_child(_tip)
	_build_close()
	## Plate already draws Sprout's hands — skip procedural mitts (and their
	## infinite hop tween / redraw). Keep the node for API compatibility.
	_hands = Hands.new()
	_hands.visible = false
	_hands.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hands.set_process(false)
	_hands.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_hands)
	if DEV.on():
		_build_cheats()
		DevChrome.listen(func(on: bool) -> void:
			if _cheat_box != null and is_instance_valid(_cheat_box):
				_cheat_box.visible = on
		)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_set_living_active(is_visible_in_tree())


## Living Deadlies: pause anim + patrol when the plate is not on screen.
func _set_living_active(on: bool) -> void:
	if _monsters == null:
		return
	for c in _monsters.get_children():
		if c.has_method("set_map_active"):
			c.call("set_map_active", on)


## Headless / tip-smoke: count live MapMonster children on the sheet.
func living_monster_count() -> int:
	if _monsters == null:
		return 0
	var n := 0
	for c in _monsters.get_children():
		if str(c.name).begins_with("MapMonster_"):
			n += 1
	return n


## True when every living walker has paused its idle/patrol (_map_active false).
func living_monsters_paused() -> bool:
	if _monsters == null:
		return true
	for c in _monsters.get_children():
		if not str(c.name).begins_with("MapMonster_"):
			continue
		if bool(c.get("_map_active")):
			return false
	return true


## Looping pin tweens (fog drift + stamp glow) still stepping while the map is open.
func idle_loop_tween_count() -> int:
	if _pins == null:
		return 0
	var n := 0
	for c in _pins.get_children():
		if not c.has_meta("loop_tw"):
			continue
		var tw: Variant = c.get_meta("loop_tw")
		if tw is Tween and is_instance_valid(tw) and (tw as Tween).is_valid() and (tw as Tween).is_running():
			n += 1
	return n


## Walkers with bob `_process` enabled (web idle budget keeps this at 0).
func living_bob_process_count() -> int:
	if _monsters == null:
		return 0
	var n := 0
	for c in _monsters.get_children():
		if not str(c.name).begins_with("MapMonster_"):
			continue
		if c.is_processing():
			n += 1
	return n


## Walkers whose facing strip is still advancing (web idle pauses them).
func living_body_playing_count() -> int:
	if _monsters == null:
		return 0
	var n := 0
	for c in _monsters.get_children():
		if not str(c.name).begins_with("MapMonster_"):
			continue
		var body: Variant = c.get_node_or_null("Body")
		if body is AnimatedSprite2D and (body as AnimatedSprite2D).is_playing():
			n += 1
	return n


## Patrol tweens still running (web idle skips patrol entirely).
func living_patrol_running_count() -> int:
	if _monsters == null:
		return 0
	var n := 0
	for c in _monsters.get_children():
		if not str(c.name).begins_with("MapMonster_"):
			continue
		var patrol: Variant = c.get("_patrol")
		if patrol is Tween and is_instance_valid(patrol) and (patrol as Tween).is_valid() and (patrol as Tween).is_running():
			n += 1
	return n


func web_idle_budget_on() -> bool:
	return _web_idle


static func clear_facing_cache_for_tests() -> void:
	MapMonster.clear_facing_cache_for_tests()


static func facing_frames_same(id: String, frames: SpriteFrames) -> bool:
	var cached: SpriteFrames = MapMonster.facing_frames_cached(id)
	return cached != null and cached == frames


func set_map_monster_stats(on: bool) -> void:
	MapMonster.include_stats = on
	if visible:
		_rebuild()


## Tests / staged shots: lift a walker and show (or hide) its hover capsule.
func force_living_hover(monster_id: String, on: bool = true) -> bool:
	if _monsters == null or monster_id == "":
		return false
	var want := "MapMonster_%s" % monster_id
	for c in _monsters.get_children():
		if c.name != want:
			continue
		if c.has_method("_on_hover"):
			c.call("_on_hover", on)
			return true
	return false


## True when that walker's hover capsule is built and visible.
func living_hover_tag_visible(monster_id: String) -> bool:
	if _monsters == null or monster_id == "":
		return false
	var want := "MapMonster_%s" % monster_id
	for c in _monsters.get_children():
		if c.name != want:
			continue
		var tag: Control = c.get_node_or_null("Tag") as Control
		return tag != null and tag.visible
	return false


## Destination stamp is on the parchment (unlocked), even when not a start floor.
func destination_visible(pool: String) -> bool:
	return _pin_with_meta(pool, "destination_visible") != null


## Fresh-start launch hit exists for this pool (is_biome_startable / Endless open).
func destination_launchable(pool: String) -> bool:
	return _launch_hit(pool) != null


func _pin_with_meta(pool: String, flag: String) -> Control:
	if _pins == null or pool == "":
		return null
	for child in _pins.get_children():
		if not (child is Control):
			continue
		if str(child.get_meta("pool_id", "")) != pool:
			continue
		if bool(child.get_meta(flag, false)):
			return child as Control
	return null


func _launch_hit(pool: String) -> Button:
	if pool == "":
		return null
	var want := "LaunchHit_%s" % pool
	for host in [_hits, _pins]:
		if host == null:
			continue
		for child in host.get_children():
			if child is Button and child.name == want:
				return child as Button
	return null


func present(rules: Dictionary, state: Dictionary, monsters_by_id: Dictionary = {}, opts: Dictionary = {}) -> void:
	_rules = rules
	_state = state
	_monsters_by_id = monsters_by_id
	_read_only = bool(opts.get("read_only", false))
	_reveal_pool = str(opts.get("reveal", ""))
	## Slice 3: shortcut_reveal / badge / path chrome retired.
	_shortcut_reveal = ""
	_reduce_motion = bool(opts.get("reduce_motion", false))
	## Itch web: cut idle cost while the plate sits open. Selftest can force via opts.
	_web_idle = OS.has_feature("web") or bool(opts.get("web_idle_budget", false))
	MapMonster.web_idle_budget = _web_idle
	_going = false
	_tip_sticky = false
	_hide_tip()
	_rebuild()
	visible = true
	## Resume patrol/idle after rebuild (visibility notify can race before children exist).
	_set_living_active(true)
	# Fresh pencil shows on this open, then clears so the next view is inked solid.
	if not _read_only:
		SHELL.clear_pencil_fresh(_state)
	var focus_pool := str(opts.get("focus_pool", ""))
	if focus_pool != "":
		call_deferred("_pulse_focus_stamp", focus_pool)
	if _reveal_pool != "":
		call_deferred("_play_reveal_fog", _reveal_pool)


func _rebuild() -> void:
	## Kill looping glow/badge tweens before freeing pins (avoids set_loops errors).
	for c in _pins.get_children():
		_kill_peel_tween(c)
		if c.has_meta("loop_tw"):
			var loop_tw: Variant = c.get_meta("loop_tw")
			if loop_tw is Tween and is_instance_valid(loop_tw):
				(loop_tw as Tween).kill()
		_pins.remove_child(c)
		c.queue_free()
	if _hits != null:
		for c in _hits.get_children():
			_hits.remove_child(c)
			c.queue_free()
	_clear_monsters()
	_clear_path_lines()
	var solid := 1
	for i in range(1, 5):
		if SHELL.biome_unlocked(_rules, _state, i):
			solid += 1
		else:
			break
	var fresh_segs: Array = []
	var fresh_raw: Variant = _state.get("pencil_fresh", [])
	if typeof(fresh_raw) == TYPE_ARRAY or typeof(fresh_raw) == TYPE_PACKED_STRING_ARRAY:
		var biomes_for_fresh: Array = SHELL.biomes_of(_rules)
		for raw_fresh in fresh_raw:
			var fid := str(raw_fresh)
			if fid == "" or fid == str(_rules.get("endless", {}).get("id", "endless")):
				continue
			for bi in biomes_for_fresh.size():
				if str((biomes_for_fresh[bi] as Dictionary).get("id", "")) == fid:
					# Segment bi connects TRAIL[bi] → TRAIL[bi+1] (cabin→b1 is 0).
					fresh_segs.append(bi)
					break
	_refresh_lantern_trail()
	_ink.pts = PackedVector2Array(TRAIL)
	_ink.solid = solid
	_ink.fresh = fresh_segs
	_ink.trim_radius = ROUTE_TRIM if _badges_carry_names else 0.0
	_ink.queue_redraw()
	var stop_kinds: Array = []
	var biomes: Array = SHELL.biomes_of(_rules)
	for i in mini(5, biomes.size()):
		var b: Dictionary = biomes[i]
		var pool := str(b.get("id", "b%d" % (i + 1)))
		var spot: Vector2 = TRAIL[i + 1]
		## Slice 2: launch uses is_biome_startable (lever / Abyss cabinet).
		## Visible if portal-known OR startable (Abyss can start without a lever).
		var launchable: bool = SHELL.is_biome_startable(_rules, _state, i)
		var unlocked: bool = SHELL.biome_unlocked(_rules, _state, i) or launchable
		## Illuminated lantern-stop glow: active = startable, cleared = portal open
		## but not the current start, unlocked = known, else locked/fog.
		var stop_kind := "locked"
		if launchable:
			stop_kind = "active"
		elif unlocked and SHELL.portal_opened(_state, pool):
			stop_kind = "cleared"
		elif unlocked:
			stop_kind = "unlocked"
		stop_kinds.append({"at": spot, "kind": stop_kind})
		if not unlocked:
			_add_fog_unknown(spot, str(b.get("name", pool)), pool)
			if pool == "b5":
				_add_abyss_lantern_seal(spot, false)
		elif launchable:
			_add_stamp(spot, str(b.get("name", pool)), pool, WAX.get(pool, KIT.INK), i, false, true)
			_spawn_pool_monsters(pool, spot)
		else:
			## Known: flat ink, no hit, no hover affordance.
			_add_stamp(spot, str(b.get("name", pool)), pool, WAX.get(pool, KIT.INK), i, false, false)
			_spawn_pool_monsters(pool, spot)
			if pool == "b5":
				## Open, but its door only opens for Grandpa's Lantern carried down.
				_add_abyss_lantern_seal(spot, true)
	var endless_name := str(_rules.get("endless", {}).get("name", "Endless"))
	## Badge under seal for both sealed and unlocked Endless.
	_add_badge(ENDLESS_AT, "endless", false, endless_name)
	if bool(_state.get("endless_unlocked", false)):
		_add_stamp(ENDLESS_AT, endless_name, "endless", WAX["endless"], 0, true, true)
		var best: int = int(_state.get("endless_best", 0))
		if best > 0:
			var best_txt: String = KIT.fill_text("endless.best", {"n": best})
			if best_txt.strip_edges() == "":
				best_txt = "Deepest: %s" % best
			## Below the Endless badge so the score never covers the wax disc.
			_add_endless_best(ENDLESS_BEST_AT, best_txt)
		## v3 badge already says ENDLESS — skip the always-on open tip (copy question
		## for Spin: keep map.endless.open as hover-only, or retire it).
		if not _badges_carry_names:
			var open_tip: String = KIT.copy_text("map.endless.open")
			if open_tip.strip_edges() != "":
				_add_name(ENDLESS_LABEL_RIGHT, open_tip, true, true)
	else:
		var sealed: String = KIT.copy_text("map.endless.sealed")
		if sealed.strip_edges() == "":
			sealed = TIP_ENDLESS_SEALED
		_add_locked(ENDLESS_AT, sealed, "endless")
		## Sealed sub stays on hover tip for v3; always-on line only on ink fallback.
		var will_on: bool = preload("res://scripts/will_rules.gd").is_on(_rules)
		var sealed_sub: String = KIT.copy_text("map.endless.sealed_will" if will_on else "map.endless.sealed_sub")
		if sealed_sub.strip_edges() == "":
			sealed_sub = TIP_ENDLESS_SEALED_SUB if will_on else TIP_ENDLESS_SEALED_SUB_LEVER
		if sealed_sub.strip_edges() != "" and not _plate_paints_names and not _badges_carry_names:
			_add_name(ENDLESS_LABEL_RIGHT + Vector2(0, 36), sealed_sub, false, true)
	## Cabin foot of the road always reads as a warm lantern node when the chart is open.
	stop_kinds.insert(0, {"at": TRAIL[0], "kind": "unlocked"})
	if _lantern_stops != null:
		_lantern_stops.stops = stop_kinds
		_lantern_stops.queue_redraw()
	## v3 plate has no START HERE banner — players start from the Verdant seal.


## Illuminated folio chrome is present (tests / repot).
func illuminated_folio_on() -> bool:
	return _folio != null and is_instance_valid(_folio) and _folio.visible


## Count of lantern-stop markers currently drawn (cabin + biomes).
func lantern_stop_count() -> int:
	if _lantern_stops == null:
		return 0
	return _lantern_stops.stops.size()


## Earliest biome the shell will actually start (Verdant, then lever-open floors).
func _first_launchable_index() -> int:
	var biomes: Array = SHELL.biomes_of(_rules)
	for i in mini(5, biomes.size()):
		if SHELL.can_start(_rules, _state, i):
			return i
	return -1


func _launch_first_available() -> void:
	var idx := _first_launchable_index()
	if idx < 0 or _pins == null:
		return
	var biomes: Array = SHELL.biomes_of(_rules)
	if idx >= biomes.size():
		return
	var pool := str((biomes[idx] as Dictionary).get("id", ""))
	var seal := _pins.get_node_or_null("Stamp_%s" % pool) as WaxStamp
	if seal != null:
		await _start_from_stamp(seal, idx, false)
		return
	_start_from_pin(idx, true, false)


func _add_start(spot: Vector2, biome_name: String, open: bool) -> void:
	var flag := TextureRect.new()
	flag.texture = KIT.load_tex("overlays/map_flag.png")
	flag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flag.stretch_mode = TextureRect.STRETCH_KEEP
	flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flag.size = Vector2(40, 56)
	flag.position = spot + Vector2(-20, -78)
	_pins.add_child(flag)
	var dot := NodeDot.new()
	dot.wax = WAX["b1"]
	dot.position = spot + Vector2(-14, -14)
	dot.size = Vector2(28, 28)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pins.add_child(dot)
	_add_name(spot + Vector2(-130, 18), biome_name, true)
	if not open or _read_only:
		return
	var hit := _hit_button(Rect2(spot + Vector2(-150, -90), Vector2(280, 170)))
	hit.mouse_entered.connect(func() -> void:
		_show_tip_at(spot + Vector2(0, -100), TIP_START)
	)
	hit.mouse_exited.connect(func() -> void:
		_hide_tip()
	)
	hit.pressed.connect(func() -> void:
		_start_from_pin(0, false, false)
	)
	_hits.add_child(hit)


func _pulse_focus_stamp(pool: String) -> void:
	if pool == "" or _pins == null:
		return
	var stamp := _pins.get_node_or_null("Stamp_%s" % pool) as Control
	if stamp == null:
		return
	var spot := stamp.position + stamp.pivot_offset
	if JuiceUi.reduce_motion_enabled(self) or _reduce_motion:
		stamp.scale = Vector2.ONE
		return
	stamp.pivot_offset = Vector2(STAMP_HALF, STAMP_HALF)
	var tw := JuiceUi.process_tween(self)
	tw.tween_property(stamp, "scale", Vector2.ONE * 0.9, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(stamp, "scale", Vector2.ONE * 1.06, 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(stamp, "scale", Vector2.ONE, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_spawn_ink_ring(spot)


func _spawn_ink_ring(center: Vector2) -> void:
	var ring := ColorRect.new()
	ring.name = "InkRingRipple"
	ring.color = Color(0.16, 0.10, 0.08, 0.55)
	ring.size = Vector2(STAMP_SIZE, STAMP_SIZE)
	ring.position = center - ring.size * 0.5
	ring.pivot_offset = ring.size * 0.5
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.z_index = 6
	_pins.add_child(ring)
	var tw := JuiceUi.process_tween(self)
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(1.85, 1.85), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.finished.connect(func() -> void:
		if is_instance_valid(ring):
			ring.queue_free()
	, CONNECT_ONE_SHOT)


func _phase_offset_for_pool(pool: String) -> float:
	var h := int(pool.hash())
	return float(absi(h) % 160) / 100.0


func _find_stamp_for_pool(pool: String) -> WaxStamp:
	return _pins.get_node_or_null("Stamp_%s" % pool) as WaxStamp


func _add_badge(spot: Vector2, slug: String, fogged: bool = false, ring_name: String = "") -> void:
	if _pins == null or slug == "":
		return
	var stem := slug
	if fogged and slug == "shadow_abyss":
		stem = "shadow_abyss_fogged"
	var tex: Texture2D = KIT.ui_tex("map/badges/badge_%s.png" % stem)
	if tex == null:
		return
	var badge := TextureRect.new()
	badge.name = "Badge_%s" % slug
	badge.texture = tex
	badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	## 176 source → BADGE_SIZE with Nearest (v4 B is 220).
	badge.stretch_mode = TextureRect.STRETCH_SCALE
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size = BADGE_SIZE
	badge.position = spot - Vector2(BADGE_HALF, BADGE_HALF)
	badge.z_index = 0
	if MAP_WORDS.on() and ring_name.strip_edges() != "":
		badge.add_child(MAP_WORDS.make_ring(slug, ring_name))
	_pins.add_child(badge)


func _add_stamp(
	spot: Vector2,
	biome_name: String,
	pool: String,
	wax: Color,
	index: int,
	endless: bool,
	launchable: bool = true
) -> void:
	var slug := str(POOL_SLUG.get(pool, pool))
	## Endless badge is added once in _rebuild before sealed/unlocked branches.
	if not endless:
		_add_badge(spot, slug, false, biome_name)
	var seal := WaxStamp.new()
	seal.name = "Stamp_%s" % pool
	seal.wax = wax
	seal.pool_slug = slug
	seal.set_stamp_state("idle")
	seal.position = spot + Vector2(-STAMP_HALF, -STAMP_HALF)
	seal.size = Vector2(STAMP_SIZE, STAMP_SIZE)
	seal.pivot_offset = Vector2(STAMP_HALF, STAMP_SIZE)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.set_meta("pool_id", pool)
	seal.set_meta("destination_visible", true)
	seal.set_meta("launchable", launchable and not _read_only)
	## Known (unlocked, not startable): flat ink, no peel / hover.
	if not launchable and not endless:
		seal.modulate = KNOWN_MODULATE
	_pins.add_child(seal)
	if launchable and not endless and not _read_only:
		_add_node_glow(spot, pool)
	var name_at := spot + Vector2(36, 8)
	if endless:
		name_at = spot + Vector2(-90, 36)
	_add_name(name_at, biome_name, true)
	## Visible destination without a fresh-start floor: keep the stamp, skip launch hit.
	if _read_only or not launchable:
		if not _read_only:
			var why := _hit_button(Rect2(spot + Vector2(-40, -40), Vector2(280, 110)))
			why.name = "WhyNot_%s" % pool
			var warn := _blocked_start_tip(pool)
			why.mouse_entered.connect(func() -> void:
				_show_tip_at(spot + Vector2(0, -48), warn)
			)
			why.mouse_exited.connect(_hide_tip)
			why.pressed.connect(func() -> void:
				_show_tip_at(spot + Vector2(0, -48), warn)
			)
			_hits.add_child(why)
		return
	var hit_rect := Rect2(spot + Vector2(-100, -40), Vector2(220, 130)) if endless else Rect2(spot + Vector2(-40, -40), Vector2(280, 110))
	var hit := _hit_button(hit_rect)
	hit.name = "LaunchHit_%s" % pool
	hit.set_meta("pool_id", pool)
	hit.set_meta("map_launch", true)
	hit.mouse_entered.connect(func() -> void:
		_peel(seal, true)
		seal.set_stamp_state("hover")
		_show_tip_at(spot + Vector2(0, -48), TIP_CLICK)
	)
	hit.mouse_exited.connect(func() -> void:
		_peel(seal, false)
		if not _going:
			seal.set_stamp_state("idle")
		_hide_tip()
	)
	## Await the flatten tween so start_asked still fires after press.
	hit.pressed.connect(func() -> void:
		await _start_from_stamp(seal, index, endless)
	)
	_hits.add_child(hit)


func _add_locked(spot: Vector2, biome_name: String, pool: String) -> void:
	var endless := pool == "endless"
	if endless:
		## Sealed stamp sits on top of badge_endless.png (same badge for both states).
		var seal := WaxStamp.new()
		seal.name = "Locked_%s" % pool
		seal.wax = WAX.get(pool, KIT.INK)
		seal.pool_slug = "endless"
		seal.sealed = true
		seal.set_stamp_state("idle")
		seal.position = spot + Vector2(-STAMP_HALF, -STAMP_HALF)
		seal.size = Vector2(STAMP_SIZE, STAMP_SIZE)
		seal.pivot_offset = Vector2(STAMP_HALF, STAMP_HALF)
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seal.set_meta("pool_id", pool)
		seal.set_meta("destination_visible", false)
		seal.set_meta("launchable", false)
		_pins.add_child(seal)
	else:
		var blob := ColorRect.new()
		blob.name = "Locked_%s" % pool
		blob.color = Color("2a2218")
		blob.size = Vector2(36, 28)
		blob.position = spot + Vector2(-18, -14)
		blob.mouse_filter = Control.MOUSE_FILTER_IGNORE
		blob.set_meta("pool_id", pool)
		blob.set_meta("destination_visible", false)
		blob.set_meta("launchable", false)
		_pins.add_child(blob)
	var label := biome_name
	if endless:
		label = TIP_ENDLESS_SEALED
	## Biome / Endless sealed names: badges or living plate carry them — skip always-on.
	_add_name(spot + Vector2(28, -8) if not endless else spot + Vector2(-90, 36), label, false)
	if endless and not _read_only:
		var hit := _hit_button(Rect2(spot + Vector2(-100, -40), Vector2(220, 130)))
		## Grandpa's Will on: clear the Abyss. Off: the last lever.
		var will_on: bool = preload("res://scripts/will_rules.gd").is_on(_rules)
		var sealed_sub: String = KIT.copy_text("map.endless.sealed_will" if will_on else "map.endless.sealed_sub")
		if sealed_sub.strip_edges() == "":
			sealed_sub = TIP_ENDLESS_SEALED_SUB if will_on else TIP_ENDLESS_SEALED_SUB_LEVER
		## Badge already names Endless; hover tip is the sealed sub line.
		var sealed_tip := sealed_sub if (_badges_carry_names or not _plate_paints_names) else TIP_ENDLESS_SEALED
		if sealed_tip.strip_edges() == "":
			sealed_tip = TIP_ENDLESS_SEALED
		hit.mouse_entered.connect(func() -> void:
			_show_tip_at(spot + Vector2(0, -48), sealed_tip)
		)
		hit.mouse_exited.connect(func() -> void:
			_hide_tip()
		)
		_hits.add_child(hit)


## Unknown biome: fog bank, no hit, no hover.
func _add_fog_unknown(spot: Vector2, biome_name: String, pool: String) -> void:
	var slug := str(POOL_SLUG.get(pool, pool))
	## Badge under fog; Shadow Abyss uses the fogged badge art.
	_add_badge(spot, slug, pool == "b5", biome_name)
	## ASSETS D1 uses crystal/ashen/cinder/shadow — map from pool.
	var fog_slug: String = str({
		"b2": "crystal", "b3": "ashen", "b4": "cinder", "b5": "shadow",
	}.get(pool, "crystal"))
	var fog := TextureRect.new()
	fog.name = "Fog_%s" % pool
	fog.texture = KIT.ui_tex("map/trophy/fog_%s.png" % fog_slug)
	if fog.texture == null:
		## Flat placeholder when art is missing.
		var ph := ColorRect.new()
		ph.name = "Fog_%s" % pool
		ph.color = Color(0.72, 0.70, 0.64, 0.85)
		ph.size = Vector2(192, 128)
		ph.position = spot + Vector2(-96, -64)
		ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ph.set_meta("pool_id", pool)
		ph.set_meta("destination_visible", false)
		ph.set_meta("launchable", false)
		_pins.add_child(ph)
		_add_locked(spot, biome_name, pool)
		return
	fog.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fog.stretch_mode = TextureRect.STRETCH_KEEP
	fog.size = Vector2(192, 128)
	fog.position = spot + Vector2(-96, -64)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog.set_meta("pool_id", pool)
	fog.set_meta("destination_visible", false)
	fog.set_meta("launchable", false)
	_pins.add_child(fog)
	## Soft drift — skip on web idle budget (4 locked biomes × looping tween
	## steps every frame under the open plate).
	if not _web_idle:
		var tw := create_tween()
		fog.set_meta("loop_tw", tw)
		tw.set_loops()
		tw.set_trans(Tween.TRANS_SINE)
		tw.set_ease(Tween.EASE_IN_OUT)
		var base_x: float = fog.position.x
		tw.tween_property(fog, "position:x", base_x + 2.0, 3.0)
		tw.tween_property(fog, "position:x", base_x - 2.0, 3.0)
	## Keep a locked meta pin so destination_visible probes still work.
	_add_locked(spot, biome_name, pool)
	## Hide the dark blob under fog — fog is the read.
	var locked := _pins.get_node_or_null("Locked_%s" % pool)
	if locked is CanvasItem:
		(locked as CanvasItem).modulate.a = 0.0


func _add_node_glow(spot: Vector2, pool: String) -> void:
	var glow := TextureRect.new()
	glow.name = "Glow_%s" % pool
	glow.texture = KIT.ui_tex("map/trophy/node_glow_f0.png")
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.size = Vector2(GLOW_SIZE, GLOW_SIZE)
	glow.position = spot + Vector2(-GLOW_HALF, -GLOW_HALF)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.z_index = -1
	glow.modulate = Color(1, 1, 1, 0.75)
	_pins.add_child(glow)
	glow.set_meta("pool_id", pool)
	## Static stamp glow on reduce-motion and web idle (no alpha/frame loop).
	if _reduce_motion or _web_idle or JuiceUi.reduce_motion_enabled(self):
		return
	var stamp := _find_stamp_for_pool(pool)
	if stamp != null:
		stamp.pivot_offset = Vector2(STAMP_HALF, STAMP_HALF)
		var breath_tw := JuiceUi.breath_scale_loop(self, stamp, 1.0, 1.04, 1.6)
		if breath_tw != null:
			stamp.set_meta("loop_tw", breath_tw)
	var phase := _phase_offset_for_pool(pool)
	var alpha_tw := JuiceUi.breath_alpha_loop(self, glow, 0.6, 1.0, 1.6, phase)
	if alpha_tw != null:
		glow.set_meta("loop_tw", alpha_tw)


## Slice 3: shortcut badge / pointer chrome removed.
func _maybe_add_shortcut_chrome(_pool: String, _spot: Vector2, _index: int) -> void:
	return


## Slice 3: shortcut path ink removed.
func _maybe_add_static_path(_pool: String, _index: int) -> void:
	return


## Retired map slips: always empty. Dare / daily logic still runs off the map.
func dare_slip_text() -> String:
	return ""


## Retired map slips: always empty. Dare / daily logic still runs off the map.
func daily_slip_text() -> String:
	return ""


## Is the Lantern's road on the map right now? (For tests.)
func lantern_trail_on() -> bool:
	return _lantern_trail != null and _lantern_trail.visible


func _refresh_lantern_trail() -> void:
	if _lantern_trail == null:
		return
	var on: bool = SHELL.lantern_trail_showing(_state)
	_lantern_trail.visible = on
	_lantern_note.visible = on
	if not on:
		if _lantern_route_icon != null:
			_lantern_route_icon.visible = false
		return
	var lit: bool = SHELL.tithe_loadout_lit(_state)
	_lantern_trail.pts = PackedVector2Array(TRAIL)
	_lantern_trail.lit = lit
	_lantern_trail.queue_redraw()
	var key: String = "map.lantern_trail.lit" if lit else "map.lantern_trail.dim"
	var fallback: String = "The Lantern's road: light it at the cabin and carry it all the way down." if lit else "The Lantern's road. It is staying home for now."
	var txt: String = KIT.fill_text(key, {})
	_lantern_note.text = txt if txt.strip_edges() != "" else fallback
	_lantern_note.modulate = Color(1, 1, 1, 1.0 if lit else 0.7)
	_refresh_lantern_route_icon(lit)


func lantern_route_icon_on() -> bool:
	return _lantern_route_icon != null and _lantern_route_icon.visible


func _refresh_lantern_route_icon(lit: bool) -> void:
	if _lantern_route_icon == null:
		return
	var show_icon: bool = lit and SHELL.lantern_trail_showing(_state)
	_lantern_route_icon.visible = show_icon
	if not show_icon:
		return
	var tex: Texture2D = null
	if ResourceLoader.exists("res://assets/dungeon/items/tithe_lantern.png"):
		tex = load("res://assets/dungeon/items/tithe_lantern.png") as Texture2D
	_lantern_route_icon.texture = tex
	## Sit on the cabin→Verdant road, just off the first stamp.
	var mid: Vector2 = (TRAIL[0] + TRAIL[1]) * 0.5
	_lantern_route_icon.position = mid + Vector2(-24, -56)


func _blocked_start_tip(pool: String) -> String:
	## Lit Lantern forces Verdant — say the break-vs-carry choice on every blocked start.
	if SHELL.tithe_loadout_lit(_state):
		var lit_tip: String = KIT.copy_text("map.lantern.forces_verdant")
		if lit_tip.strip_edges() != "":
			return lit_tip
		return "Grandpa's Lantern is lit. Start from Verdant Hollow. Break it for 3 Defeats, or carry it unlit to the Shadow Abyss to open Grandpa's Bellyvault."
	## Only the Shadow Abyss stamp uses the Lantern-door callout (not every Will-locked floor).
	if pool == "b5":
		var abyss_tip: String = KIT.copy_text("map.abyss.from_top")
		if abyss_tip.strip_edges() != "":
			return abyss_tip
		return "Shadow Abyss door. Carry Grandpa's Lantern unlit from Verdant Hollow to open Grandpa's Bellyvault — or break it earlier for 3 Defeats."
	## Other sealed floors: Will gold-seal tip when the Will is on.
	if preload("res://scripts/will_rules.gd").is_on(_rules):
		var sealed: String = KIT.copy_text("board.locked.tip.will")
		if sealed.strip_edges() == "":
			sealed = KIT.copy_text("board.locked.tip")
		if sealed.strip_edges() != "":
			return sealed
	return "This floor is not a start right now."


func _clear_path_lines() -> void:
	for raw in _path_lines:
		if is_instance_valid(raw):
			(raw as Node).queue_free()
	_path_lines.clear()


func _play_reveal_fog(pool: String) -> void:
	var fog := _pins.get_node_or_null("Fog_%s" % pool) as Control
	if fog == null:
		return
	if _reduce_motion or JuiceUi.reduce_motion_enabled(self):
		KIT.cue(_find_sfx(), &"board.fog_clear")
		var tw := JuiceUi.process_tween(self)
		tw.tween_property(fog, "modulate:a", 0.0, 0.3)
		await JuiceUi.await_tween(self, tw)
		fog.visible = false
		return
	KIT.cue(_find_sfx(), &"board.fog_clear")
	var center := fog.position + fog.size * 0.5
	fog.pivot_offset = fog.size * 0.5
	fog.position = center
	var part_tw := JuiceUi.process_tween(self)
	part_tw.set_parallel(true)
	part_tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	part_tw.tween_property(fog, "scale", Vector2(1.5, 1.5), 0.45)
	part_tw.tween_property(fog, "modulate:a", 0.0, 0.45)
	await JuiceUi.await_tween(self, part_tw)
	fog.visible = false
	var spot := _spot_for_pool(pool)
	var stamp := _find_stamp_for_pool(pool)
	if stamp == null and _reveal_pool == pool:
		## Stamp may land after fog in rebuild — wait one frame for present()+reveal.
		await get_tree().process_frame
		stamp = _find_stamp_for_pool(pool)
	if stamp != null:
		stamp.pivot_offset = Vector2(STAMP_HALF, STAMP_SIZE)
		stamp.scale = Vector2.ONE * 1.3
		var thunk := JuiceUi.process_tween(self)
		thunk.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		thunk.tween_property(stamp, "scale", Vector2.ONE, 0.16)
		JuiceUi.shake_offset(self, _pins, 3.0, 0.14)
		_spawn_sparkle_ring(spot)
		await JuiceUi.await_tween(self, thunk)
	else:
		_spawn_sparkle_ring(spot)


func _spot_for_pool(pool: String) -> Vector2:
	var biomes: Array = SHELL.biomes_of(_rules)
	for i in mini(5, biomes.size()):
		var b: Dictionary = biomes[i]
		if str(b.get("id", "")) == pool:
			return TRAIL[i + 1]
	if pool == "endless":
		return ENDLESS_AT
	return TRAIL[1]


func _spawn_sparkle_ring(center: Vector2) -> void:
	var ring := ColorRect.new()
	ring.name = "RevealSparkle"
	ring.color = Color("e8c36a", 0.75)
	ring.size = Vector2(40, 40)
	ring.position = center - ring.size * 0.5
	ring.pivot_offset = ring.size * 0.5
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.z_index = 8
	_pins.add_child(ring)
	var tw := JuiceUi.process_tween(self)
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(2.2, 2.2), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, 0.24)
	tw.finished.connect(func() -> void:
		if is_instance_valid(ring):
			ring.queue_free()
	, CONNECT_ONE_SHOT)


## Slice 3: path / badge reveal ceremony removed.
func _play_shortcut_reveal(_pool: String) -> void:
	return


func _find_sfx():
	var n: Node = self
	while n:
		var bank = n.get("sfx")
		if bank != null:
			return bank
		n = n.get_parent()
	return null


func _clear_monsters() -> void:
	if _monsters == null:
		return
	for c in _monsters.get_children():
		if c.has_method("set_map_active"):
			c.call("set_map_active", false)
		_monsters.remove_child(c)
		c.queue_free()


func _spawn_pool_monsters(pool: String, spot: Vector2) -> void:
	## Locked/unmapped biomes never spawn. Endless has no living monsters this pass.
	if pool == "endless" or pool == "":
		return
	var nr: Variant = _state.get("next_run", {})
	if typeof(nr) != TYPE_DICTIONARY:
		return
	var deals: Variant = (nr as Dictionary).get("deals", {})
	if typeof(deals) != TYPE_DICTIONARY:
		return
	var deal: Variant = (deals as Dictionary).get(pool, {})
	if typeof(deal) != TYPE_DICTIONARY:
		return
	var telegraph: Variant = (deal as Dictionary).get("telegraph", [])
	if typeof(telegraph) != TYPE_ARRAY and typeof(telegraph) != TYPE_PACKED_STRING_ARRAY:
		return
	var seen: Array = []
	if _read_only:
		for s in CampaignShell.telegraph_seen_ids(_state):
			seen.append(str(s))
	var lanes: Array = LANES.get(pool, [])
	## Hard cap: one walker per designed lane. Overflow used to invent extra
	## lanes (unbounded AnimatedSprite + looping tweens on web).
	var max_slots: int = lanes.size()
	if max_slots <= 0:
		return
	var slot := 0
	for raw_id in telegraph:
		if slot >= max_slots:
			break
		var mid := str(raw_id)
		if mid == "":
			continue
		if _read_only and seen.has(mid):
			continue
		var lane: Dictionary = lanes[slot]
		var display := mid
		var card: Dictionary = _monsters_by_id.get(mid, {})
		if not card.is_empty():
			display = str(card.get("name", mid))
		var monster := MapMonster.new()
		monster.setup(
			mid,
			display,
			spot + (lane.get("at", Vector2.ZERO) as Vector2),
			float(lane.get("dx", 40.0)),
			_lane_rng,
			card,
			spot
		)
		_monsters.add_child(monster)
		## Start paused if the plate is not visible yet (present() resumes).
		if not is_visible_in_tree():
			monster.set_map_active(false)
		slot += 1


func _add_endless_best(at: Vector2, txt: String) -> void:
	var lab: FitLabelBox = KIT.fit_label(
		"",
		Rect2(at, Vector2(240, 52)),
		34,
		18,
		2,
		Color("e8c36a"),
		HORIZONTAL_ALIGNMENT_CENTER,
		VERTICAL_ALIGNMENT_CENTER,
		3
	)
	lab.set_plain(txt)
	var inner := lab.get_node_or_null("Label") as Label
	if inner:
		inner.text = txt
		inner.add_theme_color_override("font_outline_color", Color("100e0c"))
		inner.add_theme_constant_override("outline_size", 6)
	_pins.add_child(lab)


func _add_name(at: Vector2, biome_name: String, ink: bool, keep_on_painted: bool = false) -> void:
	## v3 badges carry curved biome names; living plate paints names + sealed note.
	## State-only lines (depth record, open tip, sealed sub) pass keep_on_painted=true.
	if _badges_carry_names and not keep_on_painted:
		return
	if _plate_paints_names and not keep_on_painted:
		return
	## Illuminated chart: Crimson Pro for biome callouts; Nunito for route/state notes.
	const LEG_NAME := preload("res://scripts/ui/text_legibility.gd")
	var lab := Label.new()
	lab.text = biome_name
	lab.position = at
	lab.size = Vector2(220, 48)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if keep_on_painted:
		## Route / sealed / depth notes — Nunito chrome.
		CHROME.dress_route_label(lab, LEG_NAME.FLOOR_BODY, not ink)
	else:
		## Biome titles — Crimson Pro Bold.
		CHROME.dress_biome_title(lab, 22)
		if not ink:
			lab.add_theme_color_override("font_color", CHROME.INK_SOFT)
	_pins.add_child(lab)


func _hit_button(r: Rect2) -> Button:
	var hit := Button.new()
	hit.focus_mode = Control.FOCUS_NONE
	hit.flat = true
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	hit.add_theme_stylebox_override("normal", empty)
	hit.add_theme_stylebox_override("hover", empty)
	hit.add_theme_stylebox_override("pressed", empty)
	hit.add_theme_stylebox_override("focus", empty)
	KIT.apply_rect(hit, r, 6)
	return hit


func _kill_peel_tween(seal: Object) -> void:
	if seal == null or not is_instance_valid(seal):
		return
	if not seal.has_meta("peel_tw"):
		return
	var prev: Variant = seal.get_meta("peel_tw")
	if prev is Tween:
		(prev as Tween).kill()


func _peel(seal: Control, up: bool) -> void:
	if not seal.has_meta("rest_y"):
		seal.set_meta("rest_y", seal.position.y)
	_kill_peel_tween(seal)
	var rest: float = float(seal.get_meta("rest_y"))
	var tw := create_tween()
	seal.set_meta("peel_tw", tw)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var rm := _reduce_motion or JuiceUi.reduce_motion_enabled(self)
	if up and not rm:
		## Peel up: BACK 0.14 with slight overshoot to −18° then −16°.
		tw.tween_property(seal, "rotation", deg_to_rad(-18.0), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(seal, "rotation", deg_to_rad(-16.0), 0.04)
		tw.parallel().tween_property(seal, "position:y", rest - 12.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif up:
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(seal, "rotation", deg_to_rad(-16.0), 0.12)
		tw.parallel().tween_property(seal, "position:y", rest - 12.0, 0.12)
	else:
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(seal, "rotation", 0.0, 0.1)
		tw.parallel().tween_property(seal, "position:y", rest, 0.1)


func _start_from_pin(index: int, shortcut: bool, endless: bool) -> void:
	if _going or _read_only:
		return
	_going = true
	_hide_tip()
	_cue(&"cabin.map_pin")
	start_asked.emit(index, shortcut, endless)


func _start_from_stamp(seal: WaxStamp, index: int, endless: bool) -> void:
	if _going or _read_only:
		return
	_going = true
	_hide_tip()
	await _press_flat(seal)
	_cue(&"cabin.map_pin")
	if endless:
		start_asked.emit(0, false, true)
	else:
		## Second arg is always true for a stamp press (selftest + begin_run contract).
		## Name is historical ("shortcut"); means mid-chain start, not the retired system.
		start_asked.emit(index, true, false)


func _press_flat(seal: WaxStamp) -> void:
	if seal == null or not is_instance_valid(seal):
		return
	_kill_peel_tween(seal)
	if not seal.has_meta("rest_y"):
		seal.set_meta("rest_y", seal.position.y)
	var rest: float = float(seal.get_meta("rest_y"))
	seal.set_stamp_state("press")
	var tw := create_tween()
	seal.set_meta("peel_tw", tw)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_trans(Tween.TRANS_QUAD)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(seal, "rotation", 0.0, 0.06)
	tw.parallel().tween_property(seal, "position:y", rest + 2.0, 0.06)
	tw.parallel().tween_property(seal, "scale", Vector2(1.0, 0.88), 0.06)
	await AwaitUtil.bound_tween(self, tw)
	var spot := seal.position + seal.pivot_offset
	_spawn_ink_ring(spot)
	## 2px map-root thunk (skip on RM).
	if not (_reduce_motion or JuiceUi.reduce_motion_enabled(self)) and _sheet != null:
		var base_y: float = _sheet.position.y
		var tw2 := JuiceUi.process_tween(self)
		if tw2 != null:
			tw2.tween_property(_sheet, "position:y", base_y + 2.0, 0.04)
			tw2.tween_property(_sheet, "position:y", base_y, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			await AwaitUtil.bound_tween(self, tw2)
	## The map can be closed while the press plays; then there is no tree to wait on.
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.05).timeout


func _show_tip_at(at: Vector2, text: String) -> void:
	if _tip == null or text.strip_edges() == "":
		return
	_tip.text = text
	## Measure first — never reset_size() under AUTOWRAP with an open height.
	## That path wraps one glyph per line on the first hover (~520×4600 blank cream).
	var tip_sz: Vector2 = _measure_stamp_tip(text)
	_tip.custom_minimum_size = tip_sz
	_tip.size = tip_sz
	## Clear above the seal, and always on the paper.
	var over := at - Vector2(tip_sz.x * 0.5, tip_sz.y + 38.0)
	var max_x: float = maxf(226.0, SHEET.x - 226.0 - tip_sz.x)
	over.x = clampf(over.x, 226.0, max_x)
	over.y = clampf(over.y, 70.0, SHEET.y - 90.0 - tip_sz.y)
	_tip.position = over.round()
	_tip.visible = true
	_tip.modulate.a = 1.0
	_tip.move_to_front()
	_tip.queue_redraw()


## Stamp tip plate size from font metrics (same width on first and later hovers).
func _measure_stamp_tip(text: String) -> Vector2:
	const TIP_MAX_W := 520.0
	const TIP_MIN_W := 160.0
	const TIP_MAX_H := 280.0
	const WORD_BREAK := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
	var font: Font = _tip.get_theme_font("font")
	var font_px: int = _tip.get_theme_font_size("font_size")
	var sb: StyleBox = _tip.get_theme_stylebox("normal")
	var pad_x: float = 0.0
	var pad_y: float = 0.0
	if sb != null:
		pad_x = sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT)
		pad_y = sb.get_margin(SIDE_TOP) + sb.get_margin(SIDE_BOTTOM)
	var inner_max: float = maxf(48.0, TIP_MAX_W - pad_x)
	var body := Vector2(TIP_MIN_W - pad_x, 24.0)
	if font != null and font_px > 0:
		var one: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px)
		if one.x <= inner_max + 0.5:
			_tip.autowrap_mode = TextServer.AUTOWRAP_OFF
			body = one
		else:
			_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			body = font.get_multiline_string_size(
				text, HORIZONTAL_ALIGNMENT_LEFT, inner_max, font_px, -1, WORD_BREAK
			)
			body.x = inner_max
	else:
		_tip.autowrap_mode = TextServer.AUTOWRAP_OFF
	var tip_w: float = clampf(body.x + pad_x, TIP_MIN_W, TIP_MAX_W)
	var tip_h: float = clampf(body.y + pad_y, 36.0, TIP_MAX_H)
	return Vector2(tip_w, tip_h)


## Review / QA: show the WhyNot tip for a pool stamp without needing a real mouse hover.
## Sticky so a later mouse_exited (fake hover / walker overlap) cannot clear it mid-stop.
func show_blocked_tip_for(pool: String) -> String:
	var tip := _blocked_start_tip(pool)
	if tip.strip_edges() == "":
		return ""
	_tip_sticky = true
	var spot := _spot_for_pool(pool)
	_show_tip_at(spot + Vector2(0, -48), tip)
	return tip


func clear_sticky_tip() -> void:
	_tip_sticky = false
	_hide_tip()


func tip_is_visible() -> bool:
	## Reject the first-hover cream-slab failure (width ok, height thousands of px).
	return (
		_tip != null
		and _tip.visible
		and str(_tip.text).strip_edges() != ""
		and _tip.size.x > 8.0
		and _tip.size.y > 8.0
		and _tip.size.y <= 280.0
	)


func tip_plain() -> String:
	return str(_tip.text) if _tip != null else ""


## Illuminated parchment tip plate (gilt rim). Kept as a named helper for tests.
func _tip_plank() -> StyleBox:
	return CHROME.tip_style()


func _hide_tip() -> void:
	if _tip_sticky:
		return
	if _tip:
		_tip.visible = false


func _build_close() -> void:
	var b := TextureButton.new()
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.texture_normal = KIT.ui_tex("map/map_close_x_normal.png")
	b.texture_hover = KIT.ui_tex("map/map_close_x_hover.png")
	b.texture_pressed = KIT.ui_tex("map/map_close_x_pressed.png")
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	KIT.apply_rect(b, Rect2(1580, 24, 64, 64), 7)
	b.set_meta("key_is", "ESC")
	b.pressed.connect(func() -> void:
		closed.emit()
	)
	_sheet.add_child(b)


func _build_cheats() -> void:
	var box := VBoxContainer.new()
	box.name = "DevCheatBox"
	box.position = Vector2(16, 16)
	box.z_index = 20
	box.add_theme_constant_override("separation", 6)
	## Hidden until DevChrome (F11). Normal play must not see map editor buttons.
	box.visible = DevChrome.on()
	add_child(box)
	_cheat_box = box
	_cheat(box, "Grant 3 uniques", "grant3")
	_cheat(box, "Fill the Verdant Hollow cabinet", "fill_b1")
	_cheat(box, "Fill every cabinet", "win")
	_cheat(box, "Fresh campaign", "fresh")


func _cheat(box: VBoxContainer, label: String, action: String) -> void:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void:
		cheat_asked.emit(action)
	)
	box.add_child(b)


func _cue(id: StringName) -> void:
	var n: Node = self
	while n:
		var bank = n.get("sfx")
		if bank != null:
			KIT.cue(bank, id)
			return
		n = n.get_parent()


## Heart / sword with the number on the icon — same sprites as combat callouts, smaller.
class MapStatBadge extends Control:
	var is_heart: bool = true
	var num_text: String = ""
	var _tex: Texture2D
	var _region := Rect2()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		custom_minimum_size = Vector2(32, 36)
		size = Vector2(32, 36)
		var path := preload("res://scripts/ui/hearts.gd").FULL if is_heart else "res://assets/ui/icons/atk_burst.png"
		if not ResourceLoader.exists(path) and not is_heart:
			path = "res://assets/icons/sword.svg"
		if ResourceLoader.exists(path):
			_tex = load(path) as Texture2D
		if _tex != null:
			## Full frame — never decode pixels from the GPU texture on web.
			_region = Rect2(Vector2.ZERO, _tex.get_size())


	func _draw() -> void:
		var px := 28.0
		## Icons may sit at different optical centers; the number is always
		## on this mid-line so 6 and 5 share a row with the monster name.
		var mid := Vector2(size.x * 0.5, size.y * 0.5)
		if _tex != null:
			var icon_mid := mid
			if is_heart:
				icon_mid.y -= 1.0
			else:
				icon_mid.y += 1.0
			var rect := Rect2(icon_mid - Vector2(px, px) * 0.5, Vector2(px, px))
			for k in 8:
				var o := Vector2.from_angle(float(k) * TAU / 8.0) * 1.6
				draw_texture_rect_region(_tex, Rect2(rect.position + o, rect.size), _region, Color("100e0c"))
			draw_texture_rect_region(_tex, rect, _region, Color.WHITE)
		var font: Font = ThemeDB.fallback_font
		if font == null or num_text == "":
			return
		var fs := 12
		var tsz := font.get_string_size(num_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var p := Vector2(mid.x - tsz.x * 0.5, mid.y + fs * 0.32)
		var ink := Color("100e0c")
		for ox in [-1, 0, 1]:
			for oy in [-1, 0, 1]:
				if ox == 0 and oy == 0:
					continue
				draw_string(font, p + Vector2(ox, oy), num_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
		draw_string(font, p, num_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("f0e6d8"))


## Tiny full-color Deadly on the parchment. Hover lifts + illuminated parchment
## ability capsule (Option B keyword chips); click does nothing.
class MapMonster extends Control:
	const KIT := preload("res://scripts/cabin/cabin_kit.gd")
	const LINES := preload("res://scripts/monster_lines.gd")
	const UX := preload("res://scripts/ux_style.gd")
	const CHROME := preload("res://scripts/ui/illuminated_map_chrome.gd")
	const GameFonts := preload("res://scripts/ui/game_fonts.gd")
	const FACING := "res://assets/dungeon/anim/facing/%s_facing_idle_f%d.png"
	const HIT := Vector2(36, 36)
	## Shadow scales with walker body (was sized for 0.75; ×4/3 at full size).
	const SHADOW_IDLE := Vector2(29, 7)
	const SHADOW_HOVER := Vector2(35, 7)
	## Cause 9: wider tag so 16px ability wraps without clipping.
	const TAG_W := 220.0
	## Wax stamp hit is STAMP_SIZE×STAMP_SIZE centered on TRAIL spot — keep capsule clear.
	const SEAL_HALF := 35.0
	const SEAL_PAD := 10.0
	## Idle / hover body scales (64 px source at 1.0 = full size on the v4 B map).
	const BODY_SCALE_IDLE := Vector2(1.0, 1.0)
	const BODY_SCALE_HOVER := Vector2(1.13, 1.13)
	## Flip for the two hover reads Nathan asked to see. True = name + call + HP/Attack + ability.
	static var include_stats: bool = true
	## Web idle: no bob `_process`; slower facing strip (desktop unchanged).
	static var web_idle_budget: bool = false
	## Shared facing_idle SpriteFrames by monster id (one load per id per session).
	static var _facing_frames: Dictionary = {}

	var monster_id: String = ""
	var display_name: String = ""
	var _call_name: String = ""
	var _ability: String = ""
	var _hp_n: int = 0
	var _atk_n: int = 0
	var _show_stats: bool = true
	var _anchor: Vector2 = Vector2.ZERO
	var _dx: float = 40.0
	## Seal centre in sheet space (same parent as this walker).
	var _seal_center: Vector2 = Vector2.ZERO
	var _body: AnimatedSprite2D
	var _shadow: ColorRect
	var _tag: PanelContainer
	var _patrol: Tween
	var _lift: Tween
	var _bob_acc: float = 0.0
	var _bob_on: bool = false
	var _hovered: bool = false
	var _body_base_y: float = -32.0
	var _lane_rng: RandomNumberGenerator
	var _map_active: bool = true


	static func clear_facing_cache_for_tests() -> void:
		_facing_frames.clear()


	static func facing_cache_has(id: String) -> bool:
		return _facing_frames.has(id)


	static func facing_frames_cached(id: String) -> SpriteFrames:
		if not _facing_frames.has(id):
			return null
		return _facing_frames[id] as SpriteFrames


	func setup(
		id: String,
		name_text: String,
		foot: Vector2,
		dx: float,
		rng: RandomNumberGenerator,
		card: Dictionary = {},
		seal_center: Vector2 = Vector2.ZERO
	) -> void:
		monster_id = id
		display_name = name_text if name_text != "" else id
		_call_name = LINES.call_of(id, card)
		_ability = str(card.get("ability", "")).strip_edges()
		if _ability == "" or _ability == "---":
			_ability = LINES.reminder_of(id, card)
		_hp_n = _stat_base(card.get("hp", {}), card.get("hp_base", 0))
		_atk_n = _stat_base(card.get("atk", {}), card.get("atk_base", 0))
		_show_stats = include_stats
		_anchor = foot
		_dx = dx
		_seal_center = seal_center
		_lane_rng = rng
		name = "MapMonster_%s" % id
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_NONE
		size = HIT
		## Foot sits 8px above the bottom of the hit rect.
		position = foot - Vector2(HIT.x * 0.5, HIT.y - 8.0)
		_anchor = position
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_shadow = ColorRect.new()
		_shadow.name = "Shadow"
		_shadow.color = Color(0.227, 0.141, 0.078, 0.32)
		_shadow.size = SHADOW_IDLE
		_shadow.position = Vector2((HIT.x - SHADOW_IDLE.x) * 0.5, HIT.y - 10.0)
		_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_shadow)
		_body = AnimatedSprite2D.new()
		_body.name = "Body"
		_body.centered = true
		_body.offset = Vector2(0, -32)
		_body.position = Vector2(HIT.x * 0.5, HIT.y - 8.0)
		_body_base_y = _body.position.y
		_body.scale = BODY_SCALE_IDLE
		_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var frames := _build_frames(id)
		if frames == null:
			push_warning("living map: missing facing_idle frames for %s" % id)
			mouse_filter = Control.MOUSE_FILTER_IGNORE
			return
		_body.sprite_frames = frames
		add_child(_body)
		## Hover capsule is built lazily on first hover (web open budget).
		mouse_entered.connect(_on_hover.bind(true))
		mouse_exited.connect(_on_hover.bind(false))
		gui_input.connect(_on_gui_input)
		## Web idle: static pose (no facing strip, no patrol tween, no bob).
		## Desktop keeps the living walkers as before.
		if web_idle_budget:
			_body.play("idle")
			_body.pause()
			set_process(false)
		else:
			_body.play("idle")
			_start_patrol(rng)


	func set_map_active(on: bool) -> void:
		_map_active = on
		## Bob process is desktop-only; web idle keeps it off even while active.
		set_process(on and not web_idle_budget)
		if web_idle_budget:
			## Keep static parchment figures while the plate is open on web.
			if _body != null and is_instance_valid(_body):
				_body.pause()
			if _patrol != null and is_instance_valid(_patrol):
				_patrol.pause()
			return
		if _body != null and is_instance_valid(_body):
			if on:
				if _body.sprite_frames != null and not _body.is_playing():
					_body.play("idle")
			else:
				_body.pause()
		if on:
			if _patrol == null or not is_instance_valid(_patrol):
				var rng := _lane_rng if _lane_rng != null else RandomNumberGenerator.new()
				_start_patrol(rng)
			else:
				_patrol.play()
		elif _patrol != null and is_instance_valid(_patrol):
			_patrol.pause()


	func _build_frames(id: String) -> SpriteFrames:
		if _facing_frames.has(id):
			var hit: Variant = _facing_frames[id]
			if hit is SpriteFrames:
				return hit as SpriteFrames
		var sf := SpriteFrames.new()
		sf.add_animation("idle")
		sf.set_animation_speed("idle", 4.0)
		sf.set_animation_loop("idle", true)
		var got := 0
		for i in 4:
			var path := FACING % [id, i]
			if not ResourceLoader.exists(path):
				return null
			var tex: Texture2D = load(path) as Texture2D
			if tex == null:
				return null
			sf.add_frame("idle", tex)
			got += 1
		if got < 4:
			return null
		_facing_frames[id] = sf
		return sf


	func _stat_base(blob: Variant, fallback: Variant = 0) -> int:
		if typeof(blob) == TYPE_DICTIONARY and (blob as Dictionary).has("base"):
			return int(float((blob as Dictionary)["base"]))
		if typeof(fallback) == TYPE_FLOAT or typeof(fallback) == TYPE_INT:
			return int(float(fallback))
		return 0


	func _title_pill() -> PanelContainer:
		## Illuminated parchment name plaque — Crimson Pro Bold boss / biome titles.
		var chip := PanelContainer.new()
		chip.name = "Name"
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.custom_minimum_size.y = 36
		chip.add_theme_stylebox_override("panel", CHROME.title_plaque_style())
		var lab := Label.new()
		lab.name = "Label"
		lab.text = display_name
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lab.custom_minimum_size = Vector2(0, 36)
		CHROME.dress_biome_title(lab, 18)
		chip.add_child(lab)
		return chip


	func _stat_badge(heart: bool, n: int) -> MapStatBadge:
		var b := MapStatBadge.new()
		b.is_heart = heart
		b.num_text = str(n)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return b


	func _layout_head() -> void:
		var head := _tag.get_node_or_null("Col/Head") as Control
		if head == null:
			return
		var pill := head.get_node_or_null("Name") as Control
		if pill == null:
			return
		pill.reset_size()


	func _ensure_tag() -> void:
		if _tag != null and is_instance_valid(_tag):
			return
		_build_tag()


	func _build_tag() -> void:
		_tag = PanelContainer.new()
		_tag.name = "Tag"
		_tag.visible = false
		_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tag.z_index = 20
		_tag.z_as_relative = true
		## Illuminated parchment capsule + gilt rim (Option A chart + Option B chips).
		_tag.add_theme_stylebox_override("panel", CHROME.capsule_style())
		var col := VBoxContainer.new()
		col.name = "Col"
		col.add_theme_constant_override("separation", 6)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		_tag.add_child(col)
		var head := HBoxContainer.new()
		head.name = "Head"
		head.add_theme_constant_override("separation", 10)
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_child(head)
		if _show_stats and (_hp_n > 0 or _atk_n > 0):
			var hp := _stat_badge(true, _hp_n)
			hp.name = "Hp"
			hp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			head.add_child(hp)
		head.add_child(_title_pill())
		if _show_stats and (_hp_n > 0 or _atk_n > 0):
			var atk := _stat_badge(false, _atk_n)
			atk.name = "Atk"
			atk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			head.add_child(atk)
		if _ability != "":
			var body := RichTextLabel.new()
			body.name = "Ability"
			const LEG_BODY := preload("res://scripts/ui/text_legibility.gd")
			CHROME.dress_ability_rtl(body, LEG_BODY.FLOOR_MAP_ABILITY)
			body.custom_minimum_size = Vector2(TAG_W, 0)
			body.mouse_filter = Control.MOUSE_FILTER_IGNORE
			## Option B tinted rounded keyword chips on parchment (warm readable contrast).
			body.text = CHROME.paint_ability(_ability)
			col.add_child(body)
		var tip := Polygon2D.new()
		tip.name = "Pointer"
		tip.color = CHROME.GILT
		tip.polygon = PackedVector2Array([
			Vector2(0, 0), Vector2(10, 0), Vector2(5, 5),
		])
		tip.set_meta("is_pointer", true)
		_tag.add_child(tip)
		add_child(_tag)
		_place_tag()


	func _place_tag() -> void:
		if _tag == null:
			return
		_layout_head()
		_tag.reset_size()
		var tag_sz: Vector2 = _tag.get_combined_minimum_size()
		if tag_sz.x < 8.0 or tag_sz.y < 8.0:
			tag_sz = _tag.size
		if tag_sz.x < 8.0 or tag_sz.y < 8.0:
			tag_sz = Vector2(TAG_W + 24.0, 52.0)
			_tag.size = tag_sz
		else:
			_tag.size = tag_sz
		var foot_local := Vector2(HIT.x * 0.5, HIT.y - 8.0)
		## Prefer above the walker, shifted left so the seal to the right stays free.
		var at := foot_local + Vector2(-tag_sz.x * 0.65, -tag_sz.y - 48.0)
		## Clamp to the sheet in parent space.
		var parent_sz := Vector2(1680, 1040)
		if get_parent() is Control:
			var psz: Vector2 = (get_parent() as Control).size
			if psz.x > 1.0 and psz.y > 1.0:
				parent_sz = psz
		var world := position + at
		world.x = clampf(world.x, 8.0, maxf(8.0, parent_sz.x - tag_sz.x - 8.0))
		world.y = clampf(world.y, 8.0, maxf(8.0, parent_sz.y - tag_sz.y - 8.0))
		## Nudge clear of the wax seal the player still needs to click.
		if _seal_center != Vector2.ZERO:
			var seal := Rect2(
				_seal_center - Vector2(SEAL_HALF + SEAL_PAD, SEAL_HALF + SEAL_PAD),
				Vector2((SEAL_HALF + SEAL_PAD) * 2.0, (SEAL_HALF + SEAL_PAD) * 2.0)
			)
			var tag_r := Rect2(world, tag_sz)
			if tag_r.intersects(seal):
				## Prefer left of the seal; if that clips, try above the seal.
				var left_x: float = seal.position.x - tag_sz.x - 4.0
				if left_x >= 8.0:
					world.x = left_x
				else:
					world.y = minf(world.y, seal.position.y - tag_sz.y - 4.0)
				world.x = clampf(world.x, 8.0, maxf(8.0, parent_sz.x - tag_sz.x - 8.0))
				world.y = clampf(world.y, 8.0, maxf(8.0, parent_sz.y - tag_sz.y - 8.0))
		_tag.position = world - position
		for child in _tag.get_children():
			if child is Polygon2D and child.has_meta("is_pointer"):
				(child as Polygon2D).position = Vector2(tag_sz.x * 0.5 - 5.0, tag_sz.y)


	func _start_patrol(rng: RandomNumberGenerator) -> void:
		if _body == null:
			return
		if _patrol != null and is_instance_valid(_patrol):
			_patrol.kill()
			_patrol = null
		var period: float = rng.randf_range(4.0, 6.0)
		var pause: float = rng.randf_range(1.0, 2.0)
		_patrol = create_tween()
		_patrol.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_patrol.set_loops()
		_patrol.set_trans(Tween.TRANS_SINE)
		_patrol.set_ease(Tween.EASE_IN_OUT)
		_patrol.tween_property(self, "position:x", _anchor.x + _dx, period)
		_patrol.tween_interval(pause)
		_patrol.tween_property(self, "position:x", _anchor.x, period)
		_patrol.tween_interval(pause)
		## Random phase so monsters sharing a biome stay out of step.
		var cycle: float = period * 2.0 + pause * 2.0
		var seek_t: float = rng.randf() * cycle
		_patrol.custom_step(seek_t)
		if not _map_active:
			_patrol.pause()


	func _process(delta: float) -> void:
		if not _map_active or _body == null or _hovered:
			return
		_bob_acc += delta
		if _bob_acc < 0.45:
			return
		_bob_acc = 0.0
		_bob_on = not _bob_on
		_body.position.y = _body_base_y + (-3.0 if _bob_on else 0.0)


	func _on_hover(on: bool) -> void:
		if _body == null:
			return
		_hovered = on
		if _patrol:
			if on:
				_patrol.pause()
			else:
				_patrol.play()
		if _lift:
			_lift.kill()
		_lift = create_tween()
		_lift.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_lift.set_trans(Tween.TRANS_QUAD)
		_lift.set_ease(Tween.EASE_OUT)
		if on:
			_ensure_tag()
			_bob_on = false
			_bob_acc = 0.0
			_lift.tween_property(_body, "position:y", _body_base_y - 14.0, 0.12)
			_lift.parallel().tween_property(_body, "scale", BODY_SCALE_HOVER, 0.12)
			_shadow.size = SHADOW_HOVER
			_shadow.position = Vector2((HIT.x - SHADOW_HOVER.x) * 0.5, HIT.y - 10.0)
			_shadow.color.a = 0.45
			_place_tag()
			if _tag:
				_tag.visible = true
		else:
			_lift.tween_property(_body, "position:y", _body_base_y, 0.10)
			_lift.parallel().tween_property(_body, "scale", BODY_SCALE_IDLE, 0.10)
			_shadow.size = SHADOW_IDLE
			_shadow.position = Vector2((HIT.x - SHADOW_IDLE.x) * 0.5, HIT.y - 10.0)
			_shadow.color.a = 0.32
			if _tag:
				_tag.visible = false


	func _on_gui_input(event: InputEvent) -> void:
		## Clicking a monster does nothing (no start, no cue).
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			accept_event()


## Illuminated parchment folio rim + compass rose (look only; no hits).
class IlluminatedFolio extends Control:
	const CHROME := preload("res://scripts/ui/illuminated_map_chrome.gd")

	func _draw() -> void:
		var inset: float = CHROME.FOLIO_INSET
		var outer := Rect2(Vector2(inset, inset), size - Vector2(inset * 2.0, inset * 2.0))
		## Soft parchment edge wash so the plate reads as an aged folio.
		draw_rect(outer, Color(CHROME.PARCHMENT.r, CHROME.PARCHMENT.g, CHROME.PARCHMENT.b, 0.06), false, 10.0)
		## Outer gilt rim.
		draw_rect(outer, CHROME.GILT, false, CHROME.FOLIO_BORDER)
		## Inner parchment lip.
		var inner := outer.grow(-6.0)
		draw_rect(inner, CHROME.PARCHMENT_SHADE, false, 2.0)
		## Corner flourishes (simple gilt brackets).
		_corner(outer.position, 1, 1)
		_corner(Vector2(outer.end.x, outer.position.y), -1, 1)
		_corner(Vector2(outer.position.x, outer.end.y), 1, -1)
		_corner(outer.end, -1, -1)
		_compass(CHROME.COMPASS_AT, CHROME.COMPASS_R)


	func _corner(origin: Vector2, sx: float, sy: float) -> void:
		var len := 28.0
		var thick := 3.0
		var gilt: Color = CHROME.GILT_BRIGHT
		draw_line(origin, origin + Vector2(len * sx, 0), gilt, thick, true)
		draw_line(origin, origin + Vector2(0, len * sy), gilt, thick, true)
		draw_circle(origin, 3.0, gilt)


	func _compass(at: Vector2, rad: float) -> void:
		## Cartographic compass rose — gilt ring + cardinals (decorative only).
		draw_circle(at, rad + 4.0, Color(CHROME.PARCHMENT_DEEP.r, CHROME.PARCHMENT_DEEP.g, CHROME.PARCHMENT_DEEP.b, 0.55))
		draw_arc(at, rad, 0.0, TAU, 48, CHROME.GILT, 3.0, true)
		draw_arc(at, rad * 0.72, 0.0, TAU, 36, CHROME.GILT_DIM, 2.0, true)
		## N/E/S/W ticks.
		for i in 4:
			var ang: float = -PI * 0.5 + float(i) * PI * 0.5
			var outer_p: Vector2 = at + Vector2(cos(ang), sin(ang)) * rad
			var inner_p: Vector2 = at + Vector2(cos(ang), sin(ang)) * (rad * 0.55)
			draw_line(inner_p, outer_p, CHROME.GILT_BRIGHT if i == 0 else CHROME.GILT, 2.5 if i == 0 else 2.0, true)
		## North diamond.
		var n: Vector2 = at + Vector2(0, -rad * 0.9)
		draw_colored_polygon(PackedVector2Array([
			n,
			at + Vector2(-5, -rad * 0.55),
			at + Vector2(0, -rad * 0.35),
			at + Vector2(5, -rad * 0.55),
		]), CHROME.GILT_BRIGHT)
		draw_circle(at, 3.5, CHROME.INK)


## Warm lantern orbs at cabin + biome stops (unlocked / active / cleared / locked).

## Slice 8: a small lantern seal on the Shadow Abyss badge, marking where Grandpa's
## Lantern has to be carried. Warm and glowing once the Abyss is open; a quiet unlit
## seal while it is still fogged. Drawn from shapes and the existing lantern icon, so
## no new art is added. Never covers the seal centre or the handwritten badge name.
func _add_abyss_lantern_seal(spot: Vector2, glowing: bool) -> void:
	if _pins == null:
		return
	var seal := AbyssLanternSeal.new()
	seal.name = "AbyssLanternSeal"
	seal.glowing = glowing
	seal.still = _reduce_motion or _web_idle or JuiceUi.reduce_motion_enabled(self)
	seal.size = Vector2(44, 44)
	## Upper-right rim of the badge, clear of the stamp in the middle.
	seal.position = spot + Vector2(BADGE_HALF - 52.0, -BADGE_HALF + 8.0)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.z_index = 5
	var icon: Texture2D = null
	if ResourceLoader.exists("res://assets/dungeon/items/tithe_lantern.png"):
		icon = load("res://assets/dungeon/items/tithe_lantern.png") as Texture2D
	seal.icon = icon
	_pins.add_child(seal)


func abyss_lantern_seal_glowing() -> int:
	## -1 none, 0 quiet, 1 glowing (tests).
	var s := _pins.get_node_or_null("AbyssLanternSeal") if _pins != null else null
	if s == null:
		return -1
	return 1 if bool(s.get("glowing")) else 0

class AbyssLanternSeal extends Control:
	var glowing: bool = false
	var still: bool = false
	var icon: Texture2D = null
	var _t: float = 0.0

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		set_process(glowing and not still)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var breath: float = 0.5 + 0.5 * sin(_t * 2.6) if (glowing and not still) else 1.0
		if glowing:
			for i in 3:
				var rr: float = 20.0 + 5.0 * float(2 - i)
				draw_circle(c, rr, Color(1.0, 0.76, 0.30, (0.10 + 0.07 * float(i)) * lerpf(0.6, 1.0, breath)))
		draw_circle(c, 19.0, Color("100e0c"))
		draw_circle(c, 17.0, Color("d9a441") if glowing else Color("a8906a"))
		draw_circle(c, 14.0, Color("3a2414") if glowing else Color("e2d2aa"))
		if icon != null:
			var mod := Color(1, 1, 1, 1) if glowing else Color(0.62, 0.58, 0.52, 1.0)
			draw_texture_rect(icon, Rect2(c - Vector2(13, 13), Vector2(26, 26)), false, mod)
		else:
			draw_circle(c, 6.0, Color("ffc24a") if glowing else Color("8a7d70"))


class LanternStops extends Control:
	const CHROME := preload("res://scripts/ui/illuminated_map_chrome.gd")
	## [{at: Vector2, kind: String}]
	var stops: Array = []

	func _draw() -> void:
		for raw in stops:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var row: Dictionary = raw
			var at: Vector2 = row.get("at", Vector2.ZERO)
			var kind: String = str(row.get("kind", "locked"))
			if kind == "locked":
				## Fogged stops stay quiet — a faint ring only.
				draw_arc(at, 10.0, 0.0, TAU, 16, Color(CHROME.LANTERN_DIM.r, CHROME.LANTERN_DIM.g, CHROME.LANTERN_DIM.b, 0.35), 2.0, true)
				continue
			var core: Color = CHROME.stop_core(kind)
			var halo_a: float = CHROME.stop_halo_alpha(kind)
			var halo_r: float = 22.0 if kind == "active" else (18.0 if kind == "cleared" else 15.0)
			draw_circle(at, halo_r, Color(core.r, core.g, core.b, halo_a))
			draw_circle(at, 7.5, Color("5a3a14"))
			draw_circle(at, 5.5, core)
			if kind == "active" or kind == "cleared":
				draw_circle(at + Vector2(-1.5, -1.5), 1.8, Color("fff6d8"))
			## Thin gilt ring so the stop reads as a chart lantern node.
			draw_arc(at, 9.0, 0.0, TAU, 20, CHROME.GILT, 1.5, true)


## A string of small warm lights along the whole road down. Bright when the Lantern is
## set to come along, dull when it is staying home.
class LanternTrail extends Control:
	const CHROME := preload("res://scripts/ui/illuminated_map_chrome.gd")
	var pts: PackedVector2Array = PackedVector2Array()
	var lit: bool = true

	func _draw() -> void:
		if pts.size() < 2:
			return
		var core := CHROME.LANTERN_CORE if lit else CHROME.LANTERN_DIM
		var a_core: float = 1.0 if lit else 0.55
		var a_halo: float = 0.4 if lit else 0.16
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var dir := b - a
			var dist := dir.length()
			if dist < 1.0:
				continue
			dir /= dist
			## Soft gilt wash along the lantern road (under the beads).
			if lit:
				draw_line(a, b, Color(CHROME.GILT.r, CHROME.GILT.g, CHROME.GILT.b, 0.18), 10.0, true)
			## Run beside the printed road, not on top of it, and keep clear of the
			## stamps at each end of a leg.
			var side := Vector2(-dir.y, dir.x) * 13.0
			var t := 62.0
			while t < dist - 70.0:
				var p: Vector2 = a + dir * t + side
				draw_circle(p, 14.0 if lit else 11.0, Color(core.r, core.g, core.b, a_halo))
				draw_circle(p, 6.0, Color("5a3a14") if lit else Color("6a6258"))
				draw_circle(p, 4.5, Color(core.r, core.g, core.b, a_core))
				if lit:
					draw_circle(p + Vector2(-1, -1), 1.6, Color("fff6d8"))
				t += 34.0


class RouteInk extends Control:
	const CHROME := preload("res://scripts/ui/illuminated_map_chrome.gd")
	var pts: PackedVector2Array = PackedVector2Array()
	var solid: int = 1
	## Trail segment indices drawn as grey pencil (just stamped) instead of solid ink.
	var fresh: Array = []
	## Shorten each segment end so dashes stop outside wax-badge rings (0 = off).
	var trim_radius: float = 0.0

	func _draw() -> void:
		if pts.size() < 2:
			return
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var trimmed: PackedVector2Array = _trim_segment(a, b, i == 0)
			if trimmed.size() < 2:
				continue
			a = trimmed[0]
			b = trimmed[1]
			if fresh.has(i):
				_pencil(a, b)
			elif i >= solid:
				## Slice 8: the road still ahead, down into bellies not yet opened, is a
				## faint pencil line. The inked road is the part already unlocked.
				_dash(a, b, Color("6b5a45", 0.72), 4.0, 9.0, 11.0)
			else:
				## Illuminated chart: clear inked lantern route with a faint gilt underlay.
				_dash(a, b, CHROME.route_gilt_color(), 7.0, 16.0, 10.0)
				_dash(a, b, CHROME.route_ink_color(), 4.5, 16.0, 10.0)


	func _trim_segment(a: Vector2, b: Vector2, cabin_leg: bool) -> PackedVector2Array:
		var out := PackedVector2Array()
		if trim_radius <= 0.0:
			out.append(a)
			out.append(b)
			return out
		var dir := b - a
		var dist := dir.length()
		if dist < 1.0:
			return out
		dir /= dist
		## Cabin leg: keep the mountain-side start; only pull back from Verdant.
		var start_trim := 0.0 if cabin_leg else trim_radius
		var end_trim := trim_radius
		if dist <= start_trim + end_trim + 2.0:
			return out
		out.append(a + dir * start_trim)
		out.append(b - dir * end_trim)
		return out


	func _dash(a: Vector2, b: Vector2, col: Color = Color("5a3c20"), width: float = 5.0, dash: float = 14.0, gap: float = 12.0) -> void:
		var dir := b - a
		var dist := dir.length()
		if dist < 1.0:
			return
		dir /= dist
		var t := 0.0
		var step: float = dash + gap
		while t < dist:
			var t2: float = minf(t + dash, dist)
			draw_line(a + dir * t, a + dir * t2, col, width, false)
			t += step


	func _pencil(a: Vector2, b: Vector2) -> void:
		var dir := b - a
		var dist := dir.length()
		if dist < 1.0:
			return
		dir /= dist
		var t := 0.0
		while t < dist:
			var t2: float = minf(t + 10.0, dist)
			draw_line(a + dir * t, a + dir * t2, Color("6a6a6a"), 4.0, false)
			t += 16.0


class WaxStamp extends Control:
	const KIT := preload("res://scripts/cabin/cabin_kit.gd")
	var wax: Color = Color("5f8f3c")
	var pool_slug: String = ""
	## idle | hover | press — picks stamp_<slug>_<state>.png when present.
	var state: String = "idle"
	## Hollow / sealed node: stamp_locked.png or stamp_endless_sealed.png.
	var sealed: bool = false
	var _tex: Texture2D = null

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


	func set_stamp_state(next: String) -> void:
		var want := next if next in ["idle", "hover", "press"] else "idle"
		if state == want and _tex != null:
			return
		state = want
		_reload_tex()
		queue_redraw()


	func _reload_tex() -> void:
		_tex = null
		if sealed:
			var sealed_rel := "map/stamps/stamp_endless_sealed.png" if pool_slug == "endless" else "map/stamps/stamp_locked.png"
			_tex = KIT.ui_tex(sealed_rel)
			return
		if pool_slug == "":
			return
		_tex = KIT.ui_tex("map/stamps/stamp_%s_%s.png" % [pool_slug, state])
		if _tex == null and state != "idle":
			_tex = KIT.ui_tex("map/stamps/stamp_%s_idle.png" % pool_slug)


	func _draw() -> void:
		if _tex == null:
			_reload_tex()
		if _tex:
			## 112×112 source drawn into the STAMP_SIZE control, Nearest.
			draw_texture_rect(_tex, Rect2(Vector2.ZERO, size), false)
			return
		if sealed:
			var c0 := size * 0.5
			var rad0: float = minf(size.x, size.y) * 0.42
			draw_arc(c0, rad0, 0, TAU, 20, Color("8a7d70"), 3.0, true)
			return
		var c := size * 0.5
		var rad: float = minf(size.x, size.y) * 0.46
		draw_circle(c + Vector2(3, 4), rad, Color(0, 0, 0, 0.35))
		draw_circle(c, rad, wax)
		draw_arc(c, rad, 0, TAU, 28, Color("100e0c"), 3.0, true)
		draw_arc(c, rad * 0.62, 0, TAU, 20, Color("100e0c"), 2.0, true)


class NodeDot extends Control:
	var wax: Color = Color("3a2414")
	var hollow: bool = false

	func _ready() -> void:
		pivot_offset = size * 0.5
		scale = Vector2(0.6, 0.6)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.15, 1.15), 0.16)
		tw.tween_property(self, "scale", Vector2.ONE, 0.12)

	func _draw() -> void:
		var c := size * 0.5
		var rad: float = minf(size.x, size.y) * 0.45
		if hollow:
			draw_arc(c, rad, 0, TAU, 16, Color("8a7d70"), 3.0, true)
		else:
			draw_circle(c, rad, wax)
			draw_arc(c, rad, 0, TAU, 16, Color("100e0c"), 2.0, true)


class Hands extends Control:
	const KIT := preload("res://scripts/cabin/cabin_kit.gd")
	var _frame: int = 0
	var _acc: float = 0.0
	var _hop_y: float = 0.0

	func _ready() -> void:
		## Living plate paints hands. Do not start an infinite hop tween unless
		## this overlay is actually shown (process stays off by default).
		set_process(false)

	func _set_hop_y(y: float) -> void:
		_hop_y = y
		queue_redraw()

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_acc += delta
		if _acc < 0.45:
			return
		_acc = 0.0
		_frame = 1 - _frame
		queue_redraw()


	func _draw() -> void:
		_mitt(Vector2(36, 760), false)
		_mitt(Vector2(1320, 790), true)
		var tex: Texture2D = KIT.load_tex("overlays/map_hero_f%d.png" % _frame)
		if tex:
			draw_texture_rect(tex, Rect2(760, 860.0 + _hop_y, 160, 160), false)


	func _mitt(origin: Vector2, flip: bool) -> void:
		var skin := Color("e4b48a")
		var leaf := Color("3d6b32")
		var ink := Color("100e0c")
		var cells: Array = [
			[1, 5, leaf], [2, 5, leaf], [3, 5, leaf], [4, 5, leaf], [5, 5, leaf],
			[1, 4, leaf], [2, 4, leaf], [3, 4, leaf], [4, 4, leaf], [5, 4, leaf],
			[2, 3, skin], [3, 3, skin], [4, 3, skin], [5, 3, skin], [6, 3, skin],
			[0, 2, skin], [1, 2, skin], [2, 2, skin], [3, 2, skin], [4, 2, skin], [5, 2, skin], [6, 2, skin],
			[2, 1, skin], [3, 1, skin], [4, 1, skin], [5, 1, skin],
			[2, 0, skin], [3, 0, skin], [5, 0, skin],
		]
		var s := 18.0
		for raw in cells:
			var cell: Array = raw
			var x := int(cell[0])
			if flip:
				x = 6 - x
			var y := int(cell[1])
			var p := origin + Vector2(float(x) * s, float(y) * s)
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(s + 2, s + 2)), ink)
		for raw2 in cells:
			var cell2: Array = raw2
			var x2 := int(cell2[0])
			if flip:
				x2 = 6 - x2
			var p2 := origin + Vector2(float(x2) * s, float(cell2[1]) * s)
			draw_rect(Rect2(p2, Vector2(s - 2, s - 2)), cell2[2])
