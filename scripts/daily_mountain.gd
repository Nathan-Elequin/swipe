extends RefCounted
## Today's mountain: the first outing each day is dealt from that day's date, so
## everyone who has opened the same areas gets the same monsters and the same item
## offers that day. It is the ordinary campaign, not a mode: finds are kept as usual.
##
## What is the same: the monsters dealt to every area, the order of item offers, and
## where a Spin lands for players who make the same moves. What is not: a few cards
## that flip their own coin (Lucky Nickel and friends) still do so freshly.
##
## The day is counted in UTC, so friends in different time zones share one mountain.

## Hidden for now (Nathan, 2026-12-20): while this is false every outing is dealt as
## usual and nothing the player reads mentions a day's mountain. Old saves and old
## journal pages keep their day; it is just not shown. Set true to bring it back.
static var on: bool = false

const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]


## Today's key, "2026-12-15". SPIN_DAILY_DATE overrides it (tests, and trying tomorrow's).
static func today_key() -> String:
	var forced: String = OS.get_environment("SPIN_DAILY_DATE").strip_edges()
	if is_key(forced):
		return forced
	var d: Dictionary = Time.get_date_dict_from_system(true)
	return "%04d-%02d-%02d" % [int(d.get("year", 0)), int(d.get("month", 0)), int(d.get("day", 0))]


static func is_key(s: String) -> bool:
	if s.length() != 10 or s[4] != "-" or s[7] != "-":
		return false
	var parts: PackedStringArray = s.split("-")
	if parts.size() != 3:
		return false
	for p in parts:
		if not p.is_valid_int():
			return false
	var m: int = int(parts[1])
	var day: int = int(parts[2])
	return m >= 1 and m <= 12 and day >= 1 and day <= 31


## The seed for a day. Its own small hash (FNV-1a, 31 bits), so it never changes with the
## engine version and is the same on every machine. Never 0.
static func seed_for(key: String) -> int:
	var h: int = 2166136261
	for b in ("spinheritance-daily-" + key).to_utf8_buffer():
		h = h ^ int(b)
		h = (h * 16777619) & 0xFFFFFFFF
	h = h & 0x7FFFFFFF
	return h if h != 0 else 1


## "15 December" for "2026-12-15". "" for anything that is not a day key.
static func label(key: String) -> String:
	if not is_key(key):
		return ""
	var parts: PackedStringArray = key.split("-")
	return "%d %s" % [int(parts[2]), MONTHS[int(parts[1]) - 1]]


## True when today's mountain has not been started yet on this save.
static func due(last_key: String) -> bool:
	return last_key != today_key()
