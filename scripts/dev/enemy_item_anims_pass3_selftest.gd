extends SceneTree
## Enemy-item animations Pass 3: 20 remaining enemy-targeting items.
## Run:
##   godot --headless --path . --script res://scripts/dev/enemy_item_anims_pass3_selftest.gd
## Expect ENEMY_ITEM_ANIMS_PASS3_OK.

const JUICE_ITEMS := preload("res://scripts/fx/juice_items.gd")

var failed := false
var _prefix: String = "res://assets/audio/"

const PASS3_IDS := [
	"sai", "iron_chain", "bloody_gauntlets", "spiked_shield", "crowbar", "fangs",
	"arrow_head", "shrapnel_crossbow", "shrapnel_longbow", "glass_cannon",
	"big_shard", "medium_shard", "small_shard",
	"tithe_lantern", "padlock",
	"warhorn", "rubber_vest", "blood_pact", "ale_flagon", "grimoire",
]

const EXPECT_CUES := {
	"item.hit.sai_stab": "item_hit_sai_stab",
	"item.hit.sai_stab_heavy": "item_hit_sai_stab_heavy",
	"item.hit.iron_chain": "item_hit_iron_chain",
	"item.fx.iron_chain_latch": "item_fx_iron_chain_latch",
	"item.hit.bloody_wraps": "item_hit_bloody_wraps",
	"item.hit.spiked_shield": "item_hit_spiked_shield",
	"item.hit.crowbar_pry": "item_hit_crowbar_pry",
	"item.hit.fangs_bite": "item_hit_fangs_bite",
	"item.fx.fangs_drain": "item_fx_fangs_drain",
	"item.hit.arrow_head": "item_hit_arrow_head",
	"item.fx.arrow_head_self": "item_fx_arrow_head_self",
	"item.hit.shrapnel_bow": "item_hit_shrapnel_bow",
	"item.hit.glass_big": "item_hit_glass_big",
	"item.hit.glass_med": "item_hit_glass_med",
	"item.hit.glass_small": "item_hit_glass_small",
	"item.fx.tithe_lantern_sweep": "item_fx_tithe_lantern_sweep",
	"item.fx.tithe_lantern_snuff": "item_fx_tithe_lantern_snuff",
	"item.fx.padlock_drop": "item_fx_padlock_drop",
	"item.fx.padlock_snap": "item_fx_padlock_snap",
	"item.fx.warhorn_blast": "item_fx_warhorn_blast",
	"item.fx.blood_pact": "item_fx_blood_pact",
	"item.fx.ale_flagon": "item_fx_ale_flagon",
	"item.fx.grimoire_snap": "item_fx_grimoire_snap",
	"item.fx.grimoire_echo": "item_fx_grimoire_echo",
	"item.use.warhorn": "item_use_warhorn",
	"item.use.rubber_vest": "item_use_rubber_vest",
	"item.use.shrapnel_crossbow": "item_use_shrapnel_crossbow",
	"item.use.shrapnel_longbow": "item_use_shrapnel_longbow",
	"item.use.tithe_lantern": "item_use_tithe_lantern",
	"item.use.glass_cannon": "item_use_glass_cannon",
	"item.use.big_shard": "item_use_big_shard",
	"item.use.medium_shard": "item_use_medium_shard",
	"item.use.small_shard": "item_use_small_shard",
	"item.bounce.rubber_vest": "",
}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_helpers_exist()
	_sfx_map_and_files()
	_source_wiring()
	await _helpers_run_clean()
	print("ENEMY_ITEM_ANIMS_PASS3_FAIL" if failed else "ENEMY_ITEM_ANIMS_PASS3_OK")
	quit(1 if failed else 0)


func _helpers_exist() -> void:
	var expect_methods := [
		"sai_double_stab", "iron_chain_whip", "bloody_wraps_punch", "spiked_shield_bash",
		"crowbar_pry_pass3", "fangs_bite_drain",
		"arrow_head_shot", "shrapnel_bow_shot", "glass_shard_shot",
		"tithe_lantern_sweep", "padlock_deck_snap",
		"warhorn_blast", "rubber_vest_ring", "blood_pact_tether", "ale_flagon_splash",
		"grimoire_echo_blast", "pass3_play", "pass3_ids",
	]
	for m in expect_methods:
		_check("JuiceItems.%s exists" % m, (JUICE_ITEMS as Script).has_method(m))
	var ids: Array = JUICE_ITEMS.pass3_ids()
	_check("pass3_ids count == 20", ids.size() == 20)
	for id in PASS3_IDS:
		_check("pass3_ids has %s" % id, ids.has(id))


