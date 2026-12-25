extends RefCounted
class_name LogWords
## The fight log in plain words.
##
## The game writes short developer lines ("enemy ATK 5 HP 6", "gain Crossbow", "BLK 0").
## The log panel shows players this rewrite instead: short sentences whose words live in
## data/player-copy.json under `log.*`. The raw line is still kept for the session record.
##
## Pure: no nodes. `plain(kind, msg)` returns the sentence, or "" when the line is only
## bookkeeping a player has no use for (the panel then skips the row).

const PLAYER_COPY := preload("res://scripts/player_copy.gd")

## Marks a line players never need. The copy row holds this exact text.
const HIDE := "-"

## [kind ("*" = any), pattern, copy key]. First match wins. Patterns run on the
## normalised line: single spaces, "->" for every arrow, "-" for every minus sign.
const RULES := [
	## Your Block, HP and the enemy's numbers.
	["var", "^BLK (\\d+)$", "log.block_now"],
	["var", "^enemy ATK (-?\\d+) HP (-?\\d+)$", "log.enemy_stats"],
	["var", "^HP (-?\\d+)$", "log.hp_now"],
	["var", "^no HP loss$", "log.no_hp_loss"],
	["var", "^no ATK dmg$", "log.no_attack_damage"],
	["var", "^defeated (\\d+)$", "log.defeated_count"],
	["var", "^items this combat (\\d+)$", "log.items_this_fight"],
	["var", "^dungeons ended (\\d+)$", "log.dungeons_ended"],
	["var", "^buckets reset$", "log.hidden"],
	["var", "^soup turned (.+) into (.+)$", "log.soup_turned"],
	["var", "^(.+) BLK (\\d+)(?: \\(.+\\))?$", "log.item_block"],
	["var", "^Toll (\\d+)$", "log.toll_now"],
	["var", "^Hex (\\d+)$", "log.hex_now"],
	["var", "^Rust wave \\+(\\d+)$", "log.rust_wave"],
	## Hits you take and heals.
	["hp", "^(?:take|poke) 0$", "log.take_none"],
	["hp", "^(?:take|poke) -(\\d+) now (-?\\d+)$", "log.take_hit"],
	["hp", "^poison -(\\d+) now (-?\\d+)$", "log.poison_hurts"],
	["hp", "^bleed -(\\d+) now (-?\\d+)$", "log.bleed_hurts"],
	["hp", "^heal \\+(\\d+) now (-?\\d+)$", "log.heal_you"],
	["hp", "^heal \\+(\\d+) -> (.+) HP (-?\\d+)$", "log.heal_monster"],
	["hp", "^Toll set HP to 0$", "log.toll_zero"],
	## Your Block going up.
	["blk", "^\\+(\\d+) -> (-?\\d+)$", "log.block_gain"],
	## Your hits.
	["atk", "^(-?\\d+) -> enemy HP (.+)$", "log.hit_enemy"],
	["atk", "^0 -> no target$", "log.hit_nothing"],
	["atk", "^0 -> (.+) immune$", "log.hit_immune"],
	["atk", "^(-?\\d+) -> (.+) HP (-?\\d+)$", "log.hit_named"],
	["atk", "^0 -> (.+)$", "log.hit_zero_named"],
	["atk", "^facing ATK -(\\d+) -> (-?\\d+)$", "log.enemy_attack_down"],
	["atk", "^facing ATK 0$", "log.enemy_attack_zero"],
	## What the fight did.
	["on_resolve", "^defeat$", "log.defeat"],
	["on_resolve", "^undying$", "log.undying"],
	["on_resolve", "^flee$", "log.flee"],
	["on_resolve", "^skip swing$", "log.skip_swing"],
	["on_resolve", "^hit (\\d+) ATK (-?\\d+) \\(ignores BLK\\)$", "log.monster_hit_pierce"],
	["on_resolve", "^hit (\\d+) ATK (-?\\d+) - BLK$", "log.monster_hit"],
	["on_resolve", "^poison -(\\d+) now (-?\\d+)$", "log.your_poison_down"],
	["on_resolve", "^poison (\\d+) all$", "log.poison_all"],
	["on_resolve", "^bag$", "log.hidden"],
	["on_resolve", "^bag opens$", "log.bag_opens"],
	["on_resolve", "^Draw 1$", "log.draw_one"],
	## Using items.
	["on_item_use", "^cannot$", "log.cannot"],
	["on_item_use", "^(.+) - cannot$", "log.cannot_named"],
	["on_item_use", "^(.+) - waiting$", "log.waiting_named"],
	["on_item_use", "^(.+) - choose$", "log.choose_named"],
	["on_item_use", "^(.+) - pick items$", "log.pick_items_named"],
	["on_item_use", "^cancel$", "log.cancel"],
	["on_item_use", "^poison (\\d+)$", "log.your_poison_now"],
	["on_item_use", "^(?:petrified|frozen)$", "log.frozen"],
	["on_item_use", "^pick (.+)$", "log.pick"],
	## Drafting and the wheel.
	["on_draft", "^gain (\\d+) Marbles$", "log.gain_marbles"],
	["on_draft", "^gain (.+) \\(Mark .+\\)$", "log.gain"],
	["on_draft", "^gain (.+)$", "log.gain"],
	["on_draft", "^enter$", "log.draft_done"],
	["on_draft", "^Dungeon (\\d+)$", "log.dungeon_start"],
	["on_draft", "^copy (.+)$", "log.copy"],
	["on_draft", "^pool empty$", "log.pool_empty"],
	["on_draft", "^revealed (.+)$", "log.revealed"],
	["on_draft", "^relic (.+)$", "log.relic"],
	["on_draft", "^no tier \\d+ items in the unlocked pool, offering any tier$", "log.hidden"],
	["on_draft", "^Marble 0$", "log.hidden"],
	["on_draft", "^Marble (\\d+) (.+)$", "log.marble_made"],
	["on_bribe", "^cut (.+)$", "log.cut"],
	["on_bribe", "^skip (.+)$", "log.skip"],
	["on_bribe", "^pass (.+)$", "log.pass"],
	## Losing items.
	["discard", "^soup (.+)$", "log.into_soup"],
	["discard", "^(.+) - hand full$", "log.hand_full"],
	## Endings.
	["end", "^dead$", "log.end_dead"],
	["end", "^cleared$", "log.end_cleared"],
	["end", "^dungeon (\\d+)$", "log.end_dungeon"],
	["end", "^leave$", "log.end_leave"],
	["end", "^push_block_home$", "log.hidden"],
	["end", "^drop (\\d+) tokens$", "log.end_drop_tokens"],
	## Spin lines that are only short notes.
	["on_spin", "^(?:petrify|freeze|blizzard|hydra petrify|hydra freeze) none$", "log.nothing_happens"],
	["on_spin", "^waiting for the next Spin$", "log.waiting_spin"],
]

