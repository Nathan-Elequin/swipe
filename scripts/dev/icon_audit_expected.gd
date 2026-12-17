extends RefCounted
## Shared expected hotbar face recipes after the icon-audit wire (Dec 2026).
## Keys in each cell match ItemFace._path_for / main._fg id/k values.

const BUDGET := 154.0

## id -> Array of cells {k,t,id} (border/sup unused). Idle / default numbers.
static func recipes() -> Dictionary:
	return {
		"swift_sneaks": [_c("icon", "", "move_rand"), _c("text", "2")],
		"poison_flask": [_c("icon", "", "target_either"), _c("drop", "4")],
		"kiss_of_death": [_c("icon", "", "target_either"), _c("drop", "4"), _c("heart")],
		"shardplate": [_c("icon", "", "when_move_left"), _c("shield", "0")],
		"anchor": [_c("icon", "", "move_rand"), _c("shield", "0")],
		"lucky_nickel": [_c("shield", "2"), _c("icon", "", "random"), _c("shield", "6"), _c("heart", "−2")],
		"signpost": [_c("shield", "7"), _c("icon", "", "target_either"), _c("take_hit")],
		"fangs": [_c("take_hit", "0"), _c("skull"), _c("heart", "?")],
		"spider_egg": [_c("take_hit", "1")],
		"spiked_flail": [_c("icon", "", "when_hurt"), _c("impact", "0")],
		"grief_jar": [_c("icon", "", "when_hurt"), _c("shield", "0")],
		"crossbow": [_c("icon", "", "target_either"), _c("impact", "4")],
		"polymorph": [_c("icon", "", "target_either"), _c("icon", "", "question")],
		"ball_and_chain": [_c("icon", "", "target_either"), _c("icon", "", "flee"), _c("icon", "", "draw")],
		"shuriken": [_c("icon", "", "move_r"), _c("impact", "3")],
		"left_bracer": [_c("shield", "—"), _c("icon", "", "read_atk_left")],
		"bracers": [_c("shield", "—"), _c("icon", "", "read_atk_right")],
		"helmet": [_c("shield", "6"), _c("icon", "", "read_hp_either")],
		"grimoire": [_c("impact", "0"), _c("icon", "", "read_atk_either")],
		"double_buckler": [_c("shield", "—"), _c("icon", "", "read_atk_either")],
		"miasma": [_c("drop", "0"), _c("icon", "", "read_hp_either")],
		"lollipop": [_c("heart", "0"), _c("icon", "", "read_hp_either")],
		"smoke_bomb": [_c("icon", "", "spin"), _c("icon", "", "random"), _c("icon", "", "draw")],
		"marble": [_c("impact", "0"), _c("icon", "", "random"), _c("shield", "0")],
		"toll": [_c("icon", "", "you"), _c("skull", "6")],
		"hex": [_c("skull", "6")],
		"napalm": [_c("icon", "", "target_either"), _c("icon", "", "you"), _c("heart", "=1")],
		"blood_pact": [_c("icon", "", "you"), _c("heart", "−2")],
		"pacemaker": [_c("icon", "2", "when_hurt"), _c("heart", "+1")],
		"breastplate": [_c("shield", "2"), _c("icon", "", "when_hurt"), _c("icon", "", "hand")],
		"sai": [_c("impact", "2"), _c("icon", "", "swap")],
		"spiked_shield": [_c("impact", "3"), _c("icon", "", "swap")],
		"knucklers": [_c("impact", "0"), _c("icon", "", "grow")],
		"lantern": [_c("heart", "1"), _c("icon", "", "grow")],
		"counting_beads": [_c("impact", "1"), _c("icon", "", "swap")],
		"abacus": [_c("shield", "1"), _c("icon", "", "swap")],
		"cleaver": [_c("impact", "4"), _c("icon", "", "you"), _c("heart")],
		## Shark loop-burst (atk_burst_loop) with Attack N — never swing-count text in one pip.
		"wrecking_ball": [_c("impact_loop", "5")],
		"crowbar": [_c("impact", "2"), _c("skull"), _c("icon", "", "draw")],
		"fan_knives": [_c("icon", "", "target_either"), _c("impact", "1")],
		"quiet_bell": [_c("icon", "", "ban")],
		"venom_veins": [_c("icon", "", "when_hurt"), _c("icon", "", "target_either"), _c("drop")],
		"love_potion": [_c("skull"), _c("icon", "", "random"), _c("heart")],
		"healing_potion": [_c("icon", "", "you"), _c("skull"), _c("icon", "", "east"), _c("heart", "3")],
		"arrow_head": [_c("impact", "6"), _c("heart", "−2")],
		"rust": [_c("shield", "2"), _c("heart", "−1")],
		"cursed_scroll": [_c("heart", "6"), _c("icon", "", "bar"), _c("icon", "", "spin"), _c("heart", "−1")],
		## Word cells retired Dec 10 — Across / Move / Eject / Fill → icons only.
		"pocketwatch": [_c("icon", "", "across")],
		"tesla_coil": [_c("skull"), _c("icon", "", "across")],
		"grappling_hook": [_c("icon", "", "move_rand"), _c("icon", "", "draw")],
		"catapult": [_c("icon", "", "eject"), _c("icon", "", "draw")],
		"bag_of_marbles": [_c("icon", "", "fill")],
		"hammock": [_c("heart", "3"), _c("icon", "", "flee")],
		"wastebasket": [_c("icon", "", "hand"), _c("shield", "3")],
	}


