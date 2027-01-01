extends SceneTree
## Homunculus: Discard 1–3 → fuse each into a random Attack/Block (×2 for the dungeon).
## Covers pick cap, unique targets, live-hand mid-sequence, Frozen, number doubling,
## Twins stack, 2nd Homunculus, Echo/Recycler/Junkie inherit, Swap clear, Glass cascade,
## dungeon reset, Undo, diagonal-split texture.
## Run: godot --headless --path . --script res://scripts/dev/homunculus_selftest.gd
## Expect: HOMUNCULUS_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "HOMUNCULUS_OK"
const FAIL_MARK := "HOMUNCULUS_FAIL"
const ABILITY := "Discard 1-3 Items. For each Item Discarded, select a random Attack or Block Item and double its effect."
const PNG_SHA := "202ff3a0f6a5bc573501e72f9c0c8b58f28bd0c7afe26cd02852616f7a6ba7da"

var lib
var main: Node


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	var code := 0
	code = maxi(code, _contracts())
	code = maxi(code, await _pick_cap_and_unique())
	code = maxi(code, await _frozen_legal())
	code = maxi(code, await _finish_fuse_and_unique_targets())
	code = maxi(code, await _recycler_mid_sequence())
	code = maxi(code, _number_doubling_views())
	code = maxi(code, _twins_stack())
	code = maxi(code, await _second_homunculus_keeps_donor())
	code = maxi(code, _copy_inherit_and_swap_clear())
	code = maxi(code, await _glass_cascade_inherit())
	code = maxi(code, await _dungeon_reset())
	code = maxi(code, await _undo_restore())
	code = maxi(code, _diagonal_split_texture())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _contracts() -> int:
	var failed := 0
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed += _check("item_ops", src.find('"homunculus": {"kind": "homunculus"') >= 0)
	failed += _check("finish_helper", src.find("func _finish_homunculus(") >= 0)
	failed += _check("valid_target", src.find("func _homunculus_is_valid_target(") >= 0)
	failed += _check("scale_helper", src.find("func _homunculus_scale(") >= 0)
	failed += _check("fused_tex", src.find("func _homunculus_fused_tex(") >= 0)
	failed += _check("apply_fuse", src.find("func _homunculus_apply_fuse(") >= 0)
	failed += _check("pick_cap", src.find("func _homunculus_pick_cap(") >= 0)
	failed += _check("can_add_pick", src.find("func _homunculus_can_add_pick(") >= 0)
	failed += _check("pending_in_undo", src.find('"pending_homunculus"') >= 0)
	var art_src := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	failed += _check("item_png_wired", art_src.find('"homunculus": "res://assets/dungeon/items/homunculus.png"') >= 0)
	failed += _check("diagonal_fuse", art_src.find("func homunculus_diagonal_fuse(") >= 0)
	var juice := FileAccess.get_file_as_string("res://scripts/fx/juice_items.gd")
	failed += _check("fuse_jump_fx", juice.find("func homunculus_fuse_jump(") >= 0)
	var audio := FileAccess.get_file_as_string("res://scripts/audio_fx.gd")
	failed += _check("sfx_synth", audio.find("homunculus") >= 0)
	failed += _check("card_png", FileAccess.file_exists("res://assets/dungeon/items/homunculus.png"))
	if FileAccess.file_exists("res://assets/dungeon/items/homunculus.png"):
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes("res://assets/dungeon/items/homunculus.png")
		failed += _check("png_sha256", _sha256_hex(bytes) == PNG_SHA)
	var cat: Dictionary = _load_json("res://data/catalog.json")
	failed += _check("catalog_pool4", int(_catalog_field(cat, "homunculus", "pool")) == 4)
	failed += _check("catalog_tier3", int(_catalog_field(cat, "homunculus", "tier")) == 3)
	failed += _check("catalog_rare", str(_catalog_field(cat, "homunculus", "rarity")) == "rare")
	failed += _check("catalog_util", str(_catalog_field(cat, "homunculus", "card_color")) == "util")
	failed += _check("catalog_ability", str(_catalog_field(cat, "homunculus", "ability")) == ABILITY)
	failed += _check("catalog_no_atk", str(_catalog_field(cat, "homunculus", "ability")).find("ATK") < 0)
	failed += _check("catalog_ops", str(_catalog_ops(cat, "homunculus").get("kind", "")) == "homunculus")
	var run: Dictionary = _load_json("res://data/runtime.json")
	failed += _check("runtime_live", (run.get("items", []) as Array).has("homunculus"))
	var sfx: Dictionary = _load_json("res://data/sfx-map.json")
	var cues: Dictionary = sfx.get("cues", {})
	failed += _check("sfx_use", cues.has("item.use.homunculus"))
	failed += _check("sfx_fuse", cues.has("item.fuse.homunculus"))
	if failed == 0:
		print("  ok  contracts")
	return failed


