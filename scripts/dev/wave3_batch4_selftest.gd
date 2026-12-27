extends SceneTree
## Wave 3 Batch 4 (Nathan, 2026-12-26): the Rest Area, checked in the real game.
##  #28 Dungeon Delve Score: two magical jackpot reels; holds until the pot is clicked and
##      the soup bursts, then rolls up one point at a time as gold sparks land on it
##  #29 Spider Queen's wall mount: the shield placard only, no brown box, no title
##  #30 the HP / Moves board fits its icons with an even margin
##  #31 no tally marks on the wall; the HP / Moves board hangs clear of the ladder
##  #32 Grandpa's Will hangs clear of the waiting Bosses, their words and their pictures
##  #33 Bosses not beaten yet stand in reddish threat panels, rule line inside, no trophy mount
##  #34 those Bosses play their idle animation on the wall
##  #35 hovering the Dragon's panel (real mouse motion) shows its ability pop-up, clean and readable
##  and no player-facing "tier" or "ATK" anywhere in the room
## Run: godot --headless --path . --script res://scripts/dev/wave3_batch4_selftest.gd
## Expect: WAVE3_BATCH4_OK
const B4 := preload("res://scripts/dev/wave3_batch4_lib.gd")
const ROOM := preload("res://scripts/cabin/rope_exit.gd")
const POT := preload("res://scripts/cabin/soup_pot.gd")
const PYLON := preload("res://scripts/ui/delve_score_pylon.gd")
const PREVIEW := preload("res://scripts/ui/boss_preview.gd")
const TROPHIES := preload("res://scripts/ui/defeated_boss_trophies.gd")
const STRIP := preload("res://scripts/ui/will_strip.gd")
const DELVE_SCORE := preload("res://scripts/delve_score.gd")
const SOUP_RULES := preload("res://scripts/soup_rules.gd")

const SCREEN := Rect2(0, 0, 1680, 1040)
## Where the board hung before this batch (its frame), to prove it moved down and left.
const OLD_VITALS_FRAME := Rect2(372, 176, 412, 136)

var b4
var main
var rx
var fails: Array = []
var passed: int = 0
var counts: Dictionary = {}
var _landed: int = 0
var _ticks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	b4 = B4.new()
	if not await b4.boot(self):
		print("FAIL main did not boot")
		print("WAVE3_BATCH4_FAIL")
		quit(1)
		return
	main = b4.main
	var err: String = await b4.stage_rest()
	_check("the Rest Area opens after a cleared dungeon", err == "", err)
	if err == "":
		rx = main.rope_exit
		for step in [
			["mount", _check_mount], ["tracker", _check_tracker], ["will", _check_will],
			["threats", _check_threats], ["idle", _check_idle], ["hover", _check_hover],
			["words", _check_words], ["jackpot", _check_jackpot], ["words after", _check_words],
		]:
			print("== ", step[0])
			await (step[1] as Callable).call()
	b4.cleanup()
	if fails.is_empty():
		var bits: PackedStringArray = []
		for k in counts:
			bits.append("%s=%s" % [k, str(counts[k])])
		print("WAVE3_BATCH4_OK checks=%d %s" % [passed, " ".join(bits)])
	else:
		print("WAVE3_BATCH4_FAIL %d of %d: %s" % [fails.size(), passed + fails.size(), " | ".join(fails)])
	var code: int = 0 if fails.is_empty() else 1
	## Skips the known slow crash on quit.
	OS.kill(OS.get_process_id()) if code == 0 else quit(code)


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
	else:
		fails.append(label + ("" if detail == "" else " (" + detail + ")"))
		print("  FAIL ", label, " ", detail)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _until(test: Callable, frames: int = 3000) -> bool:
	for i in frames:
		if test.call():
			return true
		await process_frame
	return false


func _rect(c: Control) -> Rect2:
	return c.get_global_rect()


