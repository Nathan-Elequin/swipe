extends Object
## Title board + goal ticker: % of each biome cabinet filled by returned uniques.
## 100% is the campaign cabinet quota (5 unique banked items for that pool).


const WILL := preload("res://scripts/will_rules.gd")
const MODEL := preload("res://scripts/cabin/trophy_board_model.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")

const SLUGS: Array[String] = [
	"verdant",
	"crystal",
	"ashen",
	"cinder",
	"shadow",
]

const SLUG_FULL := {
	"verdant": "verdant_hollow",
	"crystal": "crystal_cavern",
	"ashen": "ashen_crypt",
	"cinder": "cinder_forge",
	"shadow": "shadow_abyss",
}

const SLUG_POOL := {
	"verdant": "b1",
	"crystal": "b2",
	"ashen": "b3",
	"cinder": "b4",
	"shadow": "b5",
}

## CampaignShell instance from main — `.state` stays live even when replaced.
static var _shell = null
static var _items: Dictionary = {}


static func bind_shell(shell, items_by_id: Dictionary = {}) -> void:
	_shell = shell
	_items = items_by_id


static func snapshot() -> Dictionary:
	if _shell != null:
		var rules: Dictionary = _shell.rules if typeof(_shell.rules) == TYPE_DICTIONARY else {}
		var state: Dictionary = _shell.state if typeof(_shell.state) == TYPE_DICTIONARY else {}
		return snapshot_from(rules, state, _items)
	var rules2: Dictionary = SHELL.read_json(SHELL.DATA_PATH)
	var state2: Dictionary = SHELL.read_json(SHELL.SAVE_PATH)
	if not state2.is_empty():
		SHELL.normalize_with_rules(rules2, state2)
	return snapshot_from(rules2, state2, {})


static func snapshot_from(
	rules: Dictionary,
	state: Dictionary,
	items_by_id: Dictionary = {}
) -> Dictionary:
	if rules.is_empty():
		rules = SHELL.read_json(SHELL.DATA_PATH)
	var quota: int = SHELL.quota_of(rules)
	var biomes: Array = SHELL.biomes_of(rules)
	var run: Dictionary = state.get("run", {}) if typeof(state.get("run", {})) == TYPE_DICTIONARY else {}
	var run_i: int = int(run.get("biome_index", -1))
	var run_on: bool = bool(run.get("active", false))
	var endless: bool = bool(run.get("endless", false))
	var out := {}
	for i in range(SLUGS.size()):
		var slug: String = SLUGS[i]
		var pool: String = str(SLUG_POOL.get(slug, "b%d" % (i + 1)))
		if i < biomes.size() and typeof(biomes[i]) == TYPE_DICTIONARY:
			var bid := str((biomes[i] as Dictionary).get("id", ""))
			if bid != "":
				pool = bid
		var filled: int = SHELL.cabinet_count(state, pool, items_by_id, rules)
		if WILL.is_on(rules) and not items_by_id.is_empty():
			## No quota with Grandpa's Will: how much of the area's set is home.
			quota = maxi(1, MODEL.board_ids(rules, items_by_id, pool).size())
		var pct: int = 0
		if quota > 0:
			pct = clampi(int(round(100.0 * float(filled) / float(quota))), 0, 100)
		var startable: bool = SHELL.is_biome_startable(rules, state, i)
		var visited: bool = run_on and (endless or run_i >= i)
		var state_name := &"gray"
		if filled >= quota:
			state_name = &"cleared"
		elif startable or visited or filled > 0:
			state_name = &"entered"
		out[slug] = {"state": state_name, "pct": pct, "filled": filled, "quota": quota}
	return out


## Is Grandpa's Will switched on? For screens that hold no rules of their own.
static func will_on() -> bool:
	return WILL.is_on(SHELL.read_json(SHELL.DATA_PATH))


static func full_slug(slug: String) -> String:
	return str(SLUG_FULL.get(slug, slug))
