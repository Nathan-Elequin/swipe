extends SceneTree
## The soup's sums line: what went in and what the pot bought.
## Run: godot --headless --path . --script res://scripts/dev/soup_receipt_selftest.gd
## Expect SOUP_RECEIPT_OK.

const R := preload("res://scripts/soup_receipt.gd")

## Stand-in words, the same shape as data/player-copy.json.
const WORDS := {
	"soup.sums": "{in} Bought {bought}.",
	"soup.sums.nothing": "{in} Not enough for a bowl.",
	"soup.sums.in": "{items} in, {pips}.",
	"soup.sums.item": "1 item",
	"soup.sums.items": "{n} items",
	"soup.sums.pip": "1 pip",
	"soup.sums.pips": "{n} pips",
	"soup.sums.hp": "+{n} HP",
	"soup.sums.move": "+1 Move",
	"soup.sums.moves": "+{n} Moves",
	"soup.sums.pick": "1 {rank} pick",
	"soup.sums.picks": "{n} {rank} picks",
	"soup.sums.utility": "1 useful pick",
	"soup.sums.weaker": "1 {rank} watered down",
	"soup.sums.weakers": "{n} {rank} monsters watered down",
	"soup.sums.and": "and",
	"rank.weak": "Common",
	"rank.tough": "Uncommon",
	"rank.deadly": "Rare",
	"soup.rank.elite": "Elite",
	"soup.rank.boss": "Boss",
}

var failed := false


func _init() -> void:
	var word := func(k: String, v: Dictionary) -> String:
		var t: String = str(WORDS.get(k, "?" + k))
		for key in v.keys():
			t = t.replace("{%s}" % str(key), str(v[key]))
		return t
	var pot := [
		{"kind": "item", "rank": 3},
		{"kind": "hp", "rank": 0},
		{"kind": "hp", "rank": 0},
		{"kind": "move", "rank": 0},
		{"kind": "downgrade", "rank": 2},
	]
	_same("full pot", R.line(5, 16, pot, word),
		"5 items in, 16 pips. Bought +2 HP, +1 Move, 1 Rare pick and 1 Elite watered down.")
	_same("one thing", R.line(1, 2, [{"kind": "move", "rank": 0}, {"kind": "move", "rank": 0}], word),
		"1 item in, 2 pips. Bought +2 Moves.")
	_same("two of a rank", R.line(4, 8, [{"kind": "item", "rank": 1}, {"kind": "item", "rank": 1}, {"kind": "utility", "rank": 0}], word),
		"4 items in, 8 pips. Bought 2 Common picks and 1 useful pick.")
	_same("nothing bought", R.line(2, 0, [], word),
		"2 items in, 0 pips. Not enough for a bowl.")
	_same("one pip", R.line(1, 1, [{"kind": "hp", "rank": 0}], word),
		"1 item in, 1 pip. Bought +1 HP.")
	_same("Bosses", R.line(6, 12, [{"kind": "downgrade", "rank": 3}, {"kind": "downgrade", "rank": 3}], word),
		"6 items in, 12 pips. Bought 2 Boss monsters watered down.")

	if failed:
		print("SOUP_RECEIPT_FAIL")
		quit(1)
		return
	print("SOUP_RECEIPT_OK")
	quit(0)


func _same(what: String, got: String, want: String) -> void:
	if got == want:
		print("  ok  " + what)
	else:
		print("  FAIL %s: got '%s' want '%s'" % [what, got, want])
		failed = true