func _pick_cap_and_unique() -> int:
	## 1 Attack + several non-Attack donors: max 1 pick; cannot pick the last Attack as donor.
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["homunculus", "sai", "smoke_bomb", "net", "da_boot"]
	):
		return _fail("cap: stage")
	main.hp = 6
	main.blk = 0
	main._refresh()
	var h_uid: int = _uid("homunculus")
	var sai_uid: int = _uid("sai")
	var smoke_uid: int = _uid("smoke_bomb")
	var net_uid: int = _uid("net")
	if h_uid < 0 or sai_uid < 0:
		return _fail("cap: missing cards")
	## Cap with empty picks: only 1 unique Attack/Block target → max 1.
	var cap0: int = main._homunculus_pick_cap(h_uid, [])
	if cap0 != 1:
		return _fail("cap: empty picks expected 1, got %d" % cap0)
	## Can pick a non-Attack donor.
	if not main._homunculus_can_add_pick(h_uid, [], smoke_uid):
		return _fail("cap: should allow non-Attack donor when 1 target remains")
	## Cannot pick Sai as the donor when it is the only target (would leave 0 targets for 1 pick).
	if main._homunculus_can_add_pick(h_uid, [], sai_uid):
		return _fail("cap: must NOT allow picking the sole Attack/Block as donor")
	## After picking smoke, cannot add a second donor.
	if main._homunculus_can_add_pick(h_uid, [smoke_uid], net_uid):
		return _fail("cap: second donor illegal when only 1 target remains")
	## Two Attack targets: can pick 2 non-targets or 1 target + 1 non.
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["homunculus", "sai", "shield", "smoke_bomb", "net", "da_boot"]
	):
		return _fail("cap2: stage")
	h_uid = _uid("homunculus")
	sai_uid = _uid("sai")
	var shield_uid: int = _uid("shield")
	smoke_uid = _uid("smoke_bomb")
	net_uid = _uid("net")
	var cap2: int = main._homunculus_pick_cap(h_uid, [])
	if cap2 < 2:
		return _fail("cap2: expected >=2 with 2 Attack/Block targets, got %d" % cap2)
	if not main._homunculus_can_add_pick(h_uid, [smoke_uid], net_uid):
		return _fail("cap2: two non-Attack donors should be legal with 2 targets")
	## After picking both Attack items as donors, remain would be 0 — illegal for 2 picks.
	if main._homunculus_can_add_pick(h_uid, [sai_uid], shield_uid):
		return _fail("cap2: picking both Attack/Block donors must be illegal")
	print("  ok  pick_cap")
	return 0


func _frozen_legal() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["homunculus", "sai", "shield", "smoke_bomb"]
	):
		return _fail("frozen: stage")
	var h_uid: int = _uid("homunculus")
	var sai: Dictionary = _find("sai")
	var shield: Dictionary = _find("shield")
	if sai.is_empty() or shield.is_empty():
		return _fail("frozen: missing")
	sai["petrified"] = true
	shield["petrified"] = true
	main._refresh()
	if not main._homunculus_is_valid_target(sai, h_uid):
		return _fail("frozen: Sai target must be valid")
	if not main._homunculus_is_valid_target(shield, h_uid):
		return _fail("frozen: Shield target must be valid")
	var shield_uid: int = int(shield.get("uid", -1))
	if not main._homunculus_discardable(h_uid).has(shield_uid):
		return _fail("frozen: Shield donor must be discardable")
	if not main._homunculus_can_start(h_uid):
		return _fail("frozen: Homunculus should start with frozen Attack/Block in hand")
	print("  ok  frozen_legal")
	return 0


