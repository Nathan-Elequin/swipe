extends SceneTree
## Powder Keg Short Fuse — Pool 3 Minion: On Spin −1 HP; facing Defeat two extra Attacks.
## Run: godot --headless --path . --script res://scripts/dev/powder_keg_selftest.gd
## Expect: POWDER_KEG_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "On Spin, I Lose 1 HP. If you are facing me when I am Defeated, I Attack you twice more."
const OK_MARK := "POWDER_KEG_OK"
const FAIL_MARK := "POWDER_KEG_FAIL"

var lib
var failed := false
var main


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	failed = _catalog_contracts() or failed
	failed = _source_wired() or failed
	failed = _assets_load() or failed
	failed = await _spin_loses_one_hp() or failed
	failed = await _facing_defeat_extra_attacks() or failed
	failed = await _off_facing_no_extra() or failed
	failed = await _silence_skips_spin_tick() or failed
	failed = await _off_face_lethal_fills_seat() or failed
	Engine.time_scale = 1.0
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _check(name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return false
	print("  FAIL ", name)
	failed = true
	return true


func _fail(label: String, why: String) -> bool:
	print("  FAIL %s — %s" % [label, why])
	failed = true
	return true


func _pass(label: String) -> bool:
	print("  ok  ", label)
	return false


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _read_text(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text()


func _catalog_contracts() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "powder_keg":
			row = m
			break
	bad = _check("catalog_row", not row.is_empty()) or bad
	bad = _check("catalog_name", str(row.get("name", "")) == "Powder Keg") or bad
	bad = _check("catalog_call", str(row.get("call_name", "")) == "Short Fuse") or bad
	bad = _check("catalog_ability", str(row.get("ability", "")) == ABILITY) or bad
	bad = _check("catalog_no_ATK", str(row.get("ability", "")).find("ATK") < 0) or bad
	bad = _check("catalog_explainer_no_ATK", str(row.get("explainer", "")).find("ATK") < 0) or bad
	bad = _check("catalog_hp4", int(row.get("hp_base", 0)) == 4) or bad
	bad = _check("catalog_atk2", int(row.get("atk_base", 0)) == 2) or bad
	bad = _check("catalog_tier1", int(row.get("tier", 0)) == 1) or bad
	bad = _check("catalog_pool3", int(row.get("pool", 0)) == 3) or bad
	bad = _check("catalog_live", str(row.get("status", "")) == "live") or bad
	bad = _check("catalog_art_flag", bool(row.get("flags", {}).get("art", false))) or bad
	var run: Dictionary = _load_json("res://data/runtime.json")
	bad = _check("runtime_live", (run.get("monsters", []) as Array).has("powder_keg")) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for m2 in board.get("monsters", []):
		if str(m2.get("id", "")) == "powder_keg":
			brow = m2
			break
	bad = _check("board_row", not brow.is_empty()) or bad
	bad = _check("board_ability", str(brow.get("ability", "")) == ABILITY) or bad
	bad = _check("will_order", preload("res://scripts/will_rules.gd").line_has("powder_keg")) or bad
	var live: Dictionary = main.monsters_by_id.get("powder_keg", {})
	bad = _check("monsters_by_id", not live.is_empty()) or bad
	bad = _check("live_hp4", int(live.get("hp_base", 0)) == 4) or bad
	bad = _check("live_atk2", int(live.get("atk_base", 0)) == 2) or bad
	return bad


func _source_wired() -> bool:
	var bad := false
	var src: String = _read_text("res://scripts/main.gd")
	bad = _check("monster_special", src.find('"powder_keg": {"id": "short_fuse"}') >= 0) or bad
	bad = _check("helper_on_spin", src.find("func _apply_powder_keg_on_spin(") >= 0) or bad
	bad = _check("helper_extra_attacks", src.find("func _powder_keg_extra_attacks(") >= 0) or bad
	var onspin_i: int = src.find("func _apply_powder_keg_on_spin(")
	var onspin_body: String = src.substr(onspin_i, 2200) if onspin_i >= 0 else ""
	bad = _check(
		"on_spin_hit_tree_fills",
		onspin_body.find("_hit_tree_enter()") >= 0 and onspin_body.find("await _hit_tree_leave()") >= 0
	) or bad
	## Web export drops scripts/dev/* — never const-preload it from runtime (existing
	## optional load() gates for editor tools are separate; do not add preloads).
	bad = _check("main_no_dev_preload", src.find('preload("res://scripts/dev/') < 0) or bad
	var fuse_i: int = src.find("func _powder_keg_short_fuse(")
	var fuse_body: String = src.substr(fuse_i, 2200) if fuse_i >= 0 else ""
	bad = _check("fuse_no_scripts_dev", fuse_body.find("scripts/dev/") < 0) or bad
	var art: String = _read_text("res://scripts/dungeon_art.gd")
	bad = _check(
		"dungeon_art_png",
		art.find('"powder_keg": "res://assets/dungeon/extra/powder_keg.png"') >= 0
	) or bad
	var fam: String = _read_text("res://scripts/fx/ability_families.gd")
	bad = _check("ability_family_strike", fam.find('"powder_keg": "strike"') >= 0) or bad
	var sfx: Dictionary = _load_json("res://data/sfx-map.json")
	var card_look: Dictionary = ((sfx.get("lookup", {}) as Dictionary).get("card_id", {}) as Dictionary).get("powder_keg", {})
	bad = _check("sfx_card", str(card_look.get("ability", "")) == "mon.ability.powder_keg") or bad
	var cues: Dictionary = sfx.get("cues", {}) as Dictionary
	bad = _check("sfx_cue", cues.has("mon.ability.powder_keg")) or bad
	return bad


func _assets_load() -> bool:
	var bad := false
	var paths: Array = [
		"res://assets/dungeon/extra/powder_keg.png",
		"res://assets/dungeon/anim/wheel/powder_keg_wheel_base.png",
		"res://assets/dungeon/anim/wheel/powder_keg_wheel_idle_f0.png",
		"res://assets/dungeon/anim/wheel/powder_keg_wheel_idle_f1.png",
		"res://assets/dungeon/anim/wheel/powder_keg_wheel_idle_f2.png",
		"res://assets/dungeon/anim/wheel/powder_keg_wheel_idle_f3.png",
		"res://assets/dungeon/anim/wheel/powder_keg_wheel_breathe_f0.png",
		"res://assets/dungeon/anim/wheel/powder_keg_wheel_breathe_f1.png",
		"res://assets/dungeon/anim/facing/powder_keg_facing_idle_f0.png",
		"res://assets/dungeon/anim/facing/powder_keg_facing_idle_f1.png",
		"res://assets/dungeon/anim/facing/powder_keg_facing_idle_f2.png",
		"res://assets/dungeon/anim/facing/powder_keg_facing_idle_f3.png",
		"res://assets/dungeon/anim/slash/powder_keg_slash_base.png",
		"res://assets/dungeon/anim/slash/powder_keg_slash_f0.png",
		"res://assets/dungeon/anim/slash/powder_keg_slash_f1.png",
		"res://assets/dungeon/anim/slash/powder_keg_slash_f2.png",
		"res://assets/dungeon/anim/slash/powder_keg_slash_f3.png",
	]
	for p in paths:
		var exists: bool = ResourceLoader.exists(p)
		bad = _check("asset_%s" % String(p).get_file(), exists) or bad
		if exists:
			var tex = load(p)
			bad = _check("load_%s" % String(p).get_file(), tex != null) or bad
	var art = main.art if main != null else null
	if art != null and art.has_method("monster_slash_frames"):
		var slash: Array = art.monster_slash_frames("powder_keg")
		bad = _check("slash_frames", slash.size() >= 4) or bad
	else:
		bad = _check("slash_frames", false) or bad
	return bad


func _index_of(card_id: String) -> int:
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == card_id and int(main.wheel[i].get("hp", 0)) > 0:
			return i
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == card_id:
			return i
	return -1


func _neighbor_hps(face: int) -> Array:
	var out: Array = []
	for ni in main._neighbors_of(face):
		out.append(int(main.wheel[ni].get("hp", 0)))
	return out


func _spin_loses_one_hp() -> bool:
	var label := "spin_loses_one_hp"
	if not lib.stage(
		["powder_keg", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail(label, "stage failed")
	var keg: int = _index_of("powder_keg")
	lib.set_face(4, 2)
	main.hp = 10
	var hp0: int = int(main.wheel[keg].get("hp", 0))
	await main._apply_powder_keg_on_spin()
	keg = _index_of("powder_keg")
	if keg < 0:
		return _fail(label, "keg missing")
	if int(main.wheel[keg].get("hp", 0)) != hp0 - 1:
		return _fail(label, "want HP %s got %s" % [hp0 - 1, main.wheel[keg].get("hp", 0)])
	return _pass(label)


func _facing_defeat_extra_attacks() -> bool:
	var label := "facing_defeat_extra_attacks"
	if not lib.stage(
		["powder_keg", "golem", "wizard", "golem", "wizard", "golem"],
		"powder_keg",
		["shield"]
	):
		return _fail(label, "stage failed")
	var face: int = main.facing_index
	main.wheel[face]["hp"] = 1
	main.wheel[face]["atk"] = 2
	main.hp = 10
	main.blk = 0
	var hp0: int = main.hp
	await main._powder_keg_extra_attacks(face)
	if main.hp != hp0 - 4:
		return _fail(label, "two extra Attacks of 2 want −4 HP, got player %s" % main.hp)
	return _pass(label)


func _off_face_lethal_fills_seat() -> bool:
	var label := "off_face_lethal_fills_seat"
	if not lib.stage(
		["powder_keg", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail(label, "stage failed")
	var keg: int = _index_of("powder_keg")
	if keg < 0:
		return _fail(label, "keg missing")
	main.wheel[keg]["hp"] = 1
	main.in_delve = true
	main.delve_deck.clear()
	main.delve_deck.append("lich")
	main.delve_deck.append("ogre")
	if main.dungeon_deck_ui != null and main.dungeon_deck_ui.has_method("set_count"):
		main.dungeon_deck_ui.set_count(main.delve_deck.size())
	main.hp = 10
	main.blk = 20
	main.phase = "fighting"
	main._spin_inflight = true
	main._on_spin_stack_open = true
	main._item_resolve_depth = 0
	main._item_hold = false
	main._defer_slay = 0
	if main.logic_qa != null:
		main.logic_qa.busy = true
	var before_deck: int = main.delve_deck.size()
	await main._apply_powder_keg_on_spin()
	if _has_delve_hole():
		return _fail(label, "Short Fuse left an empty seat")
	if _index_any("powder_keg") >= 0:
		return _fail(label, "keg still on the wheel")
	if _index_any("lich") < 0:
		return _fail(label, "deck did not fill the keg seat")
	if main.delve_deck.size() != before_deck - 1:
		return _fail(label, "deck size %s want %s" % [main.delve_deck.size(), before_deck - 1])
	if str(main.wheel[main.facing_index].get("card_id", "")) != "golem":
		return _fail(label, "facing should stay Golem")
	return _pass(label)


func _index_any(card_id: String) -> int:
	for i in main.wheel.size():
		if typeof(main.wheel[i]) != TYPE_DICTIONARY:
			continue
		if str(main.wheel[i].get("card_id", "")) == card_id:
			return i
	return -1


func _has_delve_hole() -> bool:
	for s in main.wheel:
		if typeof(s) != TYPE_DICTIONARY:
			continue
		if bool(s.get("delve_hole", false)):
			return true
	return false


func _off_facing_no_extra() -> bool:
	var label := "off_facing_no_extra"
	if not lib.stage(
		["powder_keg", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail(label, "stage failed")
	var keg: int = _index_of("powder_keg")
	main.hp = 10
	var hp0: int = main.hp
	if await main._powder_keg_extra_attacks(keg):
		return _fail(label, "off-facing Defeat must not extra-Attack")
	if main.hp != hp0:
		return _fail(label, "player HP changed")
	return _pass(label)


func _silence_skips_spin_tick() -> bool:
	var label := "silence_skips_spin_tick"
	if not lib.stage(
		["powder_keg", "golem", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail(label, "stage failed")
	var keg: int = _index_of("powder_keg")
	main._mark_silenced(main.wheel[keg], true)
	var hp0: int = int(main.wheel[keg].get("hp", 0))
	await main._apply_powder_keg_on_spin()
	keg = _index_of("powder_keg")
	if int(main.wheel[keg].get("hp", 0)) != hp0:
		return _fail(label, "Silenced keg must not lose HP on Spin")
	return _pass(label)


func _lethal_attack_fires_once() -> bool:
	var label := "lethal_attack_fires_once"
	if not lib.stage(
		["powder_keg", "golem", "wizard", "golem", "wizard", "golem"],
		"powder_keg",
		["shield"]
	):
		return _fail(label, "stage failed")
	lib.set_face(3, 5)
	main.hp = 10
	main.blk = 0
	var face: int = main.facing_index
	var n_before: Array = _neighbor_hps(face)
	var hp_before: int = main.hp
	## Lethal Attack hit (5 >= 3 HP) still fires Short Fuse once.
	await main._deal_atk(5)
	face = main.facing_index
	if face < 0 or face >= main.wheel.size():
		return _fail(label, "facing lost")
	if int(main.wheel[face].get("hp", 0)) != 0:
		return _fail(label, "keg HP want 0 got %s" % main.wheel[face].get("hp", 0))
	var n_after: Array = _neighbor_hps(face)
	if n_before.size() != n_after.size():
		return _fail(label, "neighbor count changed")
	for i in n_before.size():
		if int(n_after[i]) != int(n_before[i]) - 1:
			return _fail(label, "neighbor %s want %s got %s (one blast)" % [i, int(n_before[i]) - 1, n_after[i]])
	if main.hp != hp_before - 1:
		return _fail(label, "player want %s got %s (one face-hit)" % [hp_before - 1, main.hp])
	return _pass(label)


func _hit_one_self_chains_three() -> bool:
	var label := "hit_one_self_chains_three"
	if not lib.stage(
		["powder_keg", "golem", "wizard", "golem", "wizard", "golem"],
		"powder_keg",
		["shield"]
	):
		return _fail(label, "stage failed")
	lib.set_face(3, 5)
	main.hp = 20
	main.blk = 0
	var face: int = main.facing_index
	var n_before: Array = _neighbor_hps(face)
	var hp_before: int = main.hp
	## Hit for 1 on 3 HP → three Short Fuse blasts (self-chain until dead).
	await main._deal_atk(1)
	face = main.facing_index
	if int(main.wheel[face].get("hp", 0)) != 0:
		return _fail(label, "keg HP want 0 got %s" % main.wheel[face].get("hp", 0))
	var n_after: Array = _neighbor_hps(face)
	for i in n_before.size():
		if int(n_after[i]) != int(n_before[i]) - 3:
			return _fail(label, "neighbor %s want -3 (%s) got %s" % [i, int(n_before[i]) - 3, n_after[i]])
	if main.hp != hp_before - 3:
		return _fail(label, "player want -3 (%s) got %s" % [hp_before - 3, main.hp])
	return _pass(label)


func _neighbor_powder_keg_chains() -> bool:
	var label := "neighbor_powder_keg_chains"
	## Face Powder Keg with another Powder Keg as a Neighbor.
	if not lib.stage(
		["powder_keg", "powder_keg", "wizard", "golem", "wizard", "golem"],
		"powder_keg",
		["shield"]
	):
		return _fail(label, "stage failed")
	lib.set_face(1, 5)
	## Force neighbor keg to 1 HP so one Short Fuse from the face keg kills it and
	## that neighbor's lethal Short Fuse still fires once.
	var face: int = main.facing_index
	var neighbor_keg := -1
	for ni in main._neighbors_of(face):
		if str(main.wheel[ni].get("card_id", "")) == "powder_keg":
			neighbor_keg = ni
			break
	if neighbor_keg < 0:
		return _fail(label, "no neighbor powder keg")
	main.wheel[neighbor_keg]["hp"] = 1
	main.wheel[neighbor_keg]["hp_max"] = 1
	main.hp = 30
	main.blk = 0
	var player_before: int = main.hp
	## Lethal hit on facing keg (1 HP). Facing fires once; that 1 to the neighbor
	## keg (also 1 HP) is lethal and fires the neighbor's Short Fuse once too.
	await main._deal_atk(1)
	if int(main.wheel[face].get("hp", 0)) != 0:
		return _fail(label, "facing keg still alive")
	if int(main.wheel[neighbor_keg].get("hp", 0)) != 0:
		return _fail(label, "neighbor keg still alive")
	## At least 2 face-hits: facing blast + neighbor blast. (Self-chain on the
	## facing keg with 1 HP before the hit is just the one lethal blast.)
	var lost: int = player_before - main.hp
	if lost < 2:
		return _fail(label, "player lost %s want >=2 from chained fuses" % lost)
	return _pass(label)


func _defeat_does_not_trigger() -> bool:
	var label := "defeat_does_not_trigger"
	if not lib.stage(
		["powder_keg", "golem", "wizard", "golem", "wizard", "golem"],
		"powder_keg",
		["da_boot"]
	):
		return _fail(label, "stage failed")
	lib.set_face(2, 5)
	main.hp = 10
	main.blk = 0
	var face: int = main.facing_index
	## Snapshot living neighbor HPs by seat_uid before Defeat.
	var neigh_uid_hp: Dictionary = {}
	for ni in main._neighbors_of(face):
		var uid: int = int(main.wheel[ni].get("seat_uid", -1))
		neigh_uid_hp[uid] = int(main.wheel[ni].get("hp", 0))
	var player_before: int = main.hp
	var boot_uid := -1
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "da_boot":
			boot_uid = int(it.get("uid", -1))
			break
	if boot_uid < 0:
		return _fail(label, "missing da_boot")
	## Instant Defeat via Boot — must NOT Short Fuse.
	await main._use_item(boot_uid)
	if main.hp != player_before:
		return _fail(label, "player HP changed on Defeat (%s → %s)" % [player_before, main.hp])
	for i in main.wheel.size():
		var uid2: int = int(main.wheel[i].get("seat_uid", -1))
		if neigh_uid_hp.has(uid2):
			var want: int = int(neigh_uid_hp[uid2])
			var got: int = int(main.wheel[i].get("hp", 0))
			if got != want:
				return _fail(label, "neighbor seat_uid %s HP %s → %s on Defeat" % [uid2, want, got])
	return _pass(label)


func _silence_disables() -> bool:
	var label := "silence_disables"
	if not lib.stage(
		["powder_keg", "golem", "wizard", "golem", "wizard", "golem"],
		"powder_keg",
		["shield"]
	):
		return _fail(label, "stage failed")
	lib.set_face(3, 5)
	main.hp = 10
	main.blk = 0
	var face: int = main.facing_index
	main._mark_silenced(main.wheel[face], true)
	main._sync_wheel_stats()
	var n_before: Array = _neighbor_hps(face)
	var player_before: int = main.hp
	await main._deal_atk(1)
	face = main.facing_index
	if int(main.wheel[face].get("hp", 0)) != 2:
		return _fail(label, "silenced keg HP want 2 got %s" % main.wheel[face].get("hp", 0))
	var n_after: Array = _neighbor_hps(face)
	for i in n_before.size():
		if int(n_after[i]) != int(n_before[i]):
			return _fail(label, "neighbor damaged while silenced")
	if main.hp != player_before:
		return _fail(label, "player damaged while silenced")
	return _pass(label)


func _player_block_absorbs() -> bool:
	var label := "player_block_absorbs"
	if not lib.stage(
		["powder_keg", "golem", "wizard", "golem", "wizard", "golem"],
		"powder_keg",
		["shield"]
	):
		return _fail(label, "stage failed")
	lib.set_face(3, 5)
	main.hp = 10
	main.blk = 5
	var face: int = main.facing_index
	var player_before: int = main.hp
	var blk_before: int = main.blk
	await main._deal_atk(5)
	## Lethal hit → one Short Fuse face-hit of 1, soaked by Block.
	if main.hp != player_before:
		return _fail(label, "player HP changed (%s → %s); Block should soak" % [player_before, main.hp])
	if main.blk != blk_before - 1:
		return _fail(label, "Block want %s got %s" % [blk_before - 1, main.blk])
	if int(main.wheel[face].get("hp", 0)) != 0:
		return _fail(label, "keg not dead")
	return _pass(label)


func _undo_restores() -> bool:
	var label := "undo_restores"
	if not lib.stage(
		["powder_keg", "golem", "wizard", "golem", "wizard", "golem"],
		"powder_keg",
		["shield"]
	):
		return _fail(label, "stage failed")
	lib.set_face(3, 5)
	main.hp = 12
	main.blk = 0
	var face: int = main.facing_index
	var snap_hp: int = int(main.wheel[face].get("hp", 0))
	var snap_n: Array = _neighbor_hps(face)
	var snap_player: int = main.hp
	main._undo_arm()
	var token_ok: bool = main._undo_live != null and not (main._undo_live as Dictionary).is_empty()
	if not token_ok:
		return _fail(label, "undo not armed")
	await main._deal_atk(1)
	if int(main.wheel[face].get("hp", 0)) != 0:
		return _fail(label, "expected keg dead before undo")
	## Non-lethal start can freeze undo on lethal self-chain; arm around a non-killing path.
	## Re-stage and hit for 0-risk undo: capture after stage, deal 1, undo if not frozen.
	if not lib.stage(
		["powder_keg", "golem", "wizard", "golem", "wizard", "golem"],
		"powder_keg",
		["shield"]
	):
		return _fail(label, "re-stage failed")
	lib.set_face(3, 5)
	main.hp = 12
	main.blk = 2
	face = main.facing_index
	snap_hp = int(main.wheel[face].get("hp", 0))
	snap_n = _neighbor_hps(face)
	snap_player = main.hp
	var snap_blk: int = main.blk
	var snap: Dictionary = main._capture_run()
	await main._deal_atk(1)
	main._restore_run(snap)
	face = main.facing_index
	if int(main.wheel[face].get("hp", 0)) != snap_hp:
		return _fail(label, "keg HP after restore want %s got %s" % [snap_hp, main.wheel[face].get("hp", 0)])
	var n_after: Array = _neighbor_hps(face)
	for i in snap_n.size():
		if int(n_after[i]) != int(snap_n[i]):
			return _fail(label, "neighbor HP not restored")
	if main.hp != snap_player:
		return _fail(label, "player HP not restored")
	if main.blk != snap_blk:
		return _fail(label, "Block not restored")
	return _pass(label)