## Every node under `host` (itself included).
func _all(host: Node) -> Array:
	var out: Array = [host]
	for c in host.get_children():
		out.append_array(_all(c))
	return out


## --- #29 ---
func _check_mount() -> void:
	var wall = rx.get("_defeated_trophies")
	_check("the trophy wall shows the beaten Boss", wall != null and wall.visible and wall.mount_ids_left_to_right() == ["spider_queen"],
		str(wall.mount_ids_left_to_right()) if wall != null else "missing")
	if wall == null:
		return
	var mount: Control = wall.get_node_or_null("Trophy_spider_queen") as Control
	_check("Spider Queen has a mount", mount != null)
	if mount == null:
		return
	var placard: TextureRect = mount.get_node_or_null("ShieldPlacard") as TextureRect
	_check("the mount is her shield placard", placard != null and placard.texture != null
		and placard.texture.resource_path.ends_with("boss_trophy_mount_spider_queen.png"),
		placard.texture.resource_path if placard != null and placard.texture != null else "none")
	var boxes := 0
	var titles := 0
	for n in _all(mount):
		if n is Panel or n is PanelContainer or n is ColorRect or n is NinePatchRect:
			boxes += 1
		if n is Label or n is RichTextLabel:
			titles += 1
	_check("no brown box behind the placard", boxes == 0 and mount.get_node_or_null("Shield") == null, "boxes=%d" % boxes)
	_check("no title under the placard", titles == 0 and mount.get_node_or_null("Nameplate") == null, "labels=%d" % titles)
	_check("the mount holds the placard and nothing else", mount.get_child_count() == 1, "children=%d" % mount.get_child_count())
	_check("the placard fills the mount, whole", placard != null and _rect(mount).encloses(_rect(placard)) and _rect(placard).size == TROPHIES.SLOT)
	## A Boss with no carved art still gets a shield, never a box.
	var probe = TROPHIES.new()
	root.add_child(probe)
	probe.show_trophies([{"id": "lich", "name": "Lich", "line": "", "tex": null}])
	await _wait(2)
	var plain: Control = probe.get_node_or_null("Trophy_lich") as Control
	var plain_ok: bool = plain != null and plain.get_node_or_null("ShieldPlacard") != null and plain.get_node_or_null("Nameplate") == null
	_check("a Boss without carved art hangs on the blank shield, no box", plain_ok)
	probe.queue_free()
	## Hover still names her: the game's monster pop-up.
	await b4.mouse(_rect(mount).get_center() + Vector2(6, 6))
	await b4.mouse(_rect(mount).get_center())
	await _wait(6)
	_check("hovering the mount names the Boss", main.fly_tip.visible and str(main.fly_tip.last_shown.get("id", "")) == "spider_queen",
		str(main.fly_tip.last_shown.get("id", "")))
	await b4.mouse(Vector2(840, 1000))
	await _wait(4)
	counts["mounts"] = wall.mount_count()