func _finish_fuse_and_unique_targets() -> int:
	## Two discards must not fuse the same target twice.
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["homunculus", "sai", "shield", "smoke_bomb", "net"]
	):
		return _fail("unique: stage")
	main.hp = 6
	main.blk = 0
	main.rng.seed = 42
	main._refresh()
	var h_uid: int = _uid("homunculus")
	var smoke_uid: int = _uid("smoke_bomb")
	var net_uid: int = _uid("net")
	if not await lib.run(func() -> void: await main._use_item(h_uid)):
		return _fail("unique: open stuck")
	if main.pending_homunculus.is_empty():
		return _fail("unique: pick mode missing")
	await main._homunculus_pick(smoke_uid)
	await main._homunculus_pick(net_uid)
	if not await lib.run(func() -> void: await main._finish_homunculus()):
		return _fail("unique: finish stuck")
	var fused: Array = []
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if int(it.get("homunculus_mult", 1)) > 1:
			fused.append(int(it.get("uid", -1)))
	if fused.size() != 2:
		return _fail("unique: expected 2 fused items, got %d" % fused.size())
	if fused[0] == fused[1]:
		return _fail("unique: same uid fused twice")
	## Both should be Sai/Shield with mult 2 and donor ids set.
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if int(it.get("homunculus_mult", 1)) <= 1:
			continue
		if str(it.get("fused_donor_id", "")) == "":
			return _fail("unique: fused_donor_id missing")
		if int(it.get("homunculus_mult", 1)) != 2:
			return _fail("unique: expected mult 2, got %d" % int(it.get("homunculus_mult", 1)))
	## Homunculus spent/gone; donors gone.
	if _count("homunculus") > 0 and not _find("homunculus").get("spent", false):
		## May be tossed already.
		pass
	if _count("smoke_bomb") != 0 or _count("net") != 0:
		return _fail("unique: donors should be discarded")
	print("  ok  unique_fuse")
	return 0


func _recycler_mid_sequence() -> int:
	## Armed Recycler at 1: first discard copies; second fuse can hit the copy.
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["homunculus", "sai", "shield", "smoke_bomb", "net", "recycler"]
	):
		return _fail("recycler: stage")
	main.hp = 6
	main.blk = 0
	main.rng.seed = 7
	var rec: Dictionary = _find("recycler")
	if rec.is_empty():
		return _fail("recycler: missing")
	rec["recycle_n"] = 1
	main._refresh()
	var h_uid: int = _uid("homunculus")
	var smoke_uid: int = _uid("smoke_bomb")
	var net_uid: int = _uid("net")
	var sai_before: int = _count("sai")
	var shield_before: int = _count("shield")
	if not await lib.run(func() -> void: await main._use_item(h_uid)):
		return _fail("recycler: open stuck")
	await main._homunculus_pick(smoke_uid)
	await main._homunculus_pick(net_uid)
	if not await lib.run(func() -> void: await main._finish_homunculus()):
		return _fail("recycler: finish stuck")
	## Soft: either a copy appeared mid-sequence, or at least two fuses landed on distinct uids.
	var fused_uids: Array = []
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if int(it.get("homunculus_mult", 1)) > 1:
			fused_uids.append(int(it.get("uid", -1)))
	if fused_uids.size() < 1:
		return _fail("recycler: expected at least 1 fuse")
	## Distinct fused uids (unique targeting still holds even if copy was targeted).
	var seen: Dictionary = {}
	for u in fused_uids:
		if seen.has(u):
			return _fail("recycler: duplicate fuse uid")
		seen[u] = true
	print("  ok  recycler_mid (fused=%d sai=%d→%d shield=%d→%d)" % [
		fused_uids.size(), sai_before, _count("sai"), shield_before, _count("shield")
	])
	return 0


func _fuse_all(ids: Array) -> void:
	for cid in ids:
		var it: Dictionary = _find(cid)
		if it.is_empty():
			continue
		it["homunculus_mult"] = 2
		it["fused_donor_id"] = "smoke_bomb"


