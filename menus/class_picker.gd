extends Control

signal picked(id: int)
signal cancelled

const CLASSES := preload("res://player/classes.gd")
const ARTS := preload("res://player/class_arts.gd")
const HERO := preload("res://player/loadout_art.gd")
const ITEMS := preload("res://loot/loot_catalog.gd")
const ICON := preload("res://loot/item_icon.gd")
const FONT := preload("res://art/pixel.fnt")
const INK := Color("#121f32")
const PANEL := Color("#203549")
const EDGE := Color("#516e7c")
const GOLD := Color("#ffd48b")
const PALE := Color("#fff1cc")
const MUTED := Color("#a8c6c7")
const AQUA := Color("#8be9d1")
const BACK := Rect2(18, 234, 93, 21)
const NEXT := Rect2(301, 234, 161, 21)
const NO := Rect2(121, 152, 99, 22)
const YES := Rect2(228, 152, 131, 22)
var selected := 0
var current_id := -1
var class_levels := {}
var confirming := false
var hover := Vector2.INF

func _ready() -> void:
	size = Vector2(480, 270)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()

func open(current: int = -1, levels: Dictionary = {}) -> void:
	current_id = current
	class_levels = levels
	confirming = false
	hover = Vector2.INF
	selected = (current + 1) % CLASSES.LABELS.size()
	show()
	queue_redraw()

func _back() -> void:
	if confirming:
		confirming = false
		queue_redraw()
	else:
		hide()
		cancelled.emit()

func _choose() -> void:
	if selected == current_id:
		return
	if current_id >= 0 and not confirming:
		confirming = true
		queue_redraw()
		return
	hide()
	picked.emit(selected)

func handle_key(key: Key) -> void:
	if not visible:
		return
	hover = Vector2.INF
	if key == KEY_ESCAPE:
		_back()
	elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
		_choose()
	elif not confirming:
		if key in [KEY_W, KEY_UP, KEY_A, KEY_LEFT]:
			selected = posmod(selected - 1, CLASSES.LABELS.size())
		elif key in [KEY_S, KEY_DOWN, KEY_D, KEY_RIGHT]:
			selected = (selected + 1) % CLASSES.LABELS.size()
	queue_redraw()

func _row(id: int) -> Rect2:
	return Rect2(18, 46 + 26 * id, 198, 24)

func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventMouse:
		return
	get_viewport().set_input_as_handled()
	hover = event.position
	queue_redraw()
	if not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_back()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		if (NO if confirming else BACK).has_point(hover):
			_back()
		elif (YES if confirming else NEXT).has_point(hover):
			_choose()
		elif not confirming:
			for i in CLASSES.LABELS.size():
				if _row(i).has_point(hover):
					selected = i
					break
	elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		handle_key(KEY_UP if event.button_index == MOUSE_BUTTON_WHEEL_UP else KEY_DOWN)

func _text(x: int, y: int, value: String, tint := PALE, pixels := 8) -> void:
	draw_string(FONT, Vector2(x, y), value.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, tint)

func _frame(r: Rect2, color: Color, fill: Color) -> void:
	draw_rect(r, color)
	draw_rect(r.grow(-1), fill)

func _button(r: Rect2, label: String, color: Color) -> void:
	_frame(r, color, Color("#395664") if r.has_point(hover) else PANEL)
	var center := r.get_center()
	_text(roundi(center.x) - label.length() * 3, roundi(center.y) + 3, label, color)

