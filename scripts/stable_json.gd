extends RefCounted
class_name StableJson
## One way to write the game's data files, so a Save with no real change gives no diff.
##
## Godot reads every JSON number as a float, so a plain JSON.stringify turns "count": 2
## into "count": 2.0. Tools outside the game write 2. The file then flips between the two
## on every Save and a one-word edit shows up as a 2,000-line change. This writer always
## emits whole numbers without the ".0", with tab indents and sorted keys.
##
## Use it for anything saved under res://data. Save files under user:// do not need it.


static func stringify(data: Variant, indent: String = "\t") -> String:
	return JSON.stringify(_whole(data), indent)


## Returns a copy with every whole-valued float turned into an int. Never changes the input.
static func _whole(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			var f: float = v
			if is_finite(f) and f == floorf(f) and absf(f) < 9.0e15:
				return int(f)
			return f
		TYPE_DICTIONARY:
			var out: Dictionary = {}
			var d: Dictionary = v
			for k in d.keys():
				out[k] = _whole(d[k])
			return out
		TYPE_ARRAY:
			var arr: Array = []
			var src: Array = v
			arr.resize(src.size())
			for i in src.size():
				arr[i] = _whole(src[i])
			return arr
	return v