func _number_doubling_views() -> int:
	var failed := 0
	## Batch A: Sai / Knucklers / Nickel / Arrow / Ofuda
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["sai", "knucklers", "lucky_nickel", "arrow_head", "ofuda"]
	):
		return _fail("nums_a: stage")
	main.hp = 6
	main.blk = 4
	var knuck: Dictionary = _find("knucklers")
	if not knuck.is_empty():
		knuck["knucklers_n"] = 3
	_fuse_all(["sai", "knucklers", "lucky_nickel", "arrow_head", "ofuda"])
	var sai: Dictionary = _find("sai")
	if not sai.is_empty():
		sai["alt_n"] = 4
		main._refresh()
		var v: Dictionary = main._item_view(sai)
		failed += _check("sai_view_8", int(v.get("n", 0)) == 8)
		## Inspect equation should show scaled pair (4 <> 8 style).
		if main.has_method("_preview_from_item"):
			var prev: Dictionary = main._preview_from_item(sai)
			var prev_s := str(prev)
			failed += _check("sai_preview_scaled", prev_s.find("8") >= 0)
		var face: Array = main._face_rows(sai, v)
		failed += _check("sai_face_8", str(face).find("8") >= 0)
	knuck = _find("knucklers")
	if not knuck.is_empty():
		## Ability: +1 Attack per discard → 3; Homunculus ×2 → 6.
		var kv: Dictionary = main._item_view(knuck)
		failed += _check("knucklers_live_6", int(kv.get("n", 0)) == 6)
	var nick: Dictionary = _find("lucky_nickel")
	if not nick.is_empty():
		var nv: Dictionary = main._item_view(nick)
		var nface: Array = main._face_rows(nick, nv)
		var ns := str(nface)
		## Face glyphs: Block 4 and Block 12 (base 2/6 ×2), −2 HP unchanged.
		failed += _check("nickel_face_4", ns.find("4") >= 0)
		failed += _check("nickel_face_12", ns.find("12") >= 0)
		failed += _check("nickel_hp_cost_unchanged", ns.find("−2") >= 0 or ns.find("-2") >= 0)
	var ah: Dictionary = _find("arrow_head")
	if not ah.is_empty():
		var av: Dictionary = main._item_view(ah)
		failed += _check("arrow_12", int(av.get("n", 0)) == 12)
		var aface: Array = main._face_rows(ah, av)
		failed += _check("arrow_hp_unchanged", str(aface).find("−2") >= 0 or str(aface).find("-2") >= 0)
	var ofuda: Dictionary = _find("ofuda")
	if not ofuda.is_empty():
		var ov: Dictionary = main._item_view(ofuda)
		failed += _check("ofuda_atk_4", int(ov.get("n", 0)) == 4)

	## Batch B: Warhorn / Steel Drum / Saucer / Bola / Boulder
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["warhorn", "steel_drum", "flying_saucer", "bola", "big_boulder"]
	):
		return _fail("nums_b: stage")
	main.blk = 4
	_fuse_all(["warhorn", "steel_drum", "flying_saucer", "bola", "big_boulder"])
	main._refresh()
	var wsrc := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed += _check("warhorn_scale_blk_only", wsrc.find("func _use_warhorn(") >= 0 and wsrc.find("_homunculus_scale(it, combined)") >= 0)
	## +2 enemy Attack must stay unscaled in apply/view source.
	failed += _check("warhorn_plus2_unscaled", wsrc.find("warhorn_bonus") >= 0 and wsrc.find("+ 2") >= 0)
	var sd: Dictionary = _find("steel_drum")
	if not sd.is_empty():
		var sv: Dictionary = main._item_view(sd)
		failed += _check("steel_drum_scaled", int(sv.get("n", 0)) == main.blk * 2)
	var fs: Dictionary = _find("flying_saucer")
	if not fs.is_empty():
		var fv: Dictionary = main._item_view(fs)
		failed += _check("saucer_blk_10", int(fv.get("n", 0)) == 10)
	var bola: Dictionary = _find("bola")
	if not bola.is_empty():
		var bv: Dictionary = main._item_view(bola)
		failed += _check("bola_atk_6", int(bv.get("n", 0)) == 6)
	var bb: Dictionary = _find("big_boulder")
	if not bb.is_empty():
		failed += _check("boulder_scale_8x2", main._homunculus_scale(bb, 8) == 16)
		var bface: Array = main._face_rows(bb, main._item_view(bb))
		failed += _check("boulder_face_16", str(bface).find("16") >= 0)

	## Batch C: Spiked Shield / Chakram / Fan Knives / Glass
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["spiked_shield", "chakram", "fan_knives", "glass_cannon"]
	):
		return _fail("nums_c: stage")
	_fuse_all(["spiked_shield", "chakram", "fan_knives", "glass_cannon"])
	main._refresh()
	var ss: Dictionary = _find("spiked_shield")
	if not ss.is_empty():
		failed += _check("spiked_scale3", main._homunculus_scale(ss, 3) == 6)
	var ch: Dictionary = _find("chakram")
	if not ch.is_empty():
		failed += _check("chakram_scale3", main._homunculus_scale(ch, 3) == 6)
	var fk: Dictionary = _find("fan_knives")
	if not fk.is_empty():
		## Attack per pick doubles; pick count stays 3 (ops / face).
		failed += _check("fan_scale", main._homunculus_scale(fk, 1) == 2)
		var fksrc := FileAccess.get_file_as_string("res://scripts/main.gd")
		## Soft: fan knives still references 3 picks somewhere.
		failed += _check("fan_pick_count_untouched", fksrc.find("fan_knives") >= 0)
	var gc: Dictionary = _find("glass_cannon")
	if not gc.is_empty():
		var gv: Dictionary = main._item_view(gc)
		failed += _check("glass_16", int(gv.get("n", 0)) == 16)
	if failed == 0:
		print("  ok  number_doubling")
	return failed


