extends RefCounted
## Ability families (audit C05 + C11, 2026-12-20): the ONE table that says how a monster's
## ability looks and sounds. Same kind of effect, same look: one colour (the cut-in's
## impact flash), one wheel medallion, one movement (the cut-in portrait) and one sound
## (under the card's own sound, which still plays first). Builds on the colour groups of
## audit C12 (heal, poison, stone, fire, flee); its gold "your hand" group is split into
## give / take / change, and its red "everything else" into strike / grow / shield / move.
##
## Pure data and maths: no nodes, no files. Read by `scripts/ability_slash.gd` (flash,
## movement, sound) and `scripts/boss_wheel.gd` (medallion). Checked by
## `scripts/dev/ability_families_selftest.gd`: every live monster has a family here, and no
## two families share an icon.
##
## Mixed abilities go by what happens when you Spin the monster, since that is when the
## cut-in plays most.

## icon: `res://assets/ui/wheel/medallion_<icon>.png` (28px round medallions).
## sound: a cue id in `data/sfx-map.json`, played SOUND_DB_OFFSET under the card's own cue.
## motion: a pose curve in `motion_pose`.
const FAMILIES := {
	"strike": {"label": "Extra hits", "color": Color("8b1e1e"), "icon": "swords", "motion": "lunge", "sound": "mon.lunge"},
	"grow": {"label": "Attack or HP changes", "color": Color("f0a0b0"), "icon": "trending", "motion": "swell", "sound": "mon.vampire_grow"},
	"heal": {"label": "Heals", "color": Color("8dcb8d"), "icon": "heart", "motion": "rise", "sound": "heal.gain"},
	"poison": {"label": "Poison", "color": Color("7ecf6a"), "icon": "droplet", "motion": "wobble", "sound": "status.poison"},
	"stone": {"label": "Freezes items", "color": Color("7ec8e8"), "icon": "mountain", "motion": "thud", "sound": "status.freeze"},
	"fire": {"label": "Fire", "color": Color("ff7a28"), "icon": "fire", "motion": "flicker", "sound": "item.use.napalm"},
	"flee": {"label": "Runs away", "color": Color("a8c8e8"), "icon": "footprints", "motion": "dash", "sound": "mon.commander_flee"},
	"give": {"label": "Gives you an item", "color": Color("e8c36a"), "icon": "layers", "motion": "drop", "sound": "hand.gain"},
	"take": {"label": "Takes an item", "color": Color("e05ab4"), "icon": "palm", "motion": "snatch", "sound": "cabin.gear_take"},
	"change": {"label": "Changes an item", "color": Color("b48cff"), "icon": "wand", "motion": "flip", "sound": "chaos.transform"},
	"silence": {"label": "Silences", "color": Color("8a8f99"), "icon": "ban", "motion": "shrink", "sound": "status.silence"},
	"shield": {"label": "Guards itself", "color": Color("4a7fd0"), "icon": "shield", "motion": "brace", "sound": "blk.gain"},
	"move": {"label": "Moves you", "color": Color("4fd0c0"), "icon": "rotate", "motion": "swing", "sound": "board.whoosh"},
	"plain": {"label": "No ability", "color": Color("c4a574"), "icon": "hammer", "motion": "none", "sound": ""},
}

## Unknown ids (a new card before it is sorted) look like an extra hit.
const DEFAULT_FAMILY := "strike"
## The family sound sits this far under its cue's own volume, so the card's sound leads.
const SOUND_DB_OFFSET := -5.0

## Every live monster (data/runtime.json), plus ones that only appear mid-run or are held.
const MONSTER_FAMILY := {
	# strike: hits you more often or from somewhere new
	"goblin_queen": "strike", "hornet_swarm": "strike", "needleback": "strike",
	"harpy": "strike", "kobold_trapper": "strike", "cloud_of_daggers": "strike",
	"hydra": "strike", "shambling_mound": "strike", "shark": "strike",
	"huntsman": "strike", "collector": "strike", "bear_trap": "strike",
	"powder_keg": "strike",
	"bookworm": "strike",
	# grow: its Attack or HP goes up, down, or copies something
	"shadow_puppet": "grow", "skeleton": "grow", "living_armor": "grow", "ogre": "grow", "ohhhhhgr": "grow",
	"vampire": "grow", "berserker": "grow", "dire_wolf": "grow", "bandit": "grow",
	"slime_boss": "grow", "wraith": "grow", "spider_queen": "grow", "wick": "grow",
	"anvil": "grow", "bushido": "grow", "death_bell": "grow", "amalgam": "grow",
	"minotaur": "grow", "snitch": "grow", "brainiac": "grow", "pincushion": "grow", "snowball": "grow", "loner": "grow",
	"wallflower": "grow",
	"fairweather": "grow",
	# heal: something gains HP
	"cleric": "heal", "martyr": "heal", "fairy": "heal", "druid": "heal",
	"damsel_in_distress": "heal", "leech_league": "heal", "clockwork_knight": "heal",
	"barkeep": "heal", "pacemaker": "heal", "admirer": "heal",
	# poison: Poison is handed out
	"plague_doctor": "poison", "poison_frog": "poison", "fungal_colony": "poison",
	"glass_asp": "poison", "scorpion": "poison", "speed_demon": "poison",
	# stone family = Freeze (icy cyan; sound status.freeze). Id kept for mid-fight snapshots.
	"gargoyle": "stone", "basilisk": "stone", "junkie": "stone", "ice_queen": "stone", "oligarch": "stone",
	"crystal_warden": "stone",
	# fire: the fire creatures
	"dragon": "fire", "phoenix": "fire",
	# flee: a monster leaves the face of the wheel, or sends you off it
	"triclops": "flee", "mouse": "flee", "commander": "flee", "hired_hand": "flee",
	"sandbag": "flee", "scaredcrow": "flee", "cowardly_king": "flee", "phoenix_egg": "flee",
	# give: an item lands in your hand
	"mimic": "give", "gelatinous_cube": "give", "cultist": "give", "bounty_hunter": "give",
	"juggernaut": "give", "lurker": "give", "rust_bucket": "give",
	# take: an item leaves your hand
	"beggar": "take", "almighty_worm": "take",
	# change: an item in your hand becomes something else
	"merchant": "change", "magicat": "change", "zombie": "change",
	# shield: changes how hits land on it
	"goblin": "shield", "lich": "shield", "hollow": "shield", "bodyguard": "shield",
	"prism": "shield", "eel": "shield", "blood_diamond": "shield", "brick": "shield",
	"oddjob": "shield",
	# move: moves you or the wheel
	"imp": "move", "quicksand_crab": "move", "phantom": "move", "three_seeker": "move",
	"magneton": "move",
	# plain: the first lesson's monsters, no ability
	"wizard": "plain", "golem": "plain",
}