func _sfx_map_and_files() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sfx-map.json"))
	_check("sfx-map loads", typeof(raw) == TYPE_DICTIONARY)
	var sfx: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
	_prefix = str(sfx.get("path_prefix", "res://assets/audio/"))
	var cues: Dictionary = sfx.get("cues", {})
	var cards: Dictionary = (sfx.get("lookup", {}) as Dictionary).get("card_id", {})
	for id in EXPECT_CUES.keys():
		_check("cue present %s" % id, cues.has(id))
		if not cues.has(id):
			continue
		var cue: Dictionary = cues[id]
		var stem_expect: String = str(EXPECT_CUES[id])
		if stem_expect == "":
			var ok_synth: bool = str(cue.get("synth", "")) != "" or not (cue.get("files", []) as Array).is_empty()
			_check("cue %s has synth/files" % id, ok_synth)
			continue
		var files: Array = cue.get("files", [])
		_check("cue files %s" % id, not files.is_empty())
		if files.is_empty():
			continue
		var stem: String = str(files[0])
		_check("cue stem %s == %s" % [id, stem_expect], stem == stem_expect)
		var ok: bool = FileAccess.file_exists(_prefix + stem + ".ogg") \
			or FileAccess.file_exists(_prefix + stem + ".wav")
		_check("audio file for %s (%s)" % [id, stem], ok)
	for cid in PASS3_IDS:
		_check("lookup card_id.%s" % cid, cards.has(cid))
		if not cards.has(cid):
			continue
		var row: Dictionary = cards[cid]
		var use_key: String = str(row.get("use", ""))
		if cid == "rubber_vest":
			_check("rubber_vest bounce", str(row.get("bounce", "")) == "item.bounce.rubber_vest")
		_check("lookup %s has use" % cid, use_key.begins_with("item.use."))
		if use_key != "" and cues.has(use_key):
			var uf: Array = (cues[use_key] as Dictionary).get("files", [])
			var us: String = str((cues[use_key] as Dictionary).get("synth", ""))
			_check("use cue resolves %s" % use_key, not uf.is_empty() or us != "")
			if not uf.is_empty():
				var ustem: String = str(uf[0])
				var uok: bool = FileAccess.file_exists(_prefix + ustem + ".ogg") \
					or FileAccess.file_exists(_prefix + ustem + ".wav")
				_check("use audio %s" % use_key, uok)


func _source_wiring() -> void:
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var juice_src := FileAccess.get_file_as_string("res://scripts/fx/juice_items.gd")
	_check("main wires sai_double_stab", main_src.find("sai_double_stab") >= 0)
	_check("main wires iron_chain_whip", main_src.find("iron_chain_whip") >= 0)
	_check("main wires bloody_wraps_punch", main_src.find("bloody_wraps_punch") >= 0)
	_check("main wires spiked_shield_bash", main_src.find("spiked_shield_bash") >= 0)
	_check("main wires crowbar_pry_pass3", main_src.find("crowbar_pry_pass3") >= 0)
	_check("main wires fangs_bite_drain", main_src.find("fangs_bite_drain") >= 0)
	_check("main wires arrow_head_shot", main_src.find("arrow_head_shot") >= 0)
	_check("main wires shrapnel_bow_shot", main_src.find("shrapnel_bow_shot") >= 0)
	_check("main wires glass_shard_shot", main_src.find("glass_shard_shot") >= 0)
	_check("main wires tithe_lantern_sweep", main_src.find("tithe_lantern_sweep") >= 0)
	_check("main wires padlock_deck_snap", main_src.find("padlock_deck_snap") >= 0)
	_check("main wires warhorn_blast", main_src.find("warhorn_blast") >= 0)
	_check("main wires rubber_vest_ring", main_src.find("rubber_vest_ring") >= 0)
	_check("main wires blood_pact_tether", main_src.find("blood_pact_tether") >= 0)
	_check("main wires ale_flagon_splash", main_src.find("ale_flagon_splash") >= 0)
	_check("main wires grimoire_echo_blast", main_src.find("grimoire_echo_blast") >= 0)
	_check("juice never writes Engine.time_scale", juice_src.find("Engine.time_scale =") < 0)
	_check("no player-facing Tier word in juice pass3 block", juice_src.find("Tier") < 0)
	var art_src := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	for stem_id in ["shrapnel_crossbow", "shrapnel_longbow", "glass_cannon", "big_shard", "medium_shard", "small_shard"]:
		_check("ITEM_PROJECTILE has %s" % stem_id, art_src.find('"%s": "arrow_flight"' % stem_id) >= 0)
	## Repot inbox request present.
	_check(
		"repot inbox REQ present",
		FileAccess.file_exists("res://playtest/repot/inbox/REQ-20261226-enemy-item-anims-pass3.md")
	)


func _helpers_run_clean() -> void:
	## Headless path skips tweens; helpers must return without runtime errors.
	var host := Node.new()
	host.name = "Pass3SelftestHost"
	root.add_child(host)
	var at := Vector2(840, 420)
	var hub := Vector2(840, 780)
	for cid in PASS3_IDS:
		var opts := {
			"from": at + Vector2(-100, 20),
			"hub": hub,
			"heavy": cid == "sai",
			"latch": false,
			"defeat": false,
			"missing_frac": 0.6,
			"targets": [at, at + Vector2(40, 0)],
		}
		await JUICE_ITEMS.pass3_play(host, cid, at, null, opts)
	_check("host still valid after pass3_play", is_instance_valid(host))
	## After layout: host is in the tree (assert post-layout).
	_check("host in tree after layout", host.is_inside_tree())
	host.queue_free()


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