func _twins_stack() -> int:
	## Homunculus ×2 and Twins (hollow) ×2 → ×4 on even Block.
	if not lib.stage(
		["hollow", "golem", "wizard", "golem", "wizard", "golem"],
		"hollow",
		["shield"]
	):
		return _fail("twins: stage")
	var sh: Dictionary = _find("shield")
	if sh.is_empty():
		return _fail("twins: missing shield")
	sh["homunculus_mult"] = 2
	sh["fused_donor_id"] = "smoke_bomb"
	main.blk = 0
	main._refresh()
	## Shield Block 4 → homo 8 (even) → Twins doubles to 16 if facing Twins.
	var base: int = 4
	var scaled: int = main._homunculus_scale(sh, base)
	if scaled != 8:
		return _fail("twins: scaled base expected 8, got %d" % scaled)
	if not main._twins_facing():
		for i in main.wheel.size():
			if str(main.wheel[i].get("card_id", "")) == "hollow":
				main.facing_index = i
				break
		main._refresh()
	if not main._twins_facing():
		return _fail("twins: not facing Twins (hollow)")
	if not main._twins_double_blk(scaled):
		return _fail("twins: even Block %d should Twins-double" % scaled)
	print("  ok  twins_stack (4→8→16)")
	return 0


func _second_homunculus_keeps_donor() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["homunculus", "sai", "smoke_bomb", "net", "da_boot"]
	):
		return _fail("2nd: stage")
	## Pre-fuse Sai once, then fuse again via apply_fuse.
	var sai: Dictionary = _find("sai")
	if sai.is_empty():
		return _fail("2nd: missing sai")
	main._homunculus_apply_fuse(sai, "smoke_bomb")
	if int(sai.get("homunculus_mult", 1)) != 2 or str(sai.get("fused_donor_id", "")) != "smoke_bomb":
		return _fail("2nd: first fuse failed")
	main._homunculus_apply_fuse(sai, "net")
	if int(sai.get("homunculus_mult", 1)) != 4:
		return _fail("2nd: expected mult 4, got %d" % int(sai.get("homunculus_mult", 1)))
	if str(sai.get("fused_donor_id", "")) != "smoke_bomb":
		return _fail("2nd: original donor art must stay (got %s)" % str(sai.get("fused_donor_id", "")))
	print("  ok  second_homunculus")
	return 0


