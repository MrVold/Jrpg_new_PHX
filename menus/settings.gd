extends Control

signal changed
signal closed

const FONT := preload("res://art/pixel.fnt")
const INK := Color("#122234")
const PANEL := Color("#203549")
const GOLD := Color("#ffd48b")
const MINT := Color("#8be9d1")
const PALE := Color("#fff1cc")
const MUTED := Color("#a1bec2")
const ROWS := ["MASTER", "MUSIC", "SOUND EFFECTS", "LANGUAGE", "FIRST USE TIPS", "CONTROLS", "BACK"]
const KEYS := ["master", "music", "effects"]
const GUIDE := [
	["WASD / ARROWS", "MOVE     SHIFT TO RUN"],
	["J / SPACE", "ATTACK OR SHOOT"],
	["B / CTRL", "BLOCK WITH A SHIELD"],
	["V", "SIGNATURE CLASS ART"],
	["F / R / G", "CYCLONE / DASH / DISPEL WHEN LEARNED"],
	["E", "TALK OR INTERACT"],
	["I / H / P", "BAG / QUICK HEAL / PIN AT FORGE"],
	["C / K / L", "STATS / SKILLS / CLASS ARTS"],
	["Q / B", "JOURNAL / ISLAND MILESTONES"],
	["M / T", "MAP / TRAVEL TO A VISITED MARKET"],
]
var path := "user://preferences.cfg"
var volumes := [90, 25, 80]
var language := "en"
var tips := true
var selected := 0
var guide := false
var failed := false

func _ready() -> void:
	hide()
	size = Vector2(480, 270)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		for i in 3:
			var value = cfg.get_value("audio", KEYS[i], volumes[i])
			if value is int:
				volumes[i] = clampi(value, 0, 100)
		language = "uk" if cfg.get_value("game", "language", "en") == "uk" else "en"
		tips = cfg.get_value("game", "tips", true) == true

func open() -> void:
	selected = 0
	guide = false
	show()
	queue_redraw()

func _store() -> void:
	var cfg := ConfigFile.new()
	for i in 3:
		cfg.set_value("audio", KEYS[i], volumes[i])
	cfg.set_value("game", "language", language)
	cfg.set_value("game", "tips", tips)
	failed = cfg.save(path) != OK
	changed.emit()

func _back() -> void:
	if guide:
		guide = false
	else:
		hide()
		closed.emit()
	queue_redraw()

func _adjust(step: int) -> void:
	match selected:
		0, 1, 2: volumes[selected] = clampi(volumes[selected] + 5 * step, 0, 100)
		3: language = "uk" if language == "en" else "en"
		4: tips = not tips
		5: guide = true
		6: _back()
	if selected < 5:
		_store()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed:
		get_viewport().set_input_as_handled()
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if event.echo and (selected > 2 or key not in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT]):
			return
		if key == KEY_ESCAPE or (guide and key in [KEY_ENTER, KEY_SPACE, KEY_E]):
			_back()
		elif not guide:
			if key in [KEY_W, KEY_UP]: selected = posmod(selected - 1, ROWS.size())
			if key in [KEY_S, KEY_DOWN]: selected = (selected + 1) % ROWS.size()
			if key in [KEY_A, KEY_LEFT]: _adjust(-1)
			if key in [KEY_D, KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]: _adjust(1)
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		if guide or event.button_index == MOUSE_BUTTON_RIGHT:
			_back()
		elif Rect2(48, 47, 384, 168).has_point(event.position):
			selected = int((event.position.y - 47) / 24)
			if selected < 3 and event.button_index == MOUSE_BUTTON_LEFT:
				volumes[selected] = clampi(roundi((event.position.x - 212) / 8.0) * 5, 0, 100)
				_store()
				queue_redraw()
			else:
				_adjust(-1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else 1)

func _text(x: int, y: int, value: String, color := PALE, pixels := 8) -> void:
	draw_string(FONT, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), INK)
	draw_rect(Rect2(33, 12, 414, 246), Color("#50717d"), false)
	_text(53, 38, "CONTROLS" if guide else "SETTINGS", GOLD, 16)
	if guide:
		for i in GUIDE.size():
			_text(54, 62 + i * 18, GUIDE[i][0], MINT)
			_text(180, 62 + i * 18, GUIDE[i][1])
		_text(54, 245, "ESC BACK", GOLD)
		return
	for i in ROWS.size():
		var y := 47 + i * 24
		draw_rect(Rect2(48, y, 384, 21), Color("#385763") if i == selected else PANEL)
		_text(58, y + 14, ROWS[i], GOLD if selected == i else PALE)
		if i < 3:
			for n in 20:
				draw_rect(Rect2(212 + n * 8, y + 6, 6, 9), MINT if n * 5 < volumes[i] else INK)
			_text(386, y + 14, "OFF" if not volumes[i] else str(volumes[i]), MINT)
		elif i == 3:
			_text(212, y + 14, "UKRAINIAN / PREVIEW" if language == "uk" else "ENGLISH", MINT)
		elif i == 4:
			_text(212, y + 14, "ON" if tips else "OFF", MINT)
	if failed:
		_text(52, 227, "COULD NOT SAVE PREFERENCES", GOLD)
	elif language == "uk" or selected == 3:
		_text(52, 227, "UKRAINIAN TEXT COMING LATER. ENGLISH IS SHOWN FOR NOW.", MUTED)
	_text(52, 246, "W/S SELECT    A/D ADJUST    ENTER CHOOSE    ESC BACK", MUTED)

