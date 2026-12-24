extends SceneTree
## The defeat screen's recap: the last five HP changes in plain words, the killing one
## last, the right thing blamed, and Wave 2 Report bug / Leave feedback buttons.
## Run: godot --headless --path . --script res://scripts/dev/defeat_recap_selftest.gd
## Expect DEFEAT_RECAP_OK.

const RECAP := preload("res://scripts/defeat_recap.gd")
const REPORT := preload("res://scripts/defeat_report.gd")
const COPY := preload("res://scripts/player_copy.gd")

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	COPY.reload()
	_sentences()
	_killers()
	_window_and_undo()
	_headline()
	await _screen()
	print("DEFEAT_RECAP_FAIL" if failed else "DEFEAT_RECAP_OK")
	quit(1 if failed else 0)


func _sentences() -> void:
	var r = RECAP.new()
	r.note_loss(RECAP.by_monster("Mimic", 5, 0, false), 5, 1)
	_check("a plain hit", _same(r.lines(), ["Mimic hit you for 5. 1 HP."]))
	r.clear()
	r.note_loss(RECAP.by_monster("Dragon", 6, 4, true), 6, 0)
	_check("a hit that ignores Block says so", r.lines()[0] == "Dragon hit you for 6. Block did nothing.")
	r.clear()
	r.note_loss(RECAP.by_monster("Ogre", 5, 3, false), 2, 4)
	_check("a partly blocked hit gives both numbers", r.lines()[0] == "Ogre hit for 5. 2 got past Block.")
	r.clear()
	r.note_loss(RECAP.by_monster("Needleback"), 2, 3, 2, 0)
	_check("a hit with details filled in later", r.lines()[0] == "Needleback hit you for 2. 3 HP.")
	r.clear()
	r.note_loss(RECAP.by_poison(), 2, 3)
	_check("Poison", r.lines()[0] == "Your Poison took 2. 3 HP.")
	r.clear()
	r.note_loss(RECAP.by_item("Arrow Head"), 2, 4)
	_check("an item's own cost", r.lines()[0] == "Arrow Head cost you 2. 4 HP.")
	r.clear()
	r.note_loss(RECAP.by_link("Wraith"), 3, 2)
	_check("a monster that moves your HP", r.lines()[0] == "Wraith dragged you down to 2 HP.")
	r.clear()
	r.note_heal("Potion", 3, 5)
	r.note_heal("", 1, 6)
	_check("heals, named and not", _same(r.lines(), ["Potion healed 3. 5 HP.", "You healed 1. 6 HP."]))
	r.clear()
	r.note_loss({}, 1, 2)
	r.note_loss(RECAP.by_item(""), 1, 1)
	_check("nobody to name: plain loss", _same(r.lines(), ["You lost 1. 2 HP.", "You lost 1. 1 HP."]))
	r.clear()
	r.note_loss(RECAP.by_poison(), 0, 3)
	r.note_heal("Potion", 0, 3)
	_check("nothing changed, nothing kept", r.facts.is_empty())


