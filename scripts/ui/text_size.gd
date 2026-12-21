extends Node
## Settings > Text size: grows the words on every label, button and text box in the game.
##
## Fit-to-box labels and buttons (FitLabelBox, FitButton) get a larger top size and still
## shrink to fit their box, so they never spill. Plain ones get their font size times the
## factor, and keep it when the game sets a new size later (they are watched).
## Item cards and the in-game editors keep their size (scripts/comfort.gd, text_fixed).
## Words drawn straight onto the screen (the wheel's numbers, key caps) do not change.
##
## The store (scripts/audio_fx.gd) only makes this node once the player picks a size
## other than Normal, so at Normal no font is ever touched.

const COMFORT := preload("res://scripts/comfort.gd")
## RichTextLabel keeps one size per style.
const RICH_SIZES: Array[StringName] = [&"normal_font_size", &"bold_font_size", &"italics_font_size", &"bold_italics_font_size", &"mono_font_size"]
const PLAIN_SIZES: Array[StringName] = [&"font_size"]

var factor: float = 1.0
var _busy: bool = false


func set_scale_factor(f: float) -> void:
	factor = f
	FitLabelBox.grow = f
	var tree := get_tree()
	if tree == null:
		return
	if not tree.node_added.is_connected(_on_added):
		tree.node_added.connect(_on_added)
	_walk(tree.root)


func _walk(n: Node) -> void:
	_touch(n)
	for c in n.get_children():
		_walk(c)


func _on_added(n: Node) -> void:
	## At Normal, new things are left alone. Things grown earlier still answer to _restyle.
	if n is Control and not is_equal_approx(factor, 1.0):
		_touch(n)


func _touch(n: Node) -> void:
	if n is FitButton:
		(n as FitButton)._apply()
		return
	if n is FitLabelBox:
		if n.is_inside_tree():
			(n as FitLabelBox).fit()
		return
	if not _plain(n):
		return
	var c := n as Control
	if not c.has_meta("ts_watch"):
		c.set_meta("ts_watch", true)
		c.theme_changed.connect(_restyle.bind(c))
	_restyle(c)


## A control whose words are sized by a font size and nothing else.
func _plain(n: Node) -> bool:
	if not (n is Label or n is Button or n is RichTextLabel or n is LineEdit or n is TextEdit):
		return false
	if n is Label and (n as Label).label_settings != null:
		return false
	## The label inside a FitLabelBox belongs to the box's own fitting.
	if n.get_parent() is FitLabelBox:
		return false
	return true


func _restyle(c: Control) -> void:
	if _busy or not is_instance_valid(c) or not c.is_inside_tree():
		return
	if COMFORT.text_fixed(c):
		return
	_busy = true
	for prop in (RICH_SIZES if c is RichTextLabel else PLAIN_SIZES):
		_restyle_one(c, prop)
	_busy = false


func _restyle_one(c: Control, prop: StringName) -> void:
	var set_key := "ts_set_" + String(prop)
	var base_key := "ts_base_" + String(prop)
	var own_key := "ts_own_" + String(prop)
	var cur: int = c.get_theme_font_size(prop)
	## A size we did not set means the game chose a new one: that is the new base.
	if not c.has_meta(set_key) or int(c.get_meta(set_key)) != cur:
		c.set_meta(base_key, cur)
		c.set_meta(own_key, c.has_theme_font_size_override(prop))
	var base: int = int(c.get_meta(base_key, cur))
	if is_equal_approx(factor, 1.0):
		if not bool(c.get_meta(own_key, true)):
			c.remove_theme_font_size_override(prop)
		else:
			c.add_theme_font_size_override(prop, base)
		c.set_meta(set_key, c.get_theme_font_size(prop))
		return
	var want: int = COMFORT.scaled_px(base, factor)
	c.add_theme_font_size_override(prop, want)
	c.set_meta(set_key, want)
