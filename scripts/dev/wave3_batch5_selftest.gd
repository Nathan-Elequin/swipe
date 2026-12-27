extends SceneTree
## Wave 3 Batch 5 (#36): the Biome Entry Splash. Builds the real splash (scripts/ui/biome_splash.gd)
## with real monsters and checks: six monsters, the same six in the same order as handed in;
## a random line-up that differs by seed and repeats for one seed; the lowest pixel you can
## see of every monster on the lowest pixel you can see of Sprout; pure black shapes on
## every idle frame; every monster in the catalog audited for which way its picture looks,
## and mirrored when it looks right; nobody off screen, behind Sprout or on top of another;
## the game's dice untouched; no retired words in the splash's text. Then loads the real
## game and checks the splash is handed the six monsters the next dungeon deals.
##
## Run with the save folder pointed somewhere else (see AGENTS.md "Save safety"):
##   godot --headless --path . --script res://scripts/dev/wave3_batch5_selftest.gd
## Expect WAVE3_BATCH5_OK with counts, or WAVE3_BATCH5_FAIL with what went wrong.

const SPLASH := preload("res://scripts/ui/biome_splash.gd")
const ART := preload("res://scripts/dungeon_art.gd")
const AMBIENT := preload("res://scripts/fx/biome_ambient.gd")
const COPY := preload("res://scripts/player_copy.gd")
const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SAVE := "user://wave3_batch5_selftest_sandbox.json"
const SEEDS := 40

## The audit, by eye, 2026-12-27: which way each monster's splash picture looks as drawn.
## A monster that looks right must be mirrored on the splash; one that looks left must
## not be. A front-facing or symmetric one reads the same either way. Every monster in
## the catalog has to be in one of the three lists: a new monster fails here until it
## has been looked at.
const LOOKS_RIGHT := [
	"basilisk", "commander", "cultist", "damsel_in_distress", "dire_wolf", "dragon",
	"fairy", "goblin", "golem", "juggernaut", "kobold_trapper", "needleback",
	"ogre", "plague_doctor", "skeleton", "snitch", "speed_demon", "spider_queen",
	"wick", "zombie",
]
const LOOKS_LEFT := [
	"barkeep", "bodyguard", "eel", "glass_asp", "harpy", "huntsman",
	"mouse", "oddjob", "oligarch", "phoenix", "poison_frog", "quicksand_crab",
	"sandbag", "scorpion", "shark",
]
const FRONT := [
	"admirer", "almighty_worm", "amalgam", "anvil", "bandit", "bear_trap",
	"beggar", "berserker", "blood_diamond", "bookworm", "bounty_hunter", "brainiac",
	"brick", "bushido", "cleric", "clockwork_knight", "cloud_of_daggers", "collector",
	"cowardly_king", "crystal_warden", "death_bell", "druid", "fairweather", "fungal_colony",
	"gargoyle", "gelatinous_cube", "goblin_queen", "hired_hand", "hollow", "hornet_swarm",
	"hydra", "ice_queen", "imp", "junkie", "leech_league", "lich",
	"living_armor", "loner", "lurker", "magicat", "magneton", "martyr",
	"merchant", "mimic", "minotaur", "ohhhhhgr", "phantom", "phoenix_egg",
	"pincushion", "powder_keg", "prism", "rust_bucket", "scaredcrow", "shadow_puppet",
	"shambling_mound", "slime_boss", "snowball", "three_seeker", "triclops", "vampire",
	"wallflower", "wizard", "wraith",
]

const BIOMES := [
	{"id": "b1", "name": "Verdant Hollow"},
	{"id": "b2", "name": "Crystal Cavern"},
	{"id": "b3", "name": "Ashen Crypt"},
	{"id": "b4", "name": "Cinder Forge"},
	{"id": "b5", "name": "Shadow Abyss"},
]

var fails: Array = []
var checks: int = 0
var art