## --- #30, #31 ---
func _check_tracker() -> void:
	var soup = rx.soup
	## Tally marks: off, whatever the save says.
	main.home_cabin.lifetime_dungeons_cleared = 23
	rx.set_tally_debug(12)
	rx._refresh_tallies()
	await _wait(2)
	var tally: Control = rx.get("_tally_host")
	var marks := 0
	for c in tally.get_children():
		if (c as CanvasItem).visible:
			marks += 1
	_check("tally marks stay off the wall", ROOM.TALLY_ON == false and not tally.is_visible_in_tree() and marks == 0, "marks=%d" % marks)
	rx.set_tally_debug(-1)
	counts["tally_marks"] = marks
	## The board, clear of the ladder.
	var frame: Rect2 = soup.vitals_frame()
	_check("the HP / Moves board is up", soup._vitals.is_visible_in_tree() and frame.size.x > 100.0)
	_check("zero overlap with the ladder", not frame.intersects(ROOM.LADDER_PLATE) and not frame.intersects(ROOM.LADDER_HIT),
		"frame %s" % str(frame))
	var gap: float = ROOM.LADDER_HIT.position.x - frame.end.x
	_check("it hangs well clear of the ladder (gap %.0f)" % gap, gap >= 24.0)
	_check("it moved down and left", frame.end.x < OLD_VITALS_FRAME.end.x - 40.0 and frame.position.y > OLD_VITALS_FRAME.position.y + 24.0
		and frame.position.x < OLD_VITALS_FRAME.position.x, str(frame))
	_check("it uses the wall the tally marks had", frame.intersects(Rect2(ROOM.TALLY_ORIGIN, ROOM.TALLY_SIZE)))
	var others := {
		"the trophy wall": _rect(rx.get("_defeated_trophies")),
		"the Dungeon Delve Score": _rect(rx.get("_delve_pylon")),
		"the pot's sign": ROOM.SOUP_SIGN,
		"the pot's count": POT.COUNT_PLATE,
		"the compass rail": _rect(rx.get("_chain")),
	}
	for what in others:
		_check("the board does not touch " + what, not frame.intersects(others[what]), "%s vs %s" % [str(frame), str(others[what])])
	_check("the board is on screen", SCREEN.encloses(frame))
	## Every icon inside the frame's paper, with a margin.
	var paper: Rect2 = frame.grow(-12.0)
	var icons: Array = soup.vitals_icons()
	var out_of: Array = []
	for c in icons:
		if not paper.encloses(_rect(c)):
			out_of.append("%s %s" % [c.name, str(_rect(c))])
	_check("every heart, boot, bowl and Reroll sits inside the board", out_of.is_empty() and icons.size() >= 8, "paper %s: %s" % [str(paper), ", ".join(out_of)])
	## Even margins: what is drawn is centred in the paper, to within a few pixels.
	var ink := Rect2()
	for c in icons:
		ink = _rect(c) if ink.size == Vector2.ZERO else ink.merge(_rect(c))
	var left: float = ink.position.x - frame.position.x
	var right: float = frame.end.x - ink.end.x
	var top: float = ink.position.y - frame.position.y
	var bottom: float = frame.end.y - ink.end.y
	_check("the margins are even left and right (%.0f / %.0f)" % [left, right], absf(left - right) <= 16.0 and left >= 14.0 and right >= 14.0)
	_check("the margins are even top and bottom (%.0f / %.0f)" % [top, bottom], absf(top - bottom) <= 16.0 and top >= 14.0 and bottom >= 14.0)
	## More HP and Moves still fit: a full board.
	soup.set_vitals(6, 6, 6, 4)
	soup.set_rerolls(3)
	await _wait(2)
	out_of = []
	for c in soup.vitals_icons():
		if not paper.encloses(_rect(c)):
			out_of.append(str(c.name))
	_check("a full board (6 HP, 6 Moves, Rerolls) still fits", out_of.is_empty(), ", ".join(out_of))
	soup.set_vitals(6, 6, 9, 4)
	await _wait(2)
	out_of = []
	for c in soup.vitals_icons():
		if not paper.encloses(_rect(c)):
			out_of.append(str(c.name))
	_check("nine Moves (one boot and a count) still fits", out_of.is_empty(), ", ".join(out_of))
	main._refresh()
	await _wait(3)
	counts["tracker_icons"] = icons.size()
	counts["ladder_gap"] = int(gap)


