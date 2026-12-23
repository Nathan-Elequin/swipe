extends RefCounted
## Every state a monster on the wheel can be in, as one short line for its hover plate.
## Pure: main.gd hands in the seat and the two facts the seat may not carry yet.
## The words live in data/player-copy.json under "state.<key>".
## Poison and the trap mark already have their own hover; they are not here.

const COPY := preload("res://scripts/player_copy.gd")

## Plate order: what switches the ability off first, then what changes the numbers.
## Berserker's "Fired up" line is retired (Wave 1): its Attack number already shows it.
const ORDER: Array[String] = ["silenced", "noped", "kissed", "immune", "fled_once", "commanded"]


## State keys for one seat, in plate order. `facts` may carry "silenced" and "noped"
## (main.gd keeps those in its own tables); without them the seat flags are used.
static func keys_for(s: Dictionary, facts: Dictionary = {}) -> Array[String]:
	var out: Array[String] = []
	if str(s.get("kind", "monster")) != "monster":
		return out
	var id: String = str(s.get("card_id", ""))
	var sil: bool = bool(facts.get("silenced", s.get("silenced", false)))
	var nope: bool = bool(facts.get("noped", s.get("noped", false)))
	if sil:
		out.append("silenced")
	elif nope:
		out.append("noped")
	if bool(s.get("kiss_lifelink", false)) and id != "wraith":
		out.append("kissed")
	if bool(s.get("immune_badge", false)):
		out.append("immune")
	if bool(s.get("fled_once", false)) and id == "commander":
		out.append("fled_once")
	if bool(s.get("cmd_buff", false)):
		out.append("commanded")
	return out


static func copy_key(state: String) -> String:
	return "state.%s" % state


static func line(state: String) -> String:
	return COPY.text(copy_key(state), "")


## Art (batch 4): small state icon before each state line. Words unchanged.
const STATE_ICONS := {
	"silenced": "res://assets/ui/keyword/kw_silence.png",
	"noped": "res://assets/ui/states/state_noped.png",
	"kissed": "res://assets/ui/states/state_kissed.png",
	"immune": "res://assets/ui/states/state_immune.png",
	"fled_once": "res://assets/ui/states/state_fled_once.png",
	"fired_up": "res://assets/ui/states/state_fired_up.png",
	"commanded": "res://assets/ui/states/state_commanded.png",
}

static func icon_tag(state: String) -> String:
	var p: String = str(STATE_ICONS.get(state, ""))
	if p == "" or not ResourceLoader.exists(p):
		return ""
	return "[img=24x24]%s[/img] " % p

static func lines_for(s: Dictionary, facts: Dictionary = {}) -> PackedStringArray:
	var out := PackedStringArray()
	for k in keys_for(s, facts):
		var t: String = line(k)
		if t != "":
			out.append(icon_tag(k) + t)
	return out
