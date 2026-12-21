extends RefCounted
## Playtester nickname (B16). Pure rules, no scene: who is asked, and what a name may be.
## Asked once, to players on the playtester track (a goal longer than one run). Kept in
## playtest_meta.json as "nickname" and "nickname_asked"; old saves have neither, which
## reads as "no name, not asked yet". Sent with every piece of feedback so Nathan can use
## it on the board, in the credits and on the designed-with line.

const C := preload("res://scripts/playtest_commitment.gd")

const MAX_LEN := 24
const META_NAME := "nickname"
const META_ASKED := "nickname_asked"


## Ask once, the first time a player picks the Crystal Cavern or Shadow Abyss goal.
static func should_ask(tier: int, already_asked: bool) -> bool:
	return tier >= C.TIER_DEEPER and not already_asked


## The Settings entry shows for anyone on the track, or anyone who already has a name.
static func shows_in_settings(tier: int, name: String) -> bool:
	return tier >= C.TIER_DEEPER or clean(name) != ""


## One line, no runs of spaces, at most MAX_LEN characters.
static func clean(raw: String) -> String:
	var s := str(raw).replace("\n", " ").replace("\r", " ").replace("\t", " ").strip_edges()
	while s.find("  ") >= 0:
		s = s.replace("  ", " ")
	if s.length() > MAX_LEN:
		s = s.substr(0, MAX_LEN).strip_edges()
	return s


static func from_meta(meta: Dictionary) -> String:
	return clean(str(meta.get(META_NAME, "")))


static func asked_in_meta(meta: Dictionary) -> bool:
	return bool(meta.get(META_ASKED, false))
