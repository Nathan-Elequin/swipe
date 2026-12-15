extends SceneTree
## The area data files monster ranks under Minion / Elite / Boss. Data written with the
## old words (weak / tough / deadly) is still read, and deals come out exactly the same.
## Run: godot --headless --path . --script res://scripts/dev/rank_words_selftest.gd
## Expect RANK_WORDS_OK.

const SHELL := preload("res://scripts/campaign_shell.gd")

var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("FAIL ", what)


func _old_words(rules: Dictionary) -> Dictionary:
	var out: Dictionary = rules.duplicate(true)
	for b in out.get("biomes", []):
		var mix: Dictionary = b.get("mix", {})
		b["mix"] = {"weak": mix.get("minion", 0), "tough": mix.get("elite", 0), "deadly": mix.get("boss", 0)}
	return out


func _initialize() -> void:
	var text: String = FileAccess.get_file_as_string(SHELL.DATA_PATH)
	for old in ["\"weak\"", "\"tough\"", "\"deadly\""]:
		if text.find(old) >= 0:
			_fail("the area data still says %s" % old)
	var rules: Dictionary = JSON.parse_string(text)
	var old_rules: Dictionary = _old_words(rules)
	var rows: Array = []
	for n in range(1, 6):
		for k in 8:
			rows.append({"id": "m%d_%d" % [n, k], "tier": 1 + (k % 3), "pool": "b%d" % n})
	for n in range(1, 6):
		var id: String = "b%d" % n
		var now: Dictionary = SHELL.mix_for(rules, id)
		var was: Dictionary = SHELL.mix_for(old_rules, id)
		for word in ["minion", "elite", "boss"]:
			if int(now.get(word, -1)) != int(was.get(word, -2)):
				_fail("%s: %s reads %s from the new words and %s from the old" % [id, word, str(now.get(word)), str(was.get(word))])
		if int(now.get("minion", 0)) + int(now.get("elite", 0)) + int(now.get("boss", 0)) <= 0:
			_fail("%s has an empty mix" % id)
		## Old names on the answer still work for anything that has not moved over.
		if int(now.get("deadly", -1)) != int(now.get("boss", -2)):
			_fail("%s: the old word for Boss is not on the answer" % id)
		var a := RandomNumberGenerator.new()
		a.seed = 4242 + n
		var b := RandomNumberGenerator.new()
		b.seed = 4242 + n
		var deal_now: Array = SHELL.compose(rules, a, rows, id, SHELL.empty_mill_seen()).get("ids", [])
		var deal_was: Array = SHELL.compose(old_rules, b, rows, id, SHELL.empty_mill_seen()).get("ids", [])
		if deal_now.is_empty() or deal_now != deal_was:
			_fail("%s: the deal differs between old-word and new-word data" % id)
	if int(SHELL.mix_for(rules, "no_such_area").get("minion", 0)) != 6:
		_fail("the fallback mix is wrong")
	print("RANK_WORDS_OK" if fails.is_empty() else "RANK_WORDS_FAIL %d" % fails.size())
	quit(1 if not fails.is_empty() else 0)
