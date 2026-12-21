extends SceneTree
## The fight log in plain words: the shorthand lines turn into short sentences, and no
## player-facing line keeps ATK or BLK.
## Run: godot --headless --path . --script res://scripts/dev/log_words_selftest.gd
## Expect LOG_WORDS_OK.

const W := preload("res://scripts/ui/log_words.gd")

var failed := false


func _init() -> void:
	_same("enemy stats", W.plain("var", "enemy ATK 5   HP 6"), "The enemy has 5 Attack and 6 HP.")
	_same("draft gain", W.plain("on_draft", "gain Crossbow"), "You get Crossbow.")
	_same("block zero", W.plain("var", "BLK 0"), "Your Block is 0.")
	_same("poke zero", W.plain("hp", "poke 0"), "You take no damage.")
	_same("hit taken", W.plain("hp", "take -3  now 2"), "You lose 3 HP. 2 left.")
	_same("block gain", W.plain("blk", "+2  →  5"), "You gain 2 Block. Now 5.")
	_same("your hit", W.plain("atk", "4  →  enemy HP 2"), "You hit for 4. The enemy has 2 HP left.")
	_same("named hit", W.plain("atk", "0  →  Lich HP 5"), "You hit Lich for 0. 5 HP left.")
	_same("enemy swing", W.plain("on_resolve", "hit 1  ATK 3 − BLK"), "Swing 1: it attacks for 3. Your Block soaks it first.")
	_same("cannot named", W.plain("on_item_use", "Echo Bell — cannot"), "Echo Bell can't be used right now.")
	_same("item name stays", W.plain("on_item_use", "Crossbow"), "Crossbow")
	_same("bookkeeping hidden", W.plain("var", "buckets reset"), "")
	_same("fallback fixes ATK", W.plain("on_spin", "hydra petrify 2  +2 ATK  →  5"), "Hydra petrify 2 +2 Attack to 5")
	_same("fallback fixes BLK", W.plain("var", "Grief Jar BLK 3"), "Grief Jar: 3 Block.")
	_same("bbcode untouched", W.plain("on_spin", "You [b]Spin[/b]."), "You [b]Spin[/b].")
	## Every rule's copy row exists, and none of them says ATK or BLK.
	var rx := RegEx.new()
	rx.compile("\\b(ATK|BLK)\\b")
	for r in W.RULES:
		var key: String = str(r[2])
		_check("copy row %s" % key, W.PLAYER_COPY.has_key(key))
		_check("no shorthand in %s" % key, rx.search(W.PLAYER_COPY.text(key, "")) == null)
	if failed:
		print("LOG_WORDS_FAIL")
		quit(1)
		return
	print("LOG_WORDS_OK")
	quit(0)


func _same(label: String, got: String, want: String) -> void:
	if got != want:
		failed = true
		print("FAIL %s: got [%s] want [%s]" % [label, got, want])


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL %s" % label)