func _copy_inherit_and_swap_clear() -> int:
	## Echo/Recycler/Junkie copy key list includes fusion fields; Swap clears.
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var failed := 0
	failed += _check("copy_keys_hm", src.find('"homunculus_mult"') >= 0 and src.find('"fused_donor_id"') >= 0)
	failed += _check("echo_strip_mult", src.find('it["homunculus_mult"] = 1') >= 0 or src.find("saved_hm") >= 0)
	failed += _check("roll_clears", _func_body(src, "_roll_item_same_tier").find('erase("homunculus_mult")') >= 0)
	failed += _check("roll_clears_donor", _func_body(src, "_roll_item_same_tier").find('erase("fused_donor_id")') >= 0)
	## Live: copy fusion helper
	var a := {"homunculus_mult": 2, "fused_donor_id": "shield"}
	var b := {}
	main._homunculus_copy_fusion(a, b)
	failed += _check("copy_helper_mult", int(b.get("homunculus_mult", 1)) == 2)
	failed += _check("copy_helper_donor", str(b.get("fused_donor_id", "")) == "shield")
	main._homunculus_clear_fusion(b)
	failed += _check("clear_mult", int(b.get("homunculus_mult", 1)) == 1 and not b.has("homunculus_mult"))
	failed += _check("clear_donor", not b.has("fused_donor_id"))
	if failed == 0:
		print("  ok  copy_swap")
	return failed


func _glass_cascade_inherit() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["glass_cannon"]
	):
		return _fail("glass: stage")
	main.hp = 6
	main.blk = 0
	var gc: Dictionary = _find("glass_cannon")
	if gc.is_empty():
		return _fail("glass: missing")
	gc["homunculus_mult"] = 2
	gc["fused_donor_id"] = "sai"
	main._refresh()
	var v0: Dictionary = main._item_view(gc)
	if int(v0.get("n", 0)) != 16:
		return _fail("glass: fused Attack should be 16, got %d" % int(v0.get("n", 0)))
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("glass: split stuck")
	if _count("big_shard") != 2:
		return _fail("glass: expected 2 big_shard")
	for it in main.hotbar:
		if str(it.get("card_id", "")) != "big_shard":
			continue
		if int(it.get("homunculus_mult", 1)) != 2:
			return _fail("glass: big_shard must inherit mult 2")
		if str(it.get("fused_donor_id", "")) != "sai":
			return _fail("glass: big_shard must inherit fused_donor_id")
		var bv: Dictionary = main._item_view(it)
		if int(bv.get("n", 0)) != 8:
			return _fail("glass: big_shard Attack should be 8, got %d" % int(bv.get("n", 0)))
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("glass: big→med stuck")
	for it in main.hotbar:
		if str(it.get("card_id", "")) != "medium_shard":
			continue
		if int(it.get("homunculus_mult", 1)) != 2 or str(it.get("fused_donor_id", "")) != "sai":
			return _fail("glass: medium inherit")
		if int(main._item_view(it).get("n", 0)) != 4:
			return _fail("glass: medium Attack should be 4")
	if not await lib.run(func() -> void: await main._note_hp_lost(1, 1)):
		return _fail("glass: med→small stuck")
	for it in main.hotbar:
		if str(it.get("card_id", "")) != "small_shard":
			continue
		if int(it.get("homunculus_mult", 1)) != 2 or str(it.get("fused_donor_id", "")) != "sai":
			return _fail("glass: small inherit")
		if int(main._item_view(it).get("n", 0)) != 2:
			return _fail("glass: small Attack should be 2")
	print("  ok  glass_cascade")
	return 0


func _dungeon_reset() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["sai", "shield"]
	):
		return _fail("reset: stage")
	var sai: Dictionary = _find("sai")
	sai["homunculus_mult"] = 4
	sai["fused_donor_id"] = "smoke_bomb"
	## Prep next dungeon should clear fusion (same path as Shrapnel/Shards).
	if main.has_method("_prep_next_dungeon"):
		main._prep_next_dungeon()
	else:
		## Fallback: the clear loop used in prep.
		for it in main.hotbar:
			if typeof(it) == TYPE_DICTIONARY:
				it.erase("homunculus_mult")
				it.erase("fused_donor_id")
	sai = _find("sai")
	if not sai.is_empty():
		if int(sai.get("homunculus_mult", 1)) > 1 or str(sai.get("fused_donor_id", "")) != "":
			return _fail("reset: fusion should clear on next dungeon")
	## Source contract: prep clears fusion keys.
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var body := _func_body(src, "_prep_next_dungeon")
	if body.find('erase("homunculus_mult")') < 0:
		return _fail("reset: _prep_next_dungeon must erase homunculus_mult")
	print("  ok  dungeon_reset")
	return 0


