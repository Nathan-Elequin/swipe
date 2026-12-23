extends SceneTree
## One keyword list (audit D03/D04): cards, Nib, the tutorial and the log read KeywordDefs.WORDS.
## Run: godot --headless --path . --script res://scripts/dev/keyword_one_list_selftest.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _check_list_matches_defs() or failed
	failed = _check_word_lookup() or failed
	failed = _check_painters_share_list() or failed
	failed = _check_new_popups_on_card_text() or failed
	if failed:
		push_error("keyword_one_list self-test failed")
		quit(1)
	else:
		print("SELFTEST_OK keyword_one_list")
		quit(0)


func _check(name: String, ok: bool) -> bool:
	print("CASE %s ok=%s" % [name, ok])
	if not ok:
		push_error("CASE failed: %s" % name)
	return not ok


func _check_list_matches_defs() -> bool:
	var failed := false
	KeywordDefs.reload(true)
	var ids: PackedStringArray = KeywordDefs.ids()
	for id in KeywordDefs.WORDS.keys():
		failed = _check("words_id_known_%s" % id, ids.has(str(id))) or failed
	for id in ids:
		failed = _check("id_has_words_%s" % id, KeywordDefs.WORDS.has(id)) or failed
		## B1-10: Loaded / Marked retired from the player Keywords panel.
		if id != "attack" and id != "block" and id != "loaded" and id != "marked":
			failed = _check("id_has_body_%s" % id, KeywordDefs.player_shows(id)) or failed
		if id == "loaded" or id == "marked":
			failed = _check("retired_hidden_%s" % id, not KeywordDefs.player_shows(id)) or failed
	return failed


func _check_word_lookup() -> bool:
	var failed := false
	var cases := {
		"Draw": "draw",
		"Draw 1": "draw",
		"fully Blocking": "fully_blocking",
		"Fully Block": "fully_blocking",
		"Thorns": "thorns",
		"4 Poison": "poison",
		"Marbles": "marble",
		"Bag": "bag",
		"Transformed": "transform",
		"Lifelink": "lifelink",
		"Overkill": "overkill",
		"Across": "across",
		"Enter": "enter",
		"Bounty": "bounty",
		"Exhaustion": "exhaustion",
		"Defeated": "defeated",
		"Spun": "spin",
		"On Spin": "on_spin",
		"When you Spin me": "spin_me",
		"Spin me": "spin_me",
		"Blockhead": "",
		"Atk": "",
		"phoenix": "phoenix",
	}
	for word in cases.keys():
		failed = _check("lookup_%s" % str(word).replace(" ", "_"), UxStyle.def_id_of(str(word)) == str(cases[word])) or failed
	return failed


func _check_painters_share_list() -> bool:
	## Both painters (cards in main.gd, Nib in UxStyle.paint) build their word list with paint_stems.
	var failed := false
	var stems: PackedStringArray = UxStyle.paint_stems(PackedStringArray(["heal"]))
	for w in KeywordDefs.single_words():
		if not stems.has(w):
			failed = _check("stems_has_%s" % w, false) or failed
	failed = _check("stems_keep_extra", stems.has("heal")) or failed
	var phrases: Array = [["any monster", "#fff"]]
	UxStyle.add_keyword_phrases(phrases, "#E8C36A")
	var have: Array = []
	for p in phrases:
		have.append(str(p[0]))
	failed = _check("phrases_fully_blocking", have.has("fully blocking")) or failed
	failed = _check("phrases_no_dupe_any", have.count("any monster") == 1) or failed
	failed = _check("phrases_long_first", have.find("fully blocking") < have.find("fully block")) or failed
	return failed


func _check_new_popups_on_card_text() -> bool:
	var failed := false
	var orb: Array = UxStyle.collect_kw_ids(UxStyle.paint("Defeat your enemy if you are fully Blocking them, and Gain a Marble equal to their Attack"))
	failed = _check("orb_fully_blocking", orb.has("fully_blocking")) or failed
	failed = _check("orb_marble", orb.has("marble")) or failed
	failed = _check("orb_defeated", orb.has("defeated")) or failed
	var nib: Array = UxStyle.collect_kw_ids(UxStyle.paint("When I Enter, take a Bounty. Exhaustion hurts.", true, "#7a2408", "", false, true))
	failed = _check("nib_enter", nib.has("enter")) or failed
	failed = _check("nib_bounty", nib.has("bounty")) or failed
	failed = _check("nib_exhaustion", nib.has("exhaustion")) or failed
	var sling: Array = UxStyle.collect_kw_ids(UxStyle.paint("Discard any Item in your hand and create a Marble, then Draw 1 Item"))
	failed = _check("sling_draw", sling.has("draw")) or failed
	var ball: Array = UxStyle.collect_kw_ids(UxStyle.paint("Attack 5 repeatedly until Defeating an Enemy. Overkill damage hits you."))
	failed = _check("wrecking_overkill", ball.has("overkill")) or failed
	## Audit D08: the two Spin triggers each get their own pop-up.
	var frog: Array = UxStyle.collect_kw_ids(UxStyle.paint("When you Spin me and when I take Attack damage, you Gain 2 Poison"))
	failed = _check("frog_spin_me", frog.has("spin_me")) or failed
	var plague: Array = UxStyle.collect_kw_ids(UxStyle.paint("On Spin, I give all You and all Monsters 1 Poison."))
	failed = _check("plague_on_spin", plague.has("on_spin")) or failed
	failed = _check("plague_not_spin_me", not plague.has("spin_me")) or failed
	return failed