const MOTIONS := ["none", "lunge", "swell", "rise", "wobble", "thud", "flicker", "dash", "drop", "snatch", "flip", "shrink", "brace", "swing"]


static func has_family(id: String) -> bool:
	return MONSTER_FAMILY.has(id)


static func family_of(id: String) -> String:
	return str(MONSTER_FAMILY.get(id, DEFAULT_FAMILY))


static func info(id: String) -> Dictionary:
	return FAMILIES.get(family_of(id), FAMILIES[DEFAULT_FAMILY])


static func color_of(id: String) -> Color:
	return info(id).get("color", Color("8b1e1e"))


static func icon_of(id: String) -> String:
	return str(info(id).get("icon", ""))


static func motion_of(id: String) -> String:
	return str(info(id).get("motion", "none"))


static func sound_of(id: String) -> String:
	return str(info(id).get("sound", ""))


static func icon_path(icon: String) -> String:
	return "res://assets/ui/wheel/medallion_%s.png" % icon


## Every family icon, once each (the wheel loads these).
static func all_icons() -> Array[String]:
	var out: Array[String] = []
	for fam in FAMILIES.keys():
		var icon: String = str(FAMILIES[fam].get("icon", ""))
		if icon != "" and not out.has(icon):
			out.append(icon)
	return out


## Pose of a family movement at t in [0, 1], relative to where the portrait rests.
## offset: screen pixels (facing is +1 for a portrait facing right, -1 for left),
## scale: whole-size multiplier, squash_x: extra width multiplier, rot: radians.
## Starts and ends at rest so nothing is left out of place.
static func motion_pose(motion: String, t: float, facing: float = 1.0) -> Dictionary:
	var p := {"offset": Vector2.ZERO, "scale": 1.0, "squash_x": 1.0, "rot": 0.0}
	t = clampf(t, 0.0, 1.0)
	var bump: float = sin(t * PI) ## 0 -> 1 -> 0
	match motion:
		"lunge": ## jabs forward fast, eases back
			var k: float = (t / 0.3) if t < 0.3 else (1.0 - (t - 0.3) / 0.7)
			p["offset"] = Vector2(36.0 * facing, 10.0) * ease(clampf(k, 0.0, 1.0), 0.5)
		"swell": ## puffs up
			p["scale"] = 1.0 + 0.18 * bump
		"rise": ## floats up, like a breath of health
			p["offset"] = Vector2(0.0, -22.0 * bump)
		"wobble": ## queasy sway
			p["rot"] = 0.14 * sin(t * TAU * 2.0) * (1.0 - t)
		"thud": ## drops and sets hard, like stone
			var d: float = (t / 0.2) if t < 0.2 else (1.0 - (t - 0.2) / 0.8)
			p["offset"] = Vector2(0.0, 12.0 * clampf(d, 0.0, 1.0))
		"flicker": ## flame lick: tall and thin, twice
			var f: float = absf(sin(t * TAU * 2.0)) * (1.0 - t * 0.5)
			p["squash_x"] = 1.0 - 0.08 * f
			p["scale"] = 1.0 + 0.06 * f
		"dash": ## darts off sideways and comes back
			p["offset"] = Vector2(-90.0 * facing * bump, 0.0)
		"drop": ## drops something down to your hand
			p["offset"] = Vector2(0.0, 20.0 * bump)
		"snatch": ## grabs down quickly, yanks back up past rest
			var s: float = sin(t * TAU) * (1.0 - t * 0.4)
			p["offset"] = Vector2(0.0, 26.0 * s)
		"flip": ## turns like a card
			p["squash_x"] = absf(cos(t * PI))
		"shrink": ## hushed, smaller
			p["scale"] = 1.0 - 0.14 * bump
		"brace": ## tucks in behind a guard, with a shiver
			p["scale"] = 1.0 - 0.08 * bump
			p["offset"] = Vector2(3.0 * sin(t * TAU * 4.0) * bump, 0.0)
		"swing": ## swings round, like the wheel turning
			p["rot"] = 0.35 * sin(t * TAU) * (1.0 - t * 0.5)
		_:
			pass
	return p
