extends Object
class_name PlaytestFlag
## Playtest Web export (`custom_features=playtest`). F5 in the editor is the same playtest game.
## Chrome (Feedback FAB, goal badge, hub/survey) also honors ReleaseConfig so one flag
## can hide playtest-only HUD without breaking layout or shipping scripts/dev/*.

static func on() -> bool:
	return OS.has_feature("playtest") or OS.has_feature("editor")


## Playtest-only HUD chrome. False in release mode even when on() is still true
## (editor / FORCE_RELEASE test cut). Prefer this for badges, Feedback, hub, survey.
static func chrome() -> bool:
	return on() and ReleaseConfig.playtest_chrome()


static func tools() -> bool:
	return chrome()
