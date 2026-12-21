extends RefCounted
## Comfort settings that many screens read: text size, talk speed, screen shake.
## The choices are saved with the sound settings (scripts/audio_fx.gd). Everything here is
## pure except store(), which finds that store from any node in the game.

## Loaded when first asked, so this small file pulls nothing in with it.
const JUICE_PATH := "res://scripts/fx/juice_combat.gd"

## Text size: Normal, Large, Larger. Applied by scripts/ui/text_size.gd.
const TEXT_SCALES: Array[float] = [1.0, 1.15, 1.3]
const TEXT_KEYS: Array[String] = ["settings.text_size.normal", "settings.text_size.large", "settings.text_size.larger"]
const TEXT_WORDS: Array[String] = ["Text size: Normal", "Text size: Large", "Text size: Larger"]

## Talk speed: Slow, Normal, Fast, Instant. A multiplier on each speaker's own typing speed.
const TALK_NORMAL := 1
const TALK_RATES: Array[float] = [0.55, 1.0, 1.8, 0.0]
const TALK_KEYS: Array[String] = ["settings.talk_speed.slow", "settings.talk_speed.normal", "settings.talk_speed.fast", "settings.talk_speed.instant"]
const TALK_WORDS: Array[String] = ["Talk speed: Slow", "Talk speed: Normal", "Talk speed: Fast", "Talk speed: Instant"]
## "Instant" types this many letters a second: every line is whole on its first frame.
const INSTANT_CPS := 100000.0


static func clean_text_size(i: int) -> int:
	return clampi(i, 0, TEXT_SCALES.size() - 1)


static func text_scale(i: int) -> float:
	return TEXT_SCALES[clean_text_size(i)]


static func next_text_size(i: int) -> int:
	return (clean_text_size(i) + 1) % TEXT_SCALES.size()


static func clean_talk_speed(i: int) -> int:
	return clampi(i, 0, TALK_RATES.size() - 1)


static func next_talk_speed(i: int) -> int:
	return (clean_talk_speed(i) + 1) % TALK_RATES.size()


## Letters a second for a speaker whose own speed is `base`, at talk speed `i`.
static func talk_cps(base: float, i: int) -> float:
	var rate: float = TALK_RATES[clean_talk_speed(i)]
	if rate <= 0.0:
		return INSTANT_CPS
	return base * rate


## A font size scaled for text size `scale`, never below 1.
static func scaled_px(px: int, scale: float) -> int:
	return maxi(1, int(round(float(px) * scale)))


## Places whose text keeps its size at every text size: an item card's box cannot grow
## (and "Hover text: large" already enlarges what it says), and the in-game editors are
## packed tight. The answer is kept on the node, so the walk up happens once.
const TEXT_FIXED_SCRIPTS: Array[String] = ["res://scripts/item_card.gd"]


static func text_fixed(n: Node) -> bool:
	if n == null:
		return false
	if n.has_meta("text_fixed"):
		return bool(n.get_meta("text_fixed"))
	var out := false
	var p: Node = n
	while p != null:
		if p.is_in_group("authoring_overlay"):
			out = true
			break
		var sc: Variant = p.get_script()
		if sc is Script and TEXT_FIXED_SCRIPTS.has((sc as Script).resource_path):
			out = true
			break
		p = p.get_parent()
	## Only remember once the node sits where it will stay.
	if n.is_inside_tree():
		n.set_meta("text_fixed", out)
	return out


## --- reading the saved choices from anywhere ---

## The sound-and-settings store, or null (a self-test scene, the editor).
static func store(from: Node):
	if from == null or not is_instance_valid(from) or not from.is_inside_tree():
		return null
	var main = from.get_tree().root.get_node_or_null("Main")
	if main == null or not ("sfx" in main):
		return null
	return main.sfx


## Letters a second for this speaker, at the talk speed the player picked.
static func talk_cps_for(from: Node, base: float) -> float:
	var s = store(from)
	if s == null or not ("talk_speed" in s):
		return base
	return talk_cps(base, int(s.talk_speed))


## Whole-screen shakes. Off when the player turned Screen shake off, or Reduce motion on.
static func screen_shake_on(from: Node) -> bool:
	var juice = load(JUICE_PATH)
	if juice.reduce_motion_on(from):
		return false
	var s = store(from)
	return s == null or not ("screen_shake" in s) or bool(s.screen_shake)