func _initialize() -> void:
	await _run()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	if fails.is_empty():
		print("WAVE3_BATCH5_OK %s" % _counts)
	else:
		print("WAVE3_BATCH5_FAIL %d of %d checks" % [fails.size(), checks])
		for f in fails.slice(0, 40):
			print("  - ", f)
	quit(0 if fails.is_empty() else 1)


var _counts := ""


func ok(what: String, cond: bool, detail: String = "") -> bool:
	checks += 1
	if not cond:
		fails.append(what + ("  [" + detail + "]" if detail != "" else ""))
	return cond


func _make(biome: Dictionary, monsters: Array, extra: Dictionary = {}):
	var s = SPLASH.new()
	root.add_child(s)
	s._biome_id = str(biome["id"])
	var ctx := {"biome_id": biome["id"], "biome_name": biome["name"], "dungeon_index": int(str(biome["id"]).substr(1)),
		"delves": 2, "monsters": monsters}
	ctx.merge(extra, true)
	s._ctx = ctx
	s._build()
	return s


func _img(tex: Texture2D) -> Image:
	var img: Image = tex.get_image()
	if img != null and img.is_compressed():
		img.decompress()
	return img


func _run() -> void:
	COPY.reload()
	art = ART.new()
	art.setup()
	var cat: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var all_ids: Array = []
	for m in cat["monsters"]:
		all_ids.append(str(m["id"]))

	## --- 1. Every monster audited; the splash mirrors the ones that look right ---
	var audited := 0
	var mirrored := 0
	var kept := 0
	var front := 0
	for id in all_ids:
		var lists: int = int(LOOKS_RIGHT.has(id)) + int(LOOKS_LEFT.has(id)) + int(FRONT.has(id))
		if not ok("%s is in exactly one audit list" % id, lists == 1, "in %d" % lists):
			continue
		audited += 1
		var flip: bool = SPLASH.splash_flip_h(id)
		if LOOKS_RIGHT.has(id):
			ok("%s looks right, so the splash mirrors it" % id, flip)
		elif LOOKS_LEFT.has(id):
			ok("%s looks left, so the splash leaves it" % id, not flip)
		else:
			front += 1
		if flip:
			mirrored += 1
		else:
			kept += 1
	for id in LOOKS_RIGHT + LOOKS_LEFT + FRONT:
		ok("%s in the audit is a real monster" % id, all_ids.has(id))
	for id in SPLASH.SPLASH_FACES.keys():
		ok("%s in the splash's own table is a real monster" % id, all_ids.has(str(id)))

	## --- 2. Every monster that has a picture, six at a time, on every area ---
	var with_art: Array = []
	for id in all_ids:
		if not (art.monster_idle(id) as Array).is_empty():
			with_art.append(id)
	ok("nearly every monster has a picture", with_art.size() >= all_ids.size() - 2, "%d of %d" % [with_art.size(), all_ids.size()])
	var pixels := 0
	var frames_n := 0
	var grounded := 0
	var layouts := 0
	var group_i := 0
	var at := 0
	while at < with_art.size():
		var six: Array = []
		for k in 6:
			six.append(with_art[(at + k) % with_art.size()])
		at += 6
		var biome: Dictionary = BIOMES[group_i % BIOMES.size()]
		group_i += 1
		var s = _make(biome, six, {"layout_seed": 100 + group_i})
		await process_frame
		ok("%s: six monsters" % str(six), int(s.monster_count()) == 6, str(s.monster_count()))
		ok("%s: the same six, same order" % str(six), Array(s.splash_monster_ids()) == six, str(s.splash_monster_ids()))
		ok("%s: all look left" % str(six), s.monsters_face_left())
		ok("%s: all pure black" % str(six), s.monsters_fully_black())
		ok("%s: idles are playing" % str(six), s.monsters_idle_playing())
		var ground: float = s.ground_y()
		var sprout: Rect2 = s.sprout_visible_rect()
		## Above the area's drifting haze (which would tint a black shape), under the words.
		ok("the monsters are drawn over the ambient kit and under the chrome",
			int(s._monster_host.z_index) > AMBIENT.Z_NEAR and int(s._monster_host.z_index) < SPLASH.CHROME_Z - 1 and not s._monster_host.z_as_relative,
			str(s._monster_host.z_index))
		ok("Sprout's feet are the ground", absf(sprout.end.y - ground) < 0.01 and ground > 600.0 and ground < 800.0, str(ground))
		for i in s.monster_count():
			var id: String = str(six[i])
			var spr: AnimatedSprite2D = s._monster_sprites[i]
			ok("%s flip matches the audit" % id, spr.flip_h == SPLASH.splash_flip_h(id))
			ok("%s is drawn through the black material" % id, spr.material == SPLASH.silhouette_material() and spr.modulate == Color.BLACK)
			## The lowest and outermost pixels you can see, read from the frames themselves.
			var low := -INF
			var left := INF
			var right := -INF
			var top := INF
			for fi in spr.sprite_frames.get_frame_count("idle"):
				var tex: Texture2D = spr.sprite_frames.get_frame_texture("idle", fi)
				var img: Image = _img(tex)
				var size: Vector2 = tex.get_size()
				frames_n += 1
				for y in img.get_height():
					for x in img.get_width():
						var src: Color = img.get_pixel(x, y)
						var out: Color = SPLASH.silhouette_pixel(src)
						pixels += 1
						if out.r != 0.0 or out.g != 0.0 or out.b != 0.0 or (out.a != 0.0 and out.a != 1.0):
							ok("%s frame %d pixel %d,%d is black or clear" % [id, fi, x, y], false, str(out))
						if out.a < 1.0:
							continue
						var lx0: float = float(x) - size.x * 0.5
						var lx1: float = lx0 + 1.0
						if spr.flip_h:
							var t: float = -lx1
							lx1 = -lx0
							lx0 = t
						left = minf(left, spr.position.x + lx0 * spr.scale.x)
						right = maxf(right, spr.position.x + lx1 * spr.scale.x)
						top = minf(top, spr.position.y + (float(y) - size.y * 0.5) * spr.scale.y)
						low = maxf(low, spr.position.y + (float(y) + 1.0 - size.y * 0.5) * spr.scale.y)
			if ok("%s: its lowest visible pixel is on Sprout's ground" % id, absf(low - ground) <= 0.51, "feet %.2f ground %.2f" % [low, ground]):
				grounded += 1
			var seen: Rect2 = s.monster_visible_rect(i)
			ok("%s: the splash's own measure agrees with the pixels" % id,
				absf(seen.position.x - left) < 0.51 and absf(seen.end.x - right) < 0.51 and absf(seen.position.y - top) < 0.51 and absf(seen.end.y - low) < 0.51,
				"%s vs %.1f..%.1f, %.1f..%.1f" % [str(seen), left, right, top, low])
			ok("%s: on screen" % id, left >= sprout.end.x + 20.0 and right <= 1680.0 - 20.0 and top >= 48.0 + 200.0, "x %.0f..%.0f top %.0f" % [left, right, top])
			ok("%s: clear of Sprout" % id, not seen.intersects(sprout.grow(8.0)))
			ok("%s: big enough to read, small enough to share the row" % id,
				seen.size.x <= SPLASH.MONSTER_MAX_W + 0.5 and seen.size.y <= SPLASH.MONSTER_MAX_H + 0.5 and maxf(seen.size.x, seen.size.y) >= 96.0, str(seen.size))
			ok("%s: not a plain black box" % id, not SPLASH.is_plain_box(spr.sprite_frames.get_frame_texture("idle", 0)))
		_no_overlap(s, str(six))
		layouts += 1
		s.queue_free()
		await process_frame

	## --- 3. Random placement: differs by seed, repeats for one seed, picks nobody ---
	var roster: Array = ["dragon", "mouse", "skeleton", "shark", "ice_queen", "dire_wolf"]
	var seen_orders := {}
	var seen_xs := {}
	var s3 = _make(BIOMES[1], roster, {"layout_seed": 1})
	await process_frame
	for sd in SEEDS:
		s3.reshuffle(sd)
		var xs: Array = []
		for i in 6:
			xs.append(snappedf(s3.monster_visible_rect(i).position.x, 0.01))
		var order: Array = range(6)
		order.sort_custom(func(a, b): return xs[a] < xs[b])
		seen_orders[str(order)] = true
		seen_xs[str(xs)] = true
		ok("seed %d: same six, same order of ids" % sd, Array(s3.splash_monster_ids()) == roster)
		ok("seed %d: all on the ground" % sd, _all_grounded(s3))
		_no_overlap(s3, "seed %d" % sd)
		for i in 6:
			var r: Rect2 = s3.monster_visible_rect(i)
			ok("seed %d: monster %d on screen and clear of Sprout" % [sd, i], r.position.x >= s3.sprout_visible_rect().end.x + 20.0 and r.end.x <= 1660.0, str(r))
		## The same seed again: the same places.
		s3.reshuffle(sd)
		var again: Array = []
		for i in 6:
			again.append(snappedf(s3.monster_visible_rect(i).position.x, 0.01))
		ok("seed %d repeats" % sd, again == xs)
		layouts += 1
	ok("%d seeds gave many different orders" % SEEDS, seen_orders.size() >= SEEDS / 2, str(seen_orders.size()))
	ok("%d seeds gave %d different line-ups" % [SEEDS, SEEDS], seen_xs.size() == SEEDS, str(seen_xs.size()))
	s3.queue_free()
	await process_frame
	## With no seed handed in, each arrival rolls its own.
	var rolled := {}
	for k in 6:
		var s4 = _make(BIOMES[0], roster)
		rolled[int(s4.layout_seed())] = true
		s4.queue_free()
	await process_frame
	ok("arrivals with no seed roll different line-ups", rolled.size() >= 5, str(rolled.size()))
	## The game's shared dice are not rolled by any of it.
	seed(20261227)
	var want: Array = [randi(), randi(), randi()]
	seed(20261227)
	var s5 = _make(BIOMES[2], roster)
	s5.reshuffle()
	s5.reshuffle(7)
	s5.queue_free()
	var got: Array = [randi(), randi(), randi()]
	ok("the shared dice roll the same with or without a splash", want == got)
	await process_frame

	## --- 4. Edges: more than six, fewer than six, none, a portal picture ---
	var ten: Array = ["goblin", "ogre", "dragon", "bandit", "skeleton", "slime_boss", "lich", "wizard", "golem", "harpy"]
	var s6 = _make(BIOMES[0], ten)
	ok("ten dealt: the first six stand on the splash", Array(s6.splash_monster_ids()) == ten.slice(0, 6), str(s6.splash_monster_ids()))
	s6.queue_free()
	var s7 = _make(BIOMES[0], ["goblin", "shark"])
	ok("two monsters: two on the ground", int(s7.monster_count()) == 2 and _all_grounded(s7))
	s7.queue_free()
	var s8 = _make(BIOMES[0], [])
	ok("no monsters: none shown, no mist", int(s8.monster_count()) == 0 and not s8._mist.visible)
	s8.queue_free()
	var s9 = SPLASH.new()
	root.add_child(s9)
	s9._biome_id = "b2"
	s9._art_override = "res://assets/ui/biome_splash/bg_crystal_placeholder.png"
	s9._ctx = {"biome_id": "b2", "biome_name": "Crystal Cavern", "monsters": roster}
	s9._build()
	ok("a portal picture shows no monsters", int(s9.monster_count()) == 0 and not s9._monster_host.visible)
	s9.queue_free()
	var s10 = _make(BIOMES[4], ["mimic", "wraith", "imp", "fairy", "cloud_of_daggers", "quicksand_crab"], {"layout_seed": 3})
	ok("floaters and the Mimic: all on the ground, none a plain box", _all_grounded(s10) and int(s10.monster_count()) == 6)
	s10.queue_free()
	await process_frame

	## --- 5. Words a player can read on the splash ---
	var banned := RegEx.new()
	banned.compile("(?i)\\b(tier|tiers|atk)\\b")
	var texts := 0
	for b in BIOMES:
		for seen_before in [false, true]:
			var s11 = _make(b, roster, {"seen_before": seen_before})
			var blob: Array = []
			for v in (s11.chrome_texts() as Dictionary).values():
				blob.append(str(v))
			for page in SPLASH.narration_pages_for_name(str(b["name"])):
				blob.append(str(page))
			for lab in s11.find_children("*", "Label", true, false):
				blob.append(str((lab as Label).text))
			for line in blob:
				texts += 1
				ok("%s text has no retired word: '%s'" % [str(b["id"]), line], banned.search(line) == null)
			s11.queue_free()
	await process_frame
	var src := FileAccess.get_file_as_string("res://scripts/ui/biome_splash.gd")
	ok("the splash loads nothing from scripts/dev", src.find("scripts/dev/") < 0)

	## --- 6. The real game hands the splash the six monsters the next dungeon deals ---
	var real := await _real_game()

	_counts = "monsters_audited=%d mirrored=%d not_mirrored=%d (looks_right=%d looks_left=%d front_or_symmetric=%d) monsters_grounded=%d layouts=%d seeds=%d frames=%d pixels_black_or_clear=%d texts=%d real_game=%s checks=%d" % [
		audited, mirrored, kept, LOOKS_RIGHT.size(), LOOKS_LEFT.size(), front, grounded, layouts, SEEDS, frames_n, pixels, texts, real, checks]