func _killers() -> void:
	var r = RECAP.new()
	r.note_loss(RECAP.by_monster("Mimic", 5, 0, false), 5, 1)
	_check("alive: no killer", r.killer().is_empty() and not r.ends_on_killer() and r.blame() == "")
	r.note_loss(RECAP.by_poison(), 2, 0)
	_check("Poison is the killer", str(r.killer().get("kind", "")) == "poison" and r.ends_on_killer())
	_check("killing line is last, with its number, no HP left", _same(r.lines(), ["Mimic hit you for 5. 1 HP.", "Your Poison took 2."]))
	_check("Poison is blamed", r.blame() == "Poison")
	var p: Dictionary = r.fair_props("no", "Crystal Cavern", 3, "Mimic")
	_check("the fair answer carries cause, amount, area, dungeon", p == {"answer": "no", "cause": "Poison", "cause_kind": "poison", "amount": 2, "area": "Crystal Cavern", "dungeon": 3})

	r.clear()
	r.note_loss(RECAP.by_item("Arrow Head"), 2, 0)
	_check("an item is blamed as your own", r.blame() == "Your own Arrow Head" and r.lines()[0] == "Arrow Head cost you 2.")
	r.clear()
	r.note_loss(RECAP.by_curse("Toll"), 4, 0)
	_check("a curse is blamed", r.blame() == "The Toll curse" and r.lines()[0] == "Toll ran out and took 4.")
	r.clear()
	r.note_loss(RECAP.by_monster("Huntsman", 3, 0, false), 3, 0)
	_check("the monster that shot is blamed", r.blame() == "Huntsman" and r.lines()[0] == "Huntsman hit you for 3.")
	r.clear()
	r.note_loss(RECAP.by_link("Wraith"), 2, 0)
	_check("a link kill", r.blame() == "Wraith" and r.lines()[0] == "Wraith dragged you down to 0 HP.")
	r.clear()
	r.note_loss({}, 2, 0)
	_check("unknown killer: no blame, old wording stands", r.blame() == "" and not r.knows_killer() and r.lines()[0] == "You lost your last 2.")
	_check("unknown killer falls back to the faced monster in the answer", r.fair_props("yes", "A", 1, "Ogre").get("cause") == "Ogre" and r.fair_props("yes", "A", 1, "Ogre").get("cause_kind") == "unknown")
	r.note_heal("Potion", 3, 3)
	_check("saved by a heal: no killer", r.killer().is_empty())
	_check("no facts: the answer still sends", RECAP.new().fair_props("unsure", "A", 2, "Imp") == {"answer": "unsure", "cause": "Imp", "cause_kind": "unknown", "amount": 0, "area": "A", "dungeon": 2})


func _window_and_undo() -> void:
	var r = RECAP.new()
	for i in 12:
		r.note_loss(RECAP.by_monster("Imp %d" % i, 1, 0, false), 1, 12 - i)
	_check("keeps only the last few", r.facts.size() == RECAP.KEEP)
	var l: Array[String] = r.lines()
	_check("shows five, oldest first", l.size() == 5 and l[0].begins_with("Imp 7 ") and l[4].begins_with("Imp 11 "))
	var saved: Array = r.snapshot()
	r.note_loss(RECAP.by_poison(), 3, 0)
	r.restore(saved)
	_check("Undo takes the last fact back", r.killer().is_empty() and r.lines() == l)
	r.restore(null)
	_check("a save without the list loads empty", r.facts.is_empty() and r.lines().is_empty())
	for line in l:
		_check("under about ten words: " + line, line.split(" ", false).size() <= 10)
	for f in [RECAP.by_monster("A", 5, 3, true), RECAP.by_monster("A", 5, 3, false), RECAP.by_monster("A"), RECAP.by_link("A"), RECAP.by_item("A"), RECAP.by_curse("A"), RECAP.by_poison(), {}]:
		for hp_after in [0, 2]:
			var one = RECAP.new()
			one.note_loss(f, 2, hp_after)
			var t: String = one.lines()[0] if not one.lines().is_empty() else ""
			_check("a sentence for %s at %d HP" % [str(f.get("kind", "other")), hp_after], t != "" and t.find("{") < 0 and t.split(" ", false).size() <= 10)


func _headline() -> void:
	var base := {"monster": "Ogre", "area": "Crystal Cavern", "dungeon": 3, "items": []}
	var old: Array[String] = REPORT.lines(base)
	_check("no blame: the faced monster, as before", old[0].find("Ogre") >= 0)
	var blamed: Dictionary = base.duplicate()
	blamed["blame"] = "Poison"
	var now: Array[String] = REPORT.lines(blamed)
	_check("Poison got you, not the monster", now[0].begins_with("Poison got you") and now[0].find("Ogre") < 0 and now[0].find("Crystal Cavern") >= 0)
	_check("the other lines are kept", now.size() == old.size() and now[1] == old[1])