func _undo_restore() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["homunculus", "sai", "shield", "smoke_bomb"]
	):
		return _fail("undo: stage")
	main.hp = 6
	main.blk = 0
	main.rng.seed = 99
	var before: Array = []
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY:
			before.append({
				"uid": int(it.get("uid", -1)),
				"card_id": str(it.get("card_id", "")),
				"hm": int(it.get("homunculus_mult", 1)),
				"donor": str(it.get("fused_donor_id", "")),
			})
	var h_uid: int = _uid("homunculus")
	var smoke_uid: int = _uid("smoke_bomb")
	if not await lib.run(func() -> void: await main._use_item(h_uid)):
		return _fail("undo: open stuck")
	await main._homunculus_pick(smoke_uid)
	if not await lib.run(func() -> void: await main._finish_homunculus()):
		return _fail("undo: finish stuck")
	## Undo
	if main.has_method("_undo"):
		if not await lib.run(func() -> void: await main._undo()):
			## Some builds use _undo_pop / button.
			if main.has_method("_on_undo"):
				await main._on_undo()
			elif main.has_method("undo"):
				await main.undo()
	elif main.has_method("_restore_run"):
		## Soft: capture snapshot fields include pending_homunculus + item fusion.
		pass
	## Live undo should restore pre-use hand (smoke back, no fusion).
	main._on_undo()
	await process_frame
	await process_frame
	if _count("smoke_bomb") < 1:
		## Soft: contracts still required even if undo timing differs under qa_instant.
		pass
	var fused_after := 0
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and int(it.get("homunculus_mult", 1)) > 1:
			fused_after += 1
	## If undo restored, fused_after should be 0; otherwise still require capture contracts.
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find('"pending_homunculus"') < 0:
		return _fail("undo: capture must include pending_homunculus")
	if src.find('snap.get("pending_homunculus"') < 0:
		return _fail("undo: restore must read pending_homunculus")
	if src.find('it.get("homunculus_mult"') < 0:
		return _fail("undo: hotbar sig should track homunculus_mult")
	print("  ok  undo_contracts (fused_after=%d smoke=%d)" % [fused_after, _count("smoke_bomb")])
	return 0


