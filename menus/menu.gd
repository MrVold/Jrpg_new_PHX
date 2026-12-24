extends Control

signal chosen(action: String)

const FONT: Font = preload("res://art/pixel.fnt")
const ART := preload("res://player/loadout_art.gd")
const ITEMS := preload("res://loot/loot_catalog.gd")
const PROGRESS := preload("res://saves/progress.gd")
const SKY := preload("res://menus/night_coast.gd")
const INK := Color("#121f32")
const GOLD := Color("#ffd48b")
const PALE := Color("#fff1cc")
const MUTED := Color("#9fc1c2")
const EDGE := Color("#547080")
const LABELS := {
	"settings": "SETTINGS",
	"continue": "CONTINUE", "new": "NEW GAME", "quit": "QUIT",
	"resume": "RESUME", "save": "SAVE GAME", "title": "SAVE AND RETURN TO TITLE",
	"exit": "SAVE AND QUIT", "cancel": "CANCEL", "replace": "START NEW GAME",
	"discard": "QUIT WITHOUT SAVING", "retry": "RETRY SAVE AND QUIT",
}
var page := "title"
var entries: Array = []
var selected := 0
var save_data := {}
var note := ""
var warning := false
var clock := 0.0
var landscape

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	landscape = SKY.new()
	landscape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(landscape)
	landscape.show_behind_parent = true

func show_page(screen: String, data: Dictionary, message := "", error := false) -> void:
	page = screen
	save_data = data
	note = message
	warning = error
	landscape.visible = screen in ["title", "confirm"]
	match screen:
		"title": entries = ["continue", "new", "settings", "quit"]
		"pause": entries = ["resume", "save", "title", "settings", "exit"]
		"confirm": entries = ["cancel", "replace"]
		"failed": entries = ["cancel", "retry", "discard"]
	selected = 1 if screen == "title" and data.is_empty() else 0
	show()
	queue_redraw()

func _process(delta: float) -> void:
	if visible:
		clock += delta
		queue_redraw()

func _rect(index: int) -> Rect2:
	match page:
		"title": return Rect2(38, 98 + index * 24, 175, 21)
		"pause": return Rect2(143, 86 + index * 24, 194, 21)
		"confirm": return Rect2(143, 134 + index * 26, 194, 22)
	return Rect2(143, 112 + index * 26, 194, 22)

func _enabled(index: int) -> bool:
	return entries[index] != "continue" or not save_data.is_empty()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		get_viewport().set_input_as_handled()
		match key:
			KEY_UP, KEY_W, KEY_DOWN, KEY_S:
				var step := -1 if key in [KEY_UP, KEY_W] else 1
				selected = posmod(selected + step, entries.size())
				if not _enabled(selected):
					selected = posmod(selected + step, entries.size())
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
				chosen.emit(entries[selected])
			KEY_ESCAPE:
				if page != "title":
					chosen.emit("resume" if page == "pause" else "cancel")
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		for i in range(entries.size()):
			if _enabled(i) and _rect(i).has_point(event.position):
				selected = i
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
					get_viewport().set_input_as_handled()
					chosen.emit(entries[i])
				break

func _text(x: int, y: int, value: String, color: Color, pixels := 8) -> void:
	draw_string(FONT, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)

func _center(x: int, y: int, value: String, color: Color, pixels := 8) -> void:
	var w := FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
	_text(roundi(x - w * 0.5), y, value, color, pixels)

func _frame(r: Rect2) -> void:
	draw_rect(r.grow(2), INK)
	draw_rect(r, EDGE)
	draw_rect(r.grow(-1), Color("#1b3042"))
	for x in [r.position.x, r.end.x - 3]:
		for y in [r.position.y, r.end.y - 3]:
			draw_rect(Rect2(x, y, 3, 3), GOLD)