func _all_grounded(s) -> bool:
	var ground: float = s.ground_y()
	for i in s.monster_count():
		if absf(s.monster_visible_rect(i).end.y - ground) > 0.51:
			return false
	return s.monster_count() > 0


func _no_overlap(s, label: String) -> void:
	for i in s.monster_count():
		for j in range(i + 1, s.monster_count()):
			var a: Rect2 = s.monster_visible_rect(i)
			var b: Rect2 = s.monster_visible_rect(j)
			var gap: float = maxf(a.position.x, b.position.x) - minf(a.end.x, b.end.x)
			ok("%s: monsters %d and %d do not overlap" % [label, i, j], gap >= SPLASH.MONSTER_MIN_GAP - 0.51, "gap %.1f" % gap)


func _real_game() -> String:
	var lib = LIB.new()
	if not ok("the game loads", await lib.boot(self)):
		return "not loaded"
	var main = lib.main
	main.home_cabin._save_path_override = SAVE
	main._playtest_middle()
	for i in 30:
		await process_frame
	paused = false
	var out: Array = []
	for bid in ["b1", "b2", "b3"]:
		var deal: Dictionary = (main._campaign.state.get("next_run", {}) as Dictionary).get("deals", {}).get(bid, {})
		var dealt: Array = (deal.get("ids", []) as Array).duplicate()
		if not ok("%s has a dungeon dealt for the next outing" % bid, dealt.size() >= 6, str(dealt)):
			continue
		var before: String = JSON.stringify(main._campaign.state)
		var dice: int = main.rng.state
		var ctx: Dictionary = main._campaign_splash_ctx(bid, int(bid.substr(1)))
		var s = SPLASH.new()
		main.add_child(s)
		s.play_in(bid, ctx)
		for i in 8:
			await process_frame
		s.reshuffle()
		ok("%s: the splash shows the first six the dungeon deals, in order" % bid, Array(s.splash_monster_ids()) == dealt.slice(0, 6),
			"%s vs %s" % [str(s.splash_monster_ids()), str(dealt.slice(0, 6))])
		ok("%s: grounded, black, looking left in the real game" % bid, _all_grounded(s) and s.monsters_fully_black() and s.monsters_face_left())
		ok("%s: the game's dice were not rolled" % bid, int(main.rng.state) == dice)
		ok("%s: the campaign save in memory is unchanged" % bid, JSON.stringify(main._campaign.state) == before)
		out.append("%s:%s" % [bid, ",".join(PackedStringArray(s.splash_monster_ids()))])
		s.queue_free()
		await process_frame
	return " ".join(PackedStringArray(out))