## --- #32 ---
func _check_will() -> void:
	var strip = main.will_strip
	_check("Grandpa's Will hangs in the Rest Area", strip != null and strip.visible and strip.dock() == "rest")
	if strip == null:
		return
	await _until(func() -> bool: return strip.position.distance_to(STRIP.docks()["rest"]) < 0.5, 300)
	var box := Rect2(strip.global_position, strip.size)
	_check("it is all on screen", SCREEN.encloses(box), str(box))
	var bosses = rx.soup._bosses
	_check("the Boss list is showing", bosses.is_visible_in_tree() and bosses.shown_rows.size() == 2)
	var list := Rect2(bosses.global_position, bosses._panel.size)
	_check("it does not touch the Boss list", not box.intersects(list), "%s vs %s" % [str(box), str(list)])
	for id in B4.WAITING:
		var row: Control = bosses.find_child("BossRow_%s" % id, true, false) as Control
		if row == null:
			_check("%s has a row" % id, false)
			continue
		for part in ["Face", "BossName", "BossLine"]:
			var node: Control = row.find_child(part, true, false) as Control
			_check("the Will does not cover %s's %s" % [id, part], node != null and not box.intersects(_rect(node)))
		_check("the Will does not cover %s's panel" % id, not box.intersects(_rect(row)))
	_check("it does not hang on the ladder", not box.intersects(ROOM.LADDER_HIT), str(box))
	_check("it does not touch the area sign", not box.intersects(ROOM.BIOME_SIGN))
	_check("the Boss list stays on screen", SCREEN.encloses(list), str(list))
	counts["will_gap"] = int(list.position.x - box.end.x)


## --- #33 ---
func _check_threats() -> void:
	var bosses = rx.soup._bosses
	var ids: Array = []
	for r in bosses.shown_rows:
		ids.append(str(r.get("id", "")))
	_check("Amalgam and the Dragon wait below", ids == B4.WAITING, str(ids))
	_check("the list ends above the area sign", bosses.global_position.y + bosses.stack_height() <= ROOM.BIOME_SIGN.position.y + 0.5,
		"bottom %.0f" % (bosses.global_position.y + bosses.stack_height()))
	var panels := 0
	for id in B4.WAITING:
		var row: Control = bosses.find_child("BossRow_%s" % id, true, false) as Control
		if row == null:
			_check("%s has a threat panel" % id, false)
			continue
		var sb: StyleBox = row.get_theme_stylebox("panel")
		var red: bool = false
		if sb is StyleBoxFlat:
			var c: Color = (sb as StyleBoxFlat).bg_color
			var e: Color = (sb as StyleBoxFlat).border_color
			red = c.a > 0.9 and c.r > 0.2 and c.r > c.g * 2.5 and c.r > c.b * 2.5 and e.r > e.g * 2.0 and e.r > 0.6
		_check("%s stands in a reddish threat panel" % id, row is PanelContainer and red)
		if red:
			panels += 1
		## Not a trophy: no shield, no carved mount art.
		var mounted := row.find_child("Shield", true, false) != null
		for n in _all(row):
			if n is TextureRect and (n as TextureRect).texture != null and (n as TextureRect).texture.resource_path.contains("trophy_mount"):
				mounted = true
		_check("%s is not on a trophy mount" % id, not mounted)
		var inside: Rect2 = _rect(row).grow(-3.0)
		var name_l: Control = row.find_child("BossName", true, false) as Control
		var line_l: Control = row.find_child("BossLine", true, false) as Control
		var face: Control = row.find_child("Face", true, false) as Control
		_check("%s's name is inside the panel" % id, name_l != null and inside.encloses(_rect(name_l)))
		_check("%s's rule line is inside the panel" % id, line_l != null and inside.encloses(_rect(line_l)),
			"%s in %s" % [str(_rect(line_l)) if line_l != null else "-", str(inside)])
		_check("%s's picture is inside the panel" % id, face != null and inside.encloses(_rect(face)))
		var want: String = str(main._monster_brief(id).get("line", ""))
		var shown_line := ""
		var px := 0
		var text_h := 0.0
		if line_l != null:
			for n in _all(line_l):
				if n is Label:
					shown_line = (n as Label).text
					px = (n as Label).get_theme_font_size("font_size")
					text_h = float((n as Label).get_line_count() * (n as Label).get_line_height())
		_check("%s's panel carries its ability" % id, want != "" and shown_line == want, "'%s'" % shown_line)
		_check("%s's ability is readable (%d px) and whole" % [id, px], px >= PREVIEW.LINE_PX_MIN and line_l != null and text_h <= line_l.size.y + 2.0,
			"text %.0f in %.0f" % [text_h, line_l.size.y if line_l != null else 0.0])
	_check("the Dragon's panel says its Attack ignores Block",
		str(main._monster_brief("dragon").get("line", "")).contains("ignores Block"))
	## The beaten Boss is a trophy, not a threat.
	_check("the beaten Spider Queen is not in the threat list", not ids.has("spider_queen"))
	counts["threat_panels"] = panels
	## Three Bosses (Shadow Abyss) still fit above the sign, all inside their panels.
	var probe = PREVIEW.new()
	root.add_child(probe)
	var three: Array = []
	for id in ["amalgam", "dragon", "goblin_queen"]:
		three.append(main._monster_brief(id))
	probe.show_bosses("Shadow Abyss", three, 2)
	await _wait(3)
	_check("three Bosses and a 'more' line still fit (%.0f)" % probe.stack_height(), probe.stack_height() <= PREVIEW.MAX_STACK_H + 0.5)
	var spill := 0
	for id in ["amalgam", "dragon", "goblin_queen"]:
		var row: Control = probe.find_child("BossRow_%s" % id, true, false) as Control
		var line_l: Control = row.find_child("BossLine", true, false) as Control if row != null else null
		if row == null or line_l == null or not _rect(row).encloses(_rect(line_l)):
			spill += 1
	_check("with three Bosses every rule line is still inside its panel", spill == 0, "spill=%d" % spill)
	probe.queue_free()