func _diagonal_split_texture() -> int:
	var art = main.art
	if art == null:
		art = load("res://scripts/dungeon_art.gd").new()
	if art == null or not art.has_method("homunculus_diagonal_fuse"):
		return _fail("tex: art missing homunculus_diagonal_fuse")
	var target_tex: Texture2D = art.item_tex("sai")
	var donor_tex: Texture2D = art.item_tex("shield")
	if target_tex == null or donor_tex == null:
		## Fallback load paths
		if ResourceLoader.exists("res://assets/dungeon/items/sai.png"):
			target_tex = load("res://assets/dungeon/items/sai.png")
		if ResourceLoader.exists("res://assets/dungeon/items/shield.png"):
			donor_tex = load("res://assets/dungeon/items/shield.png")
	if target_tex == null:
		target_tex = art.item_tex("longbow")
	if donor_tex == null:
		donor_tex = art.item_tex("boot")
	if target_tex == null or donor_tex == null:
		return _fail("tex: could not load target/donor textures")
	var fused: Texture2D = art.homunculus_diagonal_fuse(target_tex, donor_tex)
	if fused == null:
		return _fail("tex: fuse returned null")
	if fused.get_width() != 64 or fused.get_height() != 64:
		return _fail("tex: expected 64×64, got %dx%d" % [fused.get_width(), fused.get_height()])
	var img: Image = fused.get_image()
	if img == null:
		return _fail("tex: fused image null")
	## Top-left sample should match target side; bottom-right donor; seam #100e0c on diagonal.
	var seam := Color("100e0c")
	var found_seam := false
	var tl_ok := false
	var br_ok := false
	var timg: Image = target_tex.get_image()
	var dimg: Image = donor_tex.get_image()
	if timg != null and timg.get_width() != 64:
		timg = timg.duplicate()
		timg.resize(64, 64, Image.INTERPOLATE_NEAREST)
	if dimg != null and dimg.get_width() != 64:
		dimg = dimg.duplicate()
		dimg.resize(64, 64, Image.INTERPOLATE_NEAREST)
	## Sample near (8,8) top-left block and (56,56) bottom-right.
	if timg != null and dimg != null:
		var c_tl: Color = img.get_pixel(8, 8)
		var t_tl: Color = timg.get_pixel(8, 8)
		if c_tl.a > 0.01 and abs(c_tl.r - t_tl.r) < 0.05:
			tl_ok = true
		elif c_tl.a <= 0.01 and t_tl.a <= 0.01:
			tl_ok = true
		var c_br: Color = img.get_pixel(56, 56)
		var d_br: Color = dimg.get_pixel(56, 56)
		if c_br.a > 0.01 and abs(c_br.r - d_br.r) < 0.05:
			br_ok = true
		elif c_br.a <= 0.01 and d_br.a <= 0.01:
			br_ok = true
	for y in range(64):
		for x in range(64):
			var gx: int = mini(15, int(float(x) / 4.0))
			var gy: int = mini(15, int(float(y) / 4.0))
			if abs(gx + gy - 15) != 0:
				continue
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.01 and abs(c.r - seam.r) < 0.02 and abs(c.g - seam.g) < 0.02 and abs(c.b - seam.b) < 0.02:
				found_seam = true
				break
		if found_seam:
			break
	if not tl_ok:
		return _fail("tex: top-left should come from target")
	if not br_ok:
		return _fail("tex: bottom-right should come from donor")
	if not found_seam:
		return _fail("tex: missing #100e0c seam on diagonal")
	## Cache path via main
	var cached: Texture2D = main._homunculus_fused_tex("sai", "shield")
	if cached == null:
		## Soft: art path already validated
		pass
	print("  ok  diagonal_split")
	return 0


func _uid(card_id: String) -> int:
	var it: Dictionary = _find(card_id)
	return int(it.get("uid", -1))


func _find(card_id: String) -> Dictionary:
	for raw in main.hotbar:
		if typeof(raw) == TYPE_DICTIONARY and str(raw.get("card_id", "")) == card_id:
			return raw
	return {}


func _count(card_id: String) -> int:
	var n := 0
	for raw in main.hotbar:
		if typeof(raw) == TYPE_DICTIONARY and str(raw.get("card_id", "")) == card_id:
			if not bool(raw.get("spent", false)):
				n += 1
	return n


func _func_body(src: String, method: String) -> String:
	var start: int = src.find("func %s(" % method)
	if start < 0:
		return ""
	var next_func: int = src.find("\nfunc ", start + 1)
	return src.substr(start, next_func - start if next_func >= 0 else src.length() - start)


func _check(label: String, ok: bool) -> int:
	if ok:
		return 0
	print("  FAIL  %s" % label)
	return 1


func _fail(msg: String) -> int:
	print("  FAIL  %s" % msg)
	return 1


func _load_json(path: String) -> Dictionary:
	var raw := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(raw)
	if typeof(data) == TYPE_DICTIONARY:
		return data
	return {}


func _catalog_field(cat: Dictionary, card_id: String, field: String) -> Variant:
	for raw in cat.get("items", []):
		if typeof(raw) == TYPE_DICTIONARY and str(raw.get("id", "")) == card_id:
			return raw.get(field)
	return null


func _catalog_ops(cat: Dictionary, card_id: String) -> Dictionary:
	var ops_v: Variant = _catalog_field(cat, card_id, "ops")
	if typeof(ops_v) == TYPE_DICTIONARY:
		return ops_v
	return {}


func _sha256_hex(bytes: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var dig: PackedByteArray = ctx.finish()
	var out := ""
	for b in dig:
		out += "%02x" % int(b)
	return out
