extends RefCounted
## What a chain of triggers did, one short line per step.
##
## When a Spin sets off several monster abilities in a row, each one is a step: its
## ability name and the first thing it did, in the fight log's plain words ("Riot: You
## lose 3 HP. 2 left."). The same ability firing again straight after is folded into one
## line with a count. Pure: no nodes, so it can be tested on its own.
##
## main.gd feeds it: begin() when a chain starts, step(name) when an ability starts,
## note(kind, line) for every fight-log line, and the strip shows rows().

const PLAYER_COPY := preload("res://scripts/player_copy.gd")
const LOG_WORDS := preload("res://scripts/ui/log_words.gd")

## The strip only shows when at least this many steps fired.
const MIN_STEPS := 2
## Most rows shown at once; older ones drop off the top.
const MAX_ROWS := 5

## Log kinds that say what happened to someone (preferred over plain status lines).
const RESULT_KINDS := ["hp", "atk", "blk", "on_resolve"]

var _steps: Array = []
var _open: bool = false
var _fired: int = 0


func begin() -> void:
	_steps.clear()
	_open = true
	_fired = 0


func is_open() -> bool:
	return _open


func finish() -> void:
	_open = false


## An ability starts. Same name as the step before folds into it.
func step(step_name: String) -> void:
	if not _open:
		return
	var n := step_name.strip_edges()
	if n == "":
		return
	_fired += 1
	if not _steps.is_empty() and str(_steps[-1]["name"]) == n:
		_steps[-1]["count"] = int(_steps[-1]["count"]) + 1
		## A repeat says what the latest one did.
		_steps[-1]["line"] = ""
		_steps[-1]["rank"] = 0
		return
	_steps.append({"name": n, "count": 1, "line": "", "rank": 0})


## One fight-log line, raw (kind and shorthand as the game writes it).
func note(kind: String, raw: String) -> void:
	if not _open or _steps.is_empty():
		return
	var said: String = strip_tags(LOG_WORDS.plain(kind, raw)).strip_edges()
	if said == "":
		return
	var rank: int = 2 if RESULT_KINDS.has(kind) else 1
	var cur: Dictionary = _steps[-1]
	if rank > int(cur["rank"]):
		cur["line"] = said
		cur["rank"] = rank


## How many abilities fired since begin() (repeats counted).
func fired() -> int:
	return _fired


## True when the chain is long enough to be worth a strip.
func worth_showing() -> bool:
	return _fired >= MIN_STEPS


func rows() -> Array[String]:
	var out: Array[String] = []
	for s in _steps:
		out.append(row_text(str(s["name"]), int(s["count"]), str(s["line"])))
	while out.size() > MAX_ROWS:
		out.remove_at(0)
	return out


static func row_text(step_name: String, count: int, what: String) -> String:
	var key := "chain.step"
	if what == "":
		key = "chain.step_bare"
	if count > 1:
		key = "chain.step_repeat_bare" if what == "" else "chain.step_repeat"
	var fallback: String = {
		"chain.step": "{name}: {what}",
		"chain.step_bare": "{name}.",
		"chain.step_repeat": "{name}, {n} times: {what}",
		"chain.step_repeat_bare": "{name}, {n} times.",
	}[key]
	return PLAYER_COPY.fill(key, {"name": step_name, "n": count, "what": what}, fallback)


static func strip_tags(t: String) -> String:
	var rx := RegEx.new()
	rx.compile("\\[/?[a-z_]+[^\\]]*\\]")
	return rx.sub(t, "", true)
