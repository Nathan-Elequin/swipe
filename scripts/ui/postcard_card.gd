extends "res://scripts/ui/parchment_card.gd"
## The outing postcard: where the trip got to, what came home, the Bosses beaten, the
## best moment, the dare and a parting word, with a Copy button for pasting to a friend
## and a Save picture button (scripts/ui/postcard_picture.gd) for sharing as an image.
## Everything on it comes from one outing record (scripts/run_record.gd).

signal copied(text: String)
signal picture_saved(where: String)

const COPY := preload("res://scripts/player_copy.gd")
const RECORD := preload("res://scripts/run_record.gd")
const PICTURE := preload("res://scripts/ui/postcard_picture.gd")
const CARD_SIZE := Vector2(860, 780)

var _btn_copy: Button
var _btn_picture: Button
var _saving: bool = false
var _btn_close: Button
var _rec: Dictionary = {}


func setup() -> void:
	if _built:
		return
	build_card("PostcardCard", CARD_SIZE)
	_body.add_theme_font_size_override("normal_font_size", 20)
	_body.add_theme_font_size_override("italics_font_size", 20)
	_btn_copy = add_button("", _on_copy)
	_btn_picture = add_button("", _on_picture)
	_btn_close = add_button("", close_card)


func open_postcard(rec: Dictionary) -> void:
	setup()
	if rec.is_empty():
		return
	_rec = rec
	_title.text = RECORD.title(rec)
	var rows: Array[String] = RECORD.lines(rec)
	var score: String = RECORD.score_line(rec)
	var out: PackedStringArray = []
	for i in rows.size():
		## The parting word is set apart in italics.
		if i == rows.size() - 1:
			out.append("[i]%s[/i]" % rows[i])
		elif rows[i] == score:
			## Hover the score to see how it adds up.
			if rec.has("will"):
				## Grandpa's Will: the sum is the count-up, so it is written out.
				out.append("[b]%s[/b]\n%s" % [score, RECORD.score_breakdown(rec)])
			else:
				out.append(score_hint(rec))
		else:
			out.append(rows[i])
	_body.text = "\n\n".join(out)
	set_foot(str(rec.get("when", "")))
	_btn_copy.text = COPY.text("postcard.copy", "Copy to share")
	_btn_picture.text = COPY.text("postcard.picture", "Save picture")
	_btn_close.text = COPY.text("postcard.close", "Close")
	show_card()


## The score line, underlined, with how it adds up as its hover text.
static func score_hint(rec: Dictionary) -> String:
	var how: String = COPY.text("postcard.score.how", "How it adds up:") + "\n" + RECORD.score_breakdown(rec)
	how = how.replace("\"", "'").replace("]", ")").replace("[", "(")
	return "[hint=\"%s\"][u]%s[/u][/hint]" % [how, RECORD.score_line(rec)]


func share_text() -> String:
	return RECORD.share_text(_rec)


func _on_copy() -> void:
	var text: String = share_text()
	put_on_clipboard(text)
	_btn_copy.text = COPY.text("postcard.copied", "Copied!")
	copied.emit(text)


func _on_picture() -> void:
	if _saving or _rec.is_empty():
		return
	_saving = true
	var img: Image = await PICTURE.render(self, _rec)
	var where: String = PICTURE.save(img)
	_saving = false
	if where == "":
		_btn_picture.text = COPY.text("postcard.picture.failed", "Could not save it")
		return
	if OS.has_feature("web"):
		_btn_picture.text = COPY.text("postcard.picture.downloaded", "Saved to downloads")
	else:
		_btn_picture.text = COPY.text("postcard.picture.saved", "Saved to Pictures")
	picture_saved.emit(where)


## Works in the desktop build and in a browser tab (where the page must do the copy).
static func put_on_clipboard(text: String) -> void:
	DisplayServer.clipboard_set(text)
	if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
		var lit: String = JSON.stringify(text)
		JavaScriptBridge.eval("(function(t){try{if(navigator.clipboard&&navigator.clipboard.writeText){navigator.clipboard.writeText(t);return;}}catch(e){}try{var a=document.createElement('textarea');a.value=t;a.style.position='fixed';a.style.opacity='0';document.body.appendChild(a);a.select();document.execCommand('copy');document.body.removeChild(a);}catch(e){}})(%s);" % lit, true)