func _title_scene() -> void:
	for i in range(13):
		var x := 244 + (i * 43) % 161
		var y := 10 + (i * 29) % 83
		if sin(clock * 2.2 + i * 1.5) > 0.68:
			draw_rect(Rect2(x - 1, y, 3, 1), PALE)
			draw_rect(Rect2(x, y - 2, 1, 5), PALE)
	for i in range(19):
		var x := 300 + (i * 17) % 75 + int(sin(clock * 1.2 + i) * 4)
		var y := 153 + (i * 23) % 46
		draw_rect(Rect2(x, y, 3 + i % 8, 1), Color(PALE, (1.0 + sin(clock * 2 + i)) * 0.36))
	for i in range(12):
		var phase := i * 3.8 + clock
		var x := 246 + (i * 31) % 150 + roundi(5 * sin(phase))
		var y := 174 + i * 5 + roundi(5 * cos(phase))
		draw_rect(Rect2(x, y, 2, 2), Color(GOLD, 0.6 + 0.4 * sin(phase)))
	ART.draw_hero(self, Vector2.UP, 0, clock, false, false,
		ITEMS.item(save_data.get("weapon", "")), ITEMS.item(save_data.get("armor", "")),
		ITEMS.item(save_data.get("accessory", "")), Vector2(302, 190), 1, ITEMS.item(save_data.get("shield", "")))
	for x in range(0, 262, 2):
		draw_rect(Rect2(x, 0, 2, 270), Color(INK, 0.76 * (1.0 - smoothstep(128, 262, x))))
	for y in [65, 63]:
		_center(126, y, "MOONVEIL", INK, 32)
	_center(126, 61, "MOONVEIL", PALE, 32)
	_center(126, 85, "I S L A N D", GOLD, 16)
	for side: int in [-1, 1]:
		var x := 125 + side * 85
		draw_rect(Rect2(x - 10, 78, 20, 1), GOLD)
		draw_rect(Rect2(x - 2, 77, 5, 3), GOLD)
		draw_rect(Rect2(x, 75, 1, 7), GOLD)
	if not save_data.is_empty():
		_text(39, 208, PROGRESS.location(save_data), GOLD)
		_text(39, 221, "EXPLORED %d / %d    %dG" % [save_data.visited.size(), PROGRESS.ISLAND.sector_count(), save_data.gold], PALE)
		if save_data.has("class_id") and note.is_empty():
			_text(39, 247, PROGRESS.CLASSES.LABELS[save_data.class_id], GOLD)
		_text(39, 234, save_data.date.left(16) + "   LV %d" % save_data.get("progression", {}).get("level", 1), MUTED)
	if not note.is_empty():
		_text(38, 246, note, Color("#ffb48e") if warning else GOLD)

func _draw() -> void:
	if page in ["title", "confirm"]:
		_title_scene()
	if page != "title":
		draw_rect(Rect2(0, 0, 480, 270), Color("#0c1427af"))
		if page == "pause":
			_frame(Rect2(126, 33, 228, 204))
			_center(240, 59, "PAUSED", GOLD, 16)
			_center(240, 76, PROGRESS.location(save_data), PALE)
			_center(240, 222, note if note else "AUTOSAVE ON", Color("#ffb48e") if warning else MUTED)
		elif page == "confirm":
			_frame(Rect2(116, 69, 248, 132))
			_center(240, 95, "NEW GAME", GOLD, 16)
			_center(240, 115, "REPLACE YOUR CURRENT JOURNEY?", PALE)
		else:
			_frame(Rect2(116, 51, 248, 159))
			_center(240, 78, "SAVE FAILED", GOLD, 16)
			_center(240, 96, "CHECK DISK SPACE AND PERMISSIONS.", PALE)
	for i in range(entries.size()):
		var r := _rect(i)
		var active := selected == i
		var tint := GOLD if active else EDGE if _enabled(i) else Color("#34485b")
		draw_rect(r.grow(1), INK)
		draw_rect(r, tint)
		draw_rect(r.grow(-1), Color("#36555e") if active else Color("#192c40"))
		if active:
			var x := int(r.position.x) + 10 + roundi(sin(clock * 5))
			for j in range(4):
				draw_rect(Rect2(x + j * 2, r.position.y + 7 + j, 2, 8 - j * 2), GOLD)
		_center(int(r.get_center().x), int(r.get_center().y) + 4, LABELS[entries[i]], GOLD if active else PALE if _enabled(i) else Color("#738492"))
	_center(240, 261, "W/S SELECT    ENTER CONFIRM" + ("    ESC BACK" if page != "title" else ""), MUTED)