func _level(id: int) -> String:
	if id == current_id:
		return "ACTIVE"
	return "LV %d" % class_levels[id] if class_levels.has(id) else "NEW"

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color("#0c172cde"))
	_frame(Rect2(9, 8, 462, 255), EDGE, INK)
	_text(20, 32, "CHOOSE A CLASS" if current_id < 0 else "CHANGE CLASS", GOLD, 16)
	_text(280, 30, "SELECT YOUR STARTING EQUIPMENT" if current_id < 0 else "EACH CLASS KEEPS ITS LEVEL", MUTED)
	draw_rect(Rect2(18, 39, 444, 1), EDGE)
	for id in CLASSES.LABELS.size():
		var row := _row(id)
		var active := selected == id
		var focus := row.has_point(hover) and not confirming
		_frame(row, GOLD if active else AQUA if focus else PANEL, Color("#31545c") if active else PANEL)
		var item := ITEMS.item(CLASSES.SHIELDS[id] if CLASSES.SHIELDS[id] else CLASSES.WEAPONS[id])
		ICON.draw_icon(self, row.position + Vector2(6, 4), item.get("color", MUTED), item.get("icon", "blade"))
		var y := int(row.position.y) + 16
		_text(46, y, CLASSES.LABELS[id], GOLD if active else PALE)
		if current_id >= 0:
			var badge := _level(id)
			_text(207 - 6 * badge.length(), y, badge, AQUA if badge != "NEW" else MUTED)
	_preview()
	_button(BACK, "ESC BACK", MUTED)
	_text(151, 248, "W / S  SELECT", PALE)
	var label := "ENTER  BEGIN" if current_id < 0 else "ENTER  SWITCH"
	_button(NEXT, "CURRENT CLASS" if selected == current_id else label, MUTED if selected == current_id else GOLD)
	if confirming:
		draw_rect(Rect2(0, 0, 480, 270), Color("#081424cc"))
		_frame(Rect2(107, 86, 266, 100), GOLD, INK)
		_text(121, 107, "SPEND 1 CLASS SCROLL?", GOLD)
		_text(121, 126, "SWITCH TO " + CLASSES.LABELS[selected])
		_text(121, 141, "YOUR CURRENT PROGRESS WILL BE KEPT.", MUTED)
		_button(NO, "ESC BACK", MUTED)
		_button(YES, "ENTER  SPEND SCROLL", GOLD)

func _preview() -> void:
	var weapon := ITEMS.item(CLASSES.WEAPONS[selected])
	var shield := ITEMS.item(CLASSES.SHIELDS[selected])
	var ranged: bool = weapon.get("kind") in ["bow", "crossbow", "repeater"]
	var tint: Color = weapon.get("color", AQUA)
	draw_rect(Rect2(223, 46, 239, 180), PANEL)
	draw_circle(Vector2(276, 99), 44, INK.lerp(tint, 0.14))
	draw_arc(Vector2(276, 99), 41, 0, TAU, 48, EDGE)
	HERO.draw_hero(self, Vector2.RIGHT if ranged else Vector2.DOWN, 0, 0, false, false,
		weapon, {}, {}, Vector2(266 if ranged else 276, 111), 2, shield)
	_text(331, 72, "WEAPON", MUTED)
	_text(331, 86, weapon.get("name", "Starter blade"), PALE)
	if shield.is_empty():
		_text(331, 108, "GRIP", MUTED)
		_text(331, 122, "TWO HANDED" if ITEMS.two_handed(CLASSES.WEAPONS[selected]) else "ONE HANDED", PALE)
	else:
		_text(331, 108, "SHIELD", MUTED)
		_text(331, 122, shield.name, PALE)
	draw_rect(Rect2(234, 150, 216, 1), EDGE)
	_frame(Rect2(235, 159, 16, 16), GOLD, INK)
	_text(240, 171, "V", GOLD)
	_text(259, 171, ARTS.ACTIONS[selected], AQUA)
	_text(369, 171, "%.1fS COOLDOWN" % ARTS.COOLDOWNS[selected], MUTED)
	var line := ""
	var y := 189
	for word in str(ARTS.DESCRIPTIONS[selected]).split(" ", false):
		if line.length() + word.length() + 1 > 35:
			_text(235, y, line)
			y += 13
			line = ""
		line = word if line.is_empty() else line + " " + word
	_text(235, y, line)
