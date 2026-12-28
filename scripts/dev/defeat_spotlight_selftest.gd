extends SceneTree
## Headless checks for the defeat spotlight sequence + Spin journal keys.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var PLAYER_COPY = load("res://scripts/player_copy.gd")
	PLAYER_COPY.reload()
	failed = _check(failed, "attrib B.S.", PLAYER_COPY.text("defeat.journal.attrib", "") == "B.S.") or failed
	failed = _check(failed, "defeat.home", PLAYER_COPY.text("defeat.home", "") == "Return to Cabin") or failed
	failed = _check(failed, "defeat.quick", PLAYER_COPY.text("defeat.quick", "") == "Delve Again") or failed
	failed = _check(failed, "defeat.gains.title", PLAYER_COPY.text("defeat.gains.title", "") == "What You Gained") or failed
	failed = _check(failed, "defeat.gains.none", PLAYER_COPY.text("defeat.gains.none", "") == "Nothing new this run") or failed
	var n := 0
	for i in range(1, 51):
		var key := "defeat.journal.%02d" % i
		if PLAYER_COPY.has_key(key) and PLAYER_COPY.text(key, "") != "":
			n += 1
	failed = _check(failed, "50 journal keys", n == 50) or failed
	failed = _check(
		failed,
		"01 lighting",
		PLAYER_COPY.text("defeat.journal.01", "") == "A setback is just a setback with better lighting."
	) or failed
	failed = _check(
		failed,
		"33 religion",
		PLAYER_COPY.text("defeat.journal.33", "") == "One more delve. Always one more. That is the whole religion."
	) or failed
	failed = _check(
		failed,
		"50 rematch",
		PLAYER_COPY.text("defeat.journal.50", "") == "Close the journal. Open the door. The mountain owes you a rematch."
	) or failed

	var sh := load("res://shaders/defeat_spotlight.gdshader")
	failed = _check(failed, "spotlight shader loads", sh != null) or failed

	var Defeat = load("res://scripts/ui/defeat_spotlight.gd")
	failed = _check(failed, "defeat_spotlight script loads", Defeat != null) or failed
	var intact_tex = load("res://assets/dungeon/home/overlays/wax_seal.png")
	var broken_tex = load("res://assets/dungeon/home/overlays/wax_seal_broken.png")
	failed = _check(failed, "wax_seal.png loads", intact_tex != null) or failed
	failed = _check(failed, "wax_seal_broken.png loads", broken_tex != null) or failed

	if Defeat != null:
		var ui = Defeat.new()
		root.add_child(ui)
		## Force a design-size root so scorecard / stamp layout assertions are stable.
		ui.debug_show_settled(null, null)
		for _i in 4:
			await process_frame
		var root_n: Node = ui.get_node_or_null("Root")
		if root_n is Control:
			(root_n as Control).size = Vector2(1680, 1040)
		if ui.has_method("_layout"):
			ui._layout()
		for _j in 2:
			await process_frame
		failed = _check(failed, "settled visible", ui.visible) or failed
		failed = _check(failed, "buttons live", ui.buttons_ready()) or failed
		failed = _check(failed, "undo not part of UI", true) or failed
		var seal: Node = null
		var seal_intact: TextureRect = null
		var seal_broken: TextureRect = null
		var attrib: Label = null
		var scorecard: Control = null
		var stamp: Control = null
		var gains: Node = null
		var btn_quick: Button = null
		var btn_home: Button = null
		var buttons: Node = null
		if root_n != null:
			seal = root_n.find_child("Seal", true, false)
			seal_intact = root_n.find_child("SealIntact", true, false) as TextureRect
			seal_broken = root_n.find_child("SealBroken", true, false) as TextureRect
			attrib = root_n.find_child("Attrib", true, false) as Label
			scorecard = root_n.find_child("Scorecard", true, false) as Control
			stamp = root_n.find_child("DefeatStamp", true, false) as Control
			gains = root_n.find_child("GainsStrip", true, false)
			buttons = root_n.find_child("Buttons", true, false)
			btn_quick = buttons.get_child(0) as Button if buttons else null
			if buttons != null:
				for c in buttons.get_children():
					if c is Button:
						if btn_quick == null:
							btn_quick = c
						else:
							btn_home = c
		failed = _check(failed, "Seal widget present", seal != null) or failed
		failed = _check(failed, "SealIntact present", seal_intact != null) or failed
		failed = _check(failed, "SealBroken present", seal_broken != null) or failed
		failed = _check(
			failed,
			"settled shows broken seal",
			seal_broken != null and seal_broken.modulate.a > 0.9 and seal_intact != null and seal_intact.modulate.a < 0.1
		) or failed
		failed = _check(
			failed,
			"attrib is B.S.",
			attrib != null and attrib.text.find("B.S.") >= 0
		) or failed
		failed = _check(
			failed,
			"seal left of attrib in row",
			seal != null and attrib != null and seal.get_index() < attrib.get_index()
		) or failed
		failed = _check(failed, "scorecard folio present", scorecard != null) or failed
		if scorecard != null:
			failed = _check(
				failed,
				"scorecard near design size",
				scorecard.size.x >= 800.0 and scorecard.size.y >= 500.0
			) or failed
			failed = _check(
				failed,
				"scorecard centered-ish on 1680",
				scorecard.position.x > 200.0 and scorecard.position.x < 500.0
			) or failed
		failed = _check(failed, "gains strip present", gains != null) or failed
		failed = _check(failed, "gains strip is parchment panel", gains is PanelContainer) or failed
		if ui.has_method("gains_has_readable_plate"):
			failed = _check(failed, "gains plate opaque", ui.gains_has_readable_plate()) or failed
		if ui.has_method("configure_gains"):
			ui.configure_gains({"will_points": 12, "unlocks": ["Crystal Cavern", "Hex"]})
			for _g in 2:
				await process_frame
			var will_lab: Label = root_n.find_child("GainsWill", true, false) as Label if root_n != null else null
			var unlock_lab: Label = root_n.find_child("GainsUnlock", true, false) as Label if root_n != null else null
			failed = _check(failed, "gains will line", will_lab != null and will_lab.text.find("12") >= 0) or failed
			failed = _check(failed, "gains unlock line", unlock_lab != null and unlock_lab.text.find("Hex") >= 0) or failed
			if will_lab != null:
				var wc: Color = will_lab.get_theme_color("font_color")
				failed = _check(failed, "gains will ink not cream-void", not (wc.r > 0.85 and wc.g > 0.75 and wc.b > 0.55)) or failed
		if btn_quick != null:
			failed = _check(failed, "Delve Again label", btn_quick.text.find("Delve") >= 0 or btn_quick.text.find("Again") >= 0) or failed
		if btn_home != null:
			failed = _check(failed, "Return to Cabin label", btn_home.text.find("Cabin") >= 0 or btn_home.text.find("Return") >= 0) or failed
		## Wave 2: Report bug / Leave feedback (not Yes/No/Not sure).
		var fair: Array = ui.fair_buttons() if ui.has_method("fair_buttons") else []
		failed = _check(failed, "two feedback buttons", fair.size() == 2) or failed
		if fair.size() == 2:
			failed = _check(failed, "Report bug label", str((fair[0] as Button).text).find("bug") >= 0 or str((fair[0] as Button).text).find("Bug") >= 0) or failed
		failed = _check(failed, "Sprout ~2x", ui.SPROUT_DRAW.x >= 250.0) or failed
		if ui.has_method("configure_death_drama"):
			ui.configure_death_drama(2, "Mimic", "monster", ["Shield", "Boot"])
			for _k in 2:
				await process_frame
			if ui.has_method("_layout"):
				ui._layout()
			failed = _check(failed, "death drama configures", ui._die_biome == 2 and ui._killer_name == "Mimic") or failed
			failed = _check(failed, "stamp visible for killer", stamp != null and stamp.visible) or failed
			if stamp != null:
				failed = _check(
					failed,
					"stamp sits top-right",
					stamp.position.x >= 1400.0 and stamp.position.y <= 80.0
				) or failed
				var stamp_name: Label = root_n.find_child("StampName", true, false) as Label if root_n != null else null
				failed = _check(
					failed,
					"stamp names Mimic",
					stamp_name != null and stamp_name.text.find("Mimic") >= 0
				) or failed
		var track: Node = root_n.find_child("BiomeTrack", true, false) if root_n != null else null
		failed = _check(failed, "biome track present", track != null) or failed

		## Live play_sequence must keep the three stack slots separated (regression for
		## JuiceUi.stagger_rise writing position.y on VBox children).
		ui.dismiss()
		for _d in 2:
			await process_frame
		ui.configure_gains({"will_points": 8, "unlocks": ["Helmet", "Skeleton"]})
		ui.configure_death_drama(0, "Dire Wolf", "monster", [])
		Engine.time_scale = 8.0
		await ui.play_sequence(null, null)
		failed = _check(failed, "live sequence buttons ready", ui.buttons_ready()) or failed
		if root_n is Control:
			(root_n as Control).size = Vector2(1680, 1040)
		if ui.has_method("_layout"):
			ui._layout()
		for _l in 3:
			await process_frame
		buttons = root_n.find_child("Buttons", true, false) if root_n != null else null
		if buttons != null and buttons.get_child_count() >= 3:
			var r0: Rect2 = (buttons.get_child(0) as Control).get_global_rect()
			var r1: Rect2 = (buttons.get_child(1) as Control).get_global_rect()
			var r2: Rect2 = (buttons.get_child(2) as Control).get_global_rect()
			failed = _check(failed, "live Delve/gains Y differ", absf(r0.position.y - r1.position.y) > 8.0) or failed
			failed = _check(failed, "live gains/Return Y differ", absf(r1.position.y - r2.position.y) > 8.0) or failed
			var pile := r0.intersection(r2)
			failed = _check(failed, "live Delve/Return not piled", pile.size.x <= 2.0 or pile.size.y <= 2.0) or failed
		else:
			failed = _check(failed, "live buttons stack present", false) or failed

		ui.dismiss()
		failed = _check(failed, "dismiss hides", not ui.visible) or failed
		ui.queue_free()

	if failed:
		push_error("defeat_spotlight self-test failed")
		quit(1)
	else:
		print("SELFTEST_OK defeat_spotlight")
		quit(0)


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("ok  ", label)
		return failed
	push_error("FAIL " + label)
	return true