## --- #34 ---
func _check_idle() -> void:
	var bosses = rx.soup._bosses
	var seen := {}
	var tex_seen := {}
	for id in B4.WAITING:
		seen[id] = {}
		tex_seen[id] = {}
		_check("%s has an idle animation (%d frames)" % [id, bosses.idle_frame_count(id)], bosses.idle_frame_count(id) >= 2)
	var steps0: int = int(bosses.idle_steps)
	## About two seconds of game time.
	var t := 0.0
	while t < 2.2:
		await process_frame
		t += root.get_process_delta_time()
		for id in B4.WAITING:
			seen[id][bosses.idle_frame_of(id)] = true
			var row: Control = bosses.find_child("BossRow_%s" % id, true, false) as Control
			var face: TextureRect = row.find_child("Face", true, false) as TextureRect if row != null else null
			if face != null and face.texture != null:
				tex_seen[id][face.texture.resource_path] = true
	for id in B4.WAITING:
		_check("%s is animating on the wall (%d frames seen)" % [id, (seen[id] as Dictionary).size()],
			(seen[id] as Dictionary).size() >= 2 and (tex_seen[id] as Dictionary).size() >= 2)
		var all_idle := true
		for path in tex_seen[id]:
			if not str(path).contains("_wheel_idle_f"):
				all_idle = false
		_check("%s plays its own wheel idle strip" % id, all_idle, str((tex_seen[id] as Dictionary).keys()))
	counts["idle_steps"] = int(bosses.idle_steps) - steps0