## New glyph keys that every wired item should reference somewhere in its row.
static func required_keys() -> Dictionary:
	return {
		"swift_sneaks": ["move_rand"],
		"poison_flask": ["target_either", "drop"],
		"kiss_of_death": ["target_either", "drop"],
		"shardplate": ["when_move_left"],
		"anchor": ["move_rand"],
		"lucky_nickel": ["random"],
		"signpost": ["target_either", "take_hit"],
		"fangs": ["take_hit"],
		"spider_egg": ["take_hit"],
		"spiked_flail": ["when_hurt"],
		"grief_jar": ["when_hurt"],
		"crossbow": ["target_either"],
		"fan_knives": ["target_either"],
		"crowbar": ["draw"],
		"cleaver": ["you"],
		"wrecking_ball": ["impact_loop"],
		"abacus": ["swap"],
		"polymorph": ["target_either"],
		"ball_and_chain": ["target_either", "flee", "draw"],
		"shuriken": ["move_r"],
		"left_bracer": ["read_atk_left"],
		"bracers": ["read_atk_right"],
		"helmet": ["read_hp_either"],
		"grimoire": ["read_atk_either"],
		"smoke_bomb": ["random"],
		"marble": ["random"],
		"toll": ["you"],
		"napalm": ["you", "target_either"],
		"blood_pact": ["you"],
		"pacemaker": ["when_hurt"],
		"breastplate": ["when_hurt", "hand"],
		"sai": ["swap"],
		"spiked_shield": ["swap"],
		"knucklers": ["grow"],
		"lantern": ["grow"],
		"double_buckler": ["read_atk_either"],
		"miasma": ["read_hp_either"],
		"lollipop": ["read_hp_either"],
		"quiet_bell": ["ban"],
		"venom_veins": ["when_hurt", "target_either", "drop"],
		"love_potion": ["random"],
		"healing_potion": ["you"],
		"pocketwatch": ["across"],
		"tesla_coil": ["across"],
		"grappling_hook": ["move_rand", "draw"],
		"catapult": ["eject", "draw"],
		"bag_of_marbles": ["fill"],
	}


static func _c(k: String, t: String = "", icon: String = "") -> Dictionary:
	return {"k": k, "t": t, "tint": "", "border": "", "sup": "", "id": icon}


static func cell_keys(row: Array) -> Array:
	var out: Array = []
	for cell_v in row:
		if typeof(cell_v) != TYPE_DICTIONARY:
			continue
		var g: Dictionary = cell_v
		var k: String = str(g.get("k", ""))
		var id: String = str(g.get("id", ""))
		if k == "icon" or k == "text" or k == "bar":
			if id != "":
				out.append(id)
			elif k == "text":
				out.append("text:" + str(g.get("t", "")))
			else:
				out.append(k)
		else:
			out.append(k if k != "" else id)
	return out
