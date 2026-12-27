extends Object
class_name ReleaseConfig
## Central switch for a clean public release cut vs playtest chrome.
##
## Leave FORCE_RELEASE false on playtest/latest so Web Playtest / F5 still show
## Feedback, the goal badge, hub/survey chrome, and playtest-only labels.
## Flip FORCE_RELEASE to true (or call force_release_for_test) to hide that chrome
## without tearing holes in the HUD layout — visibility gates go through
## PlaytestFlag.chrome(), which honors this helper.

## Flip to true for a clean release build. Default stays playtest-friendly.
const FORCE_RELEASE := false

## Test override: 0 = honor FORCE_RELEASE + OS features, 1 = release, -1 = playtest.
static var _test_override: int = 0


static func is_release() -> bool:
	if _test_override == 1:
		return true
	if _test_override == -1:
		return false
	if FORCE_RELEASE:
		return true
	## Web / desktop release exports have neither the playtest feature nor editor.
	return not OS.has_feature("playtest") and not OS.has_feature("editor")


## Developer commands remain available locally (F5), never in public web builds.
## Player-facing playtest feedback uses its own switches.
static func developer_commands() -> bool:
	return not OS.has_feature("web")


static func playtest_chrome() -> bool:
	return not is_release()


static func force_release_for_test(on: bool) -> void:
	_test_override = 1 if on else -1


static func clear_test_override() -> void:
	_test_override = 0