## --- #35 ---
func _check_hover() -> void:
	var bosses = rx.soup._bosses
	var tip = main.fly_tip
	await b4.mouse(Vector2(840, 1000))
	await _wait(4)
	_check("no pop-up before the hover", not tip.visible)
	var hovers := 0
	## The Dragon three ways (panel, picture, words), then Amalgam: real mouse motion each time.
	for spot in [["dragon", ""], ["dragon", "Face"], ["dragon", "BossLine"], ["amalgam", ""]]:
		var id: String = spot[0]
		var row: Control = bosses.find_child("BossRow_%s" % id, true, false) as Control
		if row == null:
			_check("%s has a row to hover" % id, false)
			continue
		var target: Control = row if spot[1] == "" else row.find_child(spot[1], true, false) as Control
		var at: Vector2 = _rect(target).get_center()
		var what: String = "%s's %s" % [id, "panel" if spot[1] == "" else spot[1]]
		await b4.mouse(at + Vector2(-5, 3))
		await b4.mouse(at)
		await _wait(8)
		var shown: Dictionary = tip.last_shown
		_check("hovering %s shows the pop-up" % what, tip.visible and str(shown.get("id", "")) == id, "visible=%s id=%s" % [str(tip.visible), str(shown.get("id", ""))])
		if not tip.visible:
			continue
		hovers += 1
		## The row under the mouse is the one still on the wall (not rebuilt under it).
		_check("%s's panel is still there under the mouse" % id, is_instance_valid(row) and row.is_inside_tree())
		var want: String = str(main._monster_brief(id).get("line", ""))
		var words: String = _text_of(tip)
		_check("the pop-up for %s carries its ability" % what, str(shown.get("body", "")).contains(want) or words.contains(want), words)
		var box := Rect2(tip.global_position, tip.size * tip.scale)
		_check("the pop-up for %s is on screen" % what, SCREEN.grow(-4.0).encloses(box), str(box))
		_check("the pop-up for %s does not cover the Boss" % what, not box.intersects(_rect(row)), "%s vs %s" % [str(box), str(_rect(row))])
		_check("the pop-up for %s is the game's monster card" % what, tip.find_child("RestMountCol", true, false) != null and str(shown.get("kind", "")) == "monster")
		## Clean: a dark card, light words, name and rank, nothing cut off.
		var sb: StyleBox = tip.get_theme_stylebox("panel")
		var dark: bool = sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.get_luminance() < 0.2 and (sb as StyleBoxFlat).bg_color.a > 0.9
		_check("the pop-up for %s is a dark card with light words" % what, dark)
		var light := true
		var cut := 0
		for n in _all(tip):
			if n is Label and (n as Label).is_visible_in_tree() and (n as Label).text.strip_edges() != "":
				var col: Color = (n as Label).get_theme_color("font_color")
				if col.get_luminance() < 0.5:
					light = false
				if not box.grow(2.0).encloses(_rect(n as Label)):
					cut += 1
		_check("every word in the pop-up for %s can be read" % what, light and cut == 0, "cut=%d" % cut)
		_check("the pop-up for %s says Boss, never a banned word" % what, words.contains("Boss") and not _banned(words), words)
		## The name in full, the numbers as numbers.
		var name_l: Label = tip.find_child("InspectName", true, false) as Label
		var full: String = str(main._monster_brief(id).get("name", ""))
		var need: float = name_l.get_theme_font("font").get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, name_l.get_theme_font_size("font_size")).x if name_l != null else 0.0
		_check("the pop-up for %s names it in full" % what, name_l != null and name_l.text == full and name_l.size.x + 1.0 >= need,
			"%.0f of %.0f" % [name_l.size.x if name_l != null else 0.0, need])
		_check("the pop-up for %s shows HP and Attack as plain numbers" % what, not words.contains("base") and not words.contains("{"), words)
	## Moving away closes it.
	await b4.mouse(Vector2(840, 1000))
	await _wait(8)
	_check("moving away closes the pop-up", not tip.visible)
	## Reliable: ten passes over the Dragon, in and out.
	var dragon: Control = bosses.find_child("BossRow_dragon", true, false) as Control
	var hits := 0
	for i in 10:
		if not is_instance_valid(dragon):
			dragon = bosses.find_child("BossRow_dragon", true, false) as Control
		await b4.mouse(_rect(dragon).get_center() + Vector2(float(i * 9 - 40), float(i % 3) * 6.0 - 6.0))
		await _wait(4)
		if tip.visible and str(tip.last_shown.get("id", "")) == "dragon":
			hits += 1
		## A redraw of the room in between must not lose the next hover.
		if i % 3 == 0:
			main._refresh()
		await b4.mouse(Vector2(840, 1000))
		await _wait(4)
	_check("the Dragon's hover works every time (%d of 10)" % hits, hits == 10)
	counts["hovers"] = hovers + hits


