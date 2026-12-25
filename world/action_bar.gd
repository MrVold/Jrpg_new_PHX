extends Control

const ARTS := preload("res://player/class_arts.gd")
const TREE := preload("res://player/character_panel.gd")
const FONT := preload("res://art/pixel.fnt")
const KEYS := ["V", "F", "R", "G"]
const COLORS := [Color("#ffce78"), Color("#ff9a79"), Color("#78e2cf"), Color("#d0abff")]
const INK := Color("#132334")
var hero
var visible_slots := []
var last_state := []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(480, 270)

func _process(_delta: float) -> void:
	if not visible or not is_instance_valid(hero):
		return
	var p = hero.progression
	var state := [hero.class_id, p.skills[0], p.skills[3], p.skills[12], hero.art_left,
		hero.cyclone_left, hero.dash_left, hero.dispel_left, hero.arts.active > 0, hero.dash_time > 0]
	if state != last_state:
		last_state = state
		visible_slots = [0]
		for i in range(1, 4):
			if state[i]:
				visible_slots.append(i)
		queue_redraw()

func _label(x: int, y: int, message: String, tint: Color) -> void:
	draw_string(FONT, Vector2(x, y), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, tint)

func _draw() -> void:
	if last_state.is_empty() or hero.class_id < 0:
		return
	var role: int = hero.class_id
	var names := [ARTS.ACTIONS[role], "CYCLONE", "DASH", "DISPEL"]
	var durations := [ARTS.COOLDOWNS[role], hero.PROGRESSION.COOLDOWNS[0], hero.PROGRESSION.COOLDOWNS[1], hero.PROGRESSION.DISPEL_CD]
	var icons := [[1, 3, 7, 2, 4, 10, 5][role], 0, 3, 12]
	var x := 240
	for i in visible_slots:
		x -= 20 + names[i].length() * 3
	for i in visible_slots:
		var w: int = 36 + names[i].length() * 6
		var left: float = last_state[i + 4]
		var color: Color = COLORS[i]
		var busy: bool = last_state[9] or (last_state[8] and role != 5)
		var ready := left <= 0 and not busy
		var rect := Rect2(x + 2, 237, w, 28)
		draw_rect(rect.grow(1), INK)
		draw_rect(rect, color if ready else Color("#557280"))
		draw_rect(rect.grow(-1), Color("#1e3445"))
		var center := Vector2(x + 16, 251)
		draw_circle(center, 11, INK)
		draw_arc(center, 10, 0, TAU, 28, Color("#446071"), 2)
		if left > 0:
			# Fill clockwise from noon as the action recharges.
			var fill := clampf(1.0 - left / float(durations[i]), 0, 1)
			draw_arc(center, 10, -PI / 2, TAU * fill - PI / 2, 28, color, 2)
			_label(x + 13, 255, str(ceili(left)), Color.WHITE)
		else:
			if ready:
				draw_arc(center, 10, 0, TAU, 28, color, 1)
			var rows: Array = TREE.GLYPHS[icons[i]]
			for r in 9:
				for c in 9:
					if rows[r] & (256 >> c):
						draw_rect(Rect2(x + 12 + c, 247 + r, 1, 1), color)
		_label(x + 32, 248, KEYS[i], color)
		_label(x + 32, 260, names[i], Color("#fff1cc") if ready else Color("#9cb3b7"))
		x += w + 4

