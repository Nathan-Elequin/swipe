extends RefCounted
## Leave-page warning on the web build. While a dungeon is in progress, closing or
## reloading the tab ends that run at the next visit (on purpose), so the browser asks
## first. Its own "Leave site?" box; browsers do not let a page choose the words.
## Elsewhere this does nothing. main.gd calls sync() every frame; it only talks to
## the page when the answer changes.

static var _armed: bool = false
static var _installed: bool = false


static func sync(on: bool) -> void:
	if on == _armed:
		return
	_armed = on
	if not OS.has_feature("web") or not ClassDB.class_exists("JavaScriptBridge"):
		return
	if not _installed:
		_installed = true
		JavaScriptBridge.eval(
			"(function(){if(window.__spinLeaveHook){return;}window.__spinLeaveHook=true;"
			+ "window.addEventListener('beforeunload',function(e){if(window.__spinWarnLeave){"
			+ "e.preventDefault();e.returnValue='';return '';}});})();",
			true
		)
	JavaScriptBridge.eval("window.__spinWarnLeave=%s;" % ("true" if on else "false"), true)


static func armed() -> bool:
	return _armed