## --- #28 ---
func _check_jackpot() -> void:
	var pylon = rx.get("_delve_pylon")
	var soup = rx.soup
	_check("the score has two reels", pylon.drum_count() == 2 and PYLON.DIGIT_COUNT == 2, "reels=%d" % pylon.drum_count())
	_check("a fresh outing shows 00", pylon.digits() == [0, 0] and pylon.shown_number() == 0)
	_check("the score stands on its post, on screen", SCREEN.encloses(_rect(pylon)) and pylon.housing_visible())
	## An earlier cook this outing: shown at once when the room is drawn, no roll.
	DELVE_SCORE.add_cook(main._outing, 7)
	main._refresh()
	await _wait(4)
	_check("an earlier dungeon's points are simply there (07)", pylon.digits() == [0, 7] and int(pylon.roll_ticks) == 0, str(pylon.digits()))
	var before: int = pylon.shown_number()
	var pips: int = SOUP_RULES.total(main._soup_hand())
	var want: int = before + pips
	_check("the hand is worth points (%d)" % pips, pips > 0 and want <= PYLON.SHOWN_MAX)
	pylon.ticked.connect(func(_n: int) -> void: _ticks += 1)
	pylon.landed.connect(func(_n: int) -> void: _landed += 1)
	## Waiting changes nothing.
	await _wait(40)
	_check("nothing moves before the pot is clicked", pylon.shown_number() == before and not pylon.is_rolling() and int(soup.explosions) == 0 and int(soup.score_motes) == 0)
	## A real click on the pot.
	_check("the pot is waiting to be clicked", main.soup_waiting())
	await b4.click(_rect(soup._pot_hit).get_center())
	await _wait(2)
	_check("the click starts the cook", bool(main._soup_cooking))
	_check("the click bursts the soup", int(soup.explosions) == 1, "explosions=%d" % int(soup.explosions))
	_check("the game has banked the points", DELVE_SCORE.of(main._outing) == want and pylon.score() == want, "%d / %d" % [DELVE_SCORE.of(main._outing), pylon.score()])
	_check("the reels still hold the old number", pylon.shown_number() == before and pylon.is_armed() and pylon.digits() == [0, 7])
	## While the haul flies in and the pot boils, the reels hold; redraws do not sneak it in.
	var held := true
	var frames := 0
	while int(soup.score_motes) == 0 and frames < 4000:
		if frames % 15 == 0:
			main._sync_soup_room()
		if pylon.shown_number() != before:
			held = false
		frames += 1
		await process_frame
	_check("the reels hold until the soup bursts", held and frames > 5, "frames=%d" % frames)
	_check("the burst sends sparks from the soup to the score", int(soup.score_motes) >= 1, "sparks=%d" % int(soup.score_motes))
	var live := 0
	for c in soup._fx.get_children():
		if str(c.name).begins_with("ScoreMote") or str(c.name).contains("ScoreMote"):
			live += 1
	_check("the sparks are in the air", live >= 1, "live=%d" % live)
	_check("no points before a spark lands", pylon.shown_number() == before)
	## They land: the reels roll up one point at a time.
	var steps := {}
	var seen_roll := false
	for i in 4000:
		steps[pylon.shown_number()] = true
		if pylon.is_rolling():
			seen_roll = true
		if pylon.shown_number() == want and not pylon.is_rolling() and not pylon.is_armed():
			break
		if soup.get("_picked") == null and soup._draft != null and soup._draft.visible and pylon.shown_number() == want:
			break
		await process_frame
	_check("the reels roll", seen_roll)
	_check("they land on the full score (%d)" % want, pylon.shown_number() == want and pylon.score() == want, "shown %d" % pylon.shown_number())
	_check("every point is rolled, one at a time (%d ticks)" % int(pylon.roll_ticks), int(pylon.roll_ticks) == pips)
	_check("the roll passes through numbers in between", steps.size() >= 3, "seen=%d" % steps.size())
	_check("the reels show two digits", pylon.digits() == [int(want / 10.0), want % 10] and pylon.digits().size() == 2, str(pylon.digits()))
	await _wait(10)
	_check("the roll ticks and lands once", _ticks >= 1 and _landed == 1, "ticks=%d landed=%d" % [_ticks, _landed])
	_check("a redraw after the roll changes nothing", pylon.shown_number() == want)
	main._sync_soup_room()
	await _wait(3)
	_check("the room and the score agree", rx.delve_score() == DELVE_SCORE.of(main._outing) and pylon.shown_number() == want)
	counts["score"] = want
	counts["roll_ticks"] = int(pylon.roll_ticks)
	counts["sparks"] = int(soup.score_motes)
	counts["explosions"] = int(soup.explosions)
	## Two digits is all there ever is: a big number stops at 99 on the reels.
	var probe = PYLON.new()
	root.add_child(probe)
	await _wait(2)
	probe.set_score(123, false)
	_check("the reels never show more than two digits", probe.digits() == [9, 9] and probe.score() == 123, str(probe.digits()))
	probe.set_score(23, false)
	probe.arm(31)
	probe.set_score(31, false)
	_check("an armed score ignores the room's redraw", probe.shown_number() == 23 and probe.owed() == 8)
	probe.feed(3)
	await _until(func() -> bool: return not probe.is_rolling(), 600)
	_check("a spark worth 3 rolls 3", probe.shown_number() == 26)
	probe.feed(99)
	await _until(func() -> bool: return not probe.is_rolling(), 600)
	_check("sparks never roll past the true score", probe.shown_number() == 31)
	probe.arm(40)
	probe.settle(true)
	_check("leaving mid-show snaps to the true score", probe.shown_number() == 40 and not probe.is_armed())
	probe.queue_free()


