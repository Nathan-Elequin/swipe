extends RefCounted
## Soft-lock secret: consecutive STALEMATE spins on the same Monster seat_uid.
## A stalemate spin is one where nobody loses HP that turn (Block soak counts as
## no HP loss). Spins 1–3 normal; 4–9 compound ×1.5 each step; 10 triggers the
## "Broke the game" ending. Pure helpers — main.gd owns game state.

const STREAK_SPEED_START := 4
const STREAK_ENDING := 10
const SPEED_STEP := 1.5

## Exact player-facing lines (Nathan, 2026-12-31). Not Jam copy.
const RIBBON_LINE := "Congratulations, you broke the game!"
const PARCHMENT_LINE := "You deserve a prize: Here, how about you just win this dungeon?"

## Swappable art stems (Pixel may replace later). Missing → banner composes a
## folded-tail ribbon at runtime and uses the existing parchment nine-slice.
const RIBBON_TEX := "res://assets/ui/stalemate/ribbon.png"
const PARCHMENT_TEX := "res://assets/ui/stalemate/parchment.png"
const RIBBON_FALLBACK := "res://assets/dungeon/home/ui/nameplate_9.png"
const PARCHMENT_FALLBACK := "res://assets/ui/panel/parchment_panel_9.png"


## Speed multiplier for a streak count. 1–3 → 1.0; 4 → 1.5; 5 → 2.25; …
static func speed_mult(streak: int) -> float:
	if streak < STREAK_SPEED_START:
		return 1.0
	var steps: int = streak - (STREAK_SPEED_START - 1)
	return pow(SPEED_STEP, float(steps))


static func is_ending_streak(streak: int) -> bool:
	return streak >= STREAK_ENDING


## Snapshot: player hearts + each living monster's HP keyed by seat_uid string.
static func snap_hps(player_hp: int, wheel: Array) -> Dictionary:
	var monsters := {}
	for raw in wheel:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = raw
		if str(s.get("kind", "")) != "monster":
			continue
		var uid: int = int(s.get("seat_uid", -1))
		if uid < 0:
			continue
		monsters[str(uid)] = maxi(0, int(s.get("hp", 0)))
	return {"player": maxi(0, player_hp), "monsters": monsters}


## True when any tracked HP dropped vs the land snapshot (Block soak alone is fine).
static func any_hp_lost(snap: Dictionary, player_hp: int, wheel: Array) -> bool:
	if snap.is_empty():
		return false
	if maxi(0, player_hp) < int(snap.get("player", 0)):
		return true
	var was: Dictionary = snap.get("monsters", {}) if typeof(snap.get("monsters", null)) == TYPE_DICTIONARY else {}
	var now: Dictionary = {}
	for raw in wheel:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = raw
		if str(s.get("kind", "")) != "monster":
			continue
		var uid: int = int(s.get("seat_uid", -1))
		if uid < 0:
			continue
		now[str(uid)] = maxi(0, int(s.get("hp", 0)))
	for key in was.keys():
		var before: int = int(was[key])
		if before <= 0:
			continue
		if not now.has(key):
			## Seat gone after a Defeat counts as HP loss for that Monster.
			return true
		if int(now[key]) < before:
			return true
	return false