func _screen() -> void:
	var Defeat = load("res://scripts/ui/defeat_spotlight.gd")
	var ui = Defeat.new()
	root.add_child(ui)
	var got: Array = []
	var wanted: Array = []
	ui.fair_answered.connect(func(a: String) -> void: got.append(a))
	if ui.has_signal("feedback_wanted"):
		ui.feedback_wanted.connect(func(k: String) -> void: wanted.append(k))
	ui.configure_recap(["Mimic hit you for 5. 1 HP.", "Your Poison took 2."], true)
	ui.configure_death_drama(1, "Poison", "poison", [])
	ui.debug_show_settled(null, null)
	for _i in 4:
		await process_frame
	var root_n: Control = ui.get_node_or_null("Root") as Control
	if root_n != null:
		root_n.size = Vector2(1680, 1040)
	if ui.has_method("_layout"):
		ui._layout()
	for _j in 2:
		await process_frame
	_check("the screen shows the lines in order", _same(ui.recap_texts(), ["Mimic hit you for 5. 1 HP.", "Your Poison took 2."]))
	var labs: Array = ui._recap_list.get_children()
	_check("the killing line is larger", labs.size() == 2 and (labs[1] as Label).get_theme_font_size("font_size") > (labs[0] as Label).get_theme_font_size("font_size"))
	var btns: Array = ui.fair_buttons()
	_check("two feedback buttons", btns.size() == 2)
	var ok_keys := true
	for b in btns:
		ok_keys = ok_keys and not (b as Button).disabled and (b as Button).mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND and (b as Button).text != ""
	_check("the answers are live buttons the key scanner can letter", ok_keys)
	_check("no Was that fair ask", ui._fair_ask == null or not ui._fair_ask.visible or ui._fair_ask.text == "")
	## Option C scorecard layout: folio + top-right stamp + seal+B.S. at the foot.
	var scorecard: Control = root_n.find_child("Scorecard", true, false) as Control if root_n != null else null
	var stamp: Control = root_n.find_child("DefeatStamp", true, false) as Control if root_n != null else null
	var attrib_row: Control = root_n.find_child("AttribRow", true, false) as Control if root_n != null else null
	_check("scorecard folio on screen", scorecard != null and scorecard.visible and scorecard.modulate.a > 0.9)
	_check("stamp top-right for last hit", stamp != null and stamp.visible and stamp.position.x >= 1400.0)
	_check("B.S. signature row under scorecard body", attrib_row != null and attrib_row.get_parent() != null and str(attrib_row.get_parent().name) == "ScoreCol")
	## stamp_label / stamp_kind helpers
	var r = RECAP.new()
	r.note_loss(RECAP.by_monster("Mimic", 5, 0, false), 5, 0)
	_check("stamp_label is the short killer name", r.stamp_label() == "Mimic" and r.stamp_kind() == "monster")
	r.clear()
	r.note_loss(RECAP.by_poison(), 2, 0)
	_check("stamp_label for Poison", r.stamp_label() == "Poison" and r.stamp_kind() == "poison")
	if btns.size() == 2:
		(btns[0] as Button).pressed.emit()
		(btns[1] as Button).pressed.emit()
	_check("one tap sends one answer", _same(got, ["bug"]))
	_check("feedback_wanted fires once", _same(wanted, ["bug"]))
	_check("buttons hide after one tap", not ui._fair_row.visible)
	ui.dismiss()
	_check("leaving clears the recap", ui.recap_texts().is_empty())
	ui.configure_recap([], false)
	ui.debug_show_settled(null, null)
	for _k in 2:
		await process_frame
	_check("no lines: feedback buttons still shown", not ui._recap_title.visible and ui._fair_row.visible and ui.fair_buttons().size() == 2)
	ui.dismiss()
	ui.queue_free()


func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if str(a[i]) != str(b[i]):
			return false
	return true


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