## --- words ---
func _text_of(host: Node) -> String:
	var bits: PackedStringArray = []
	for n in _all(host):
		if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
			continue
		if n is Label:
			bits.append((n as Label).text)
		elif n is RichTextLabel:
			bits.append((n as RichTextLabel).get_parsed_text())
		elif n is Button:
			bits.append((n as Button).text)
	return " ".join(bits)


func _banned(words: String) -> bool:
	var rx_tier := RegEx.new()
	rx_tier.compile("(?i)\\btiers?\\b")
	var rx_atk := RegEx.new()
	rx_atk.compile("\\bATK\\b")
	return rx_tier.search(words) != null or rx_atk.search(words) != null


func _check_words() -> void:
	var words: String = _text_of(rx)
	if main.fly_tip != null:
		words += " " + _text_of(main.fly_tip)
	if main.will_strip != null:
		words += " " + str(main.will_strip.get("_progress")) + " " + str(main.will_strip.get("_next_line"))
	var hits := 0
	var rx_tier := RegEx.new()
	rx_tier.compile("(?i)\\btiers?\\b")
	hits += rx_tier.search_all(words).size()
	var rx_atk := RegEx.new()
	rx_atk.compile("\\bATK\\b")
	var atk: int = rx_atk.search_all(words).size()
	_check("no 'tier' in the Rest Area's words", hits == 0, "hits=%d" % hits)
	_check("no 'ATK' in the Rest Area's words", atk == 0, "hits=%d" % atk)
	_check("the room has words to read", words.contains("Dungeon Delve Score") and words.contains("Dragon"))
	counts["tier_strings"] = hits