## Whole words a player never reads, and what they read instead.
const WORDS := {
	"ATK": "Attack",
	"BLK": "Block",
	"dmg": "damage",
}

static var _compiled: Array = []


## The plain sentence for one log line. "" means skip the row.
static func plain(kind: String, msg: String) -> String:
	var line: String = normalise(msg)
	if line == "":
		return ""
	if line.find("[color") >= 0 or line.find("[b]") >= 0:
		return fix_words(line)
	_compile()
	for r in _compiled:
		var want: String = str(r[0])
		if want != "*" and want != kind:
			continue
		var rx: RegEx = r[1]
		var m: RegExMatch = rx.search(line)
		if m == null:
			continue
		var key: String = str(r[2])
		if not PLAYER_COPY.has_key(key):
			break
		var vars := {}
		for g in range(1, m.get_group_count() + 1):
			vars[str(g)] = m.get_string(g).strip_edges()
		var out: String = PLAYER_COPY.fill(key, vars, "")
		if out.strip_edges() == HIDE:
			return ""
		if out.strip_edges() != "":
			return out
		break
	return tidy(fix_words(line))


## One space between words, one arrow, one kind of minus sign.
static func normalise(msg: String) -> String:
	var t: String = msg.strip_edges()
	t = t.replace("→", "->").replace("−", "-").replace("–", "-").replace("—", "-")
	while t.find("  ") >= 0:
		t = t.replace("  ", " ")
	return t


## Swap shorthand words (ATK, BLK, dmg) for whole words.
static func fix_words(t: String) -> String:
	for w in WORDS.keys():
		t = _replace_word(t, str(w), str(WORDS[w]))
	return t


## First letter up, arrows read as "to".
static func tidy(t: String) -> String:
	t = t.replace(" -> ", " to ").replace("->", " to ")
	if t.length() > 0:
		t = t.substr(0, 1).to_upper() + t.substr(1)
	return t


static func _replace_word(src: String, needle: String, repl: String) -> String:
	var rx := RegEx.new()
	if rx.compile("\\b" + needle + "\\b") != OK:
		return src
	return rx.sub(src, repl, true)


static func _compile() -> void:
	if not _compiled.is_empty():
		return
	for r in RULES:
		var rx := RegEx.new()
		if rx.compile(str(r[1])) != OK:
			push_warning("LogWords: bad pattern %s" % str(r[1]))
			continue
		_compiled.append([str(r[0]), rx, str(r[2])])
