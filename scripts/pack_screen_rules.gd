extends RefCounted
class_name PackScreenRules
## Pure UI decision helpers for the pip-purse pack screen.
## CarryPurse is the hand model; this only answers room bag / reminder /
## Delve-lock questions so headless selftests can cover the flow without Main.


## The room bag shows every transition while a portal commit is pending.
static func should_show_room_bag(awaiting_commit: bool) -> bool:
	return awaiting_commit


static func should_show_reminder(awaiting_commit: bool, bag_opened: bool) -> bool:
	return awaiting_commit and not bag_opened


## Delve locks only when the bag costs more pips than the purse holds.
static func delve_locked(affordable: bool) -> bool:
	return not affordable


static func delve_ready(affordable: bool) -> bool:
	return affordable


## Toggle uid membership. Overspending is allowed while packing; Delve locks.
static func toggle_uid(selection: Array, uid: int) -> Array:
	var out: Array = []
	var found := false
	for raw in selection:
		var u: int = int(raw)
		if u == uid:
			found = true
			continue
		out.append(u)
	if not found:
		out.append(uid)
	return out


## Portal click: "proceed" | "reminder" | "blocked" | "commit".
static func portal_action(awaiting_commit: bool, bag_opened: bool, affordable: bool) -> String:
	if not awaiting_commit:
		return "proceed"
	if not bag_opened:
		return "reminder"
	if delve_locked(affordable):
		return "blocked"
	return "commit"
