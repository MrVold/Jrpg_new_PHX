extends Node2D

const CATALOG := preload("res://world/island_catalog.gd")
const COAST := preload("res://world/coast.gd")
const VIEW := Vector2(456, 211)
const TILE := Vector2(46, 29)
const EXTENT := TILE * Vector2(CATALOG.DIMENSIONS)
const SEA := Color("#24576e")
const GOLD := Color("#f0ca82")
var current := CATALOG.START
var selected := CATALOG.START
var hero := CATALOG.START_POSITION
var visited: Dictionary = {}
var points: Dictionary = {}
var secrets: Dictionary = {}
var zoom := 1.0
var pan := Vector2.ZERO
var dragging := false
var drag_start := Vector2.ZERO
var last_mouse := Vector2.ZERO
var moved := false
var waves: Array[Vector2] = []
var sectors: Dictionary = {}
var coastlines: Dictionary = {}

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1907
	for y in range(CATALOG.DIMENSIONS.y):
		for x in range(CATALOG.DIMENSIONS.x):
			var coord := Vector2i(x, y)
			if not CATALOG.contains(coord):
				continue
			sectors[coord] = CATALOG.sector(coord)
			coastlines[coord] = []
			for side: Vector2i in CATALOG.DIRECTIONS:
				if CATALOG.contains(coord + side):
					continue
				for band in [[20.0, Color("#cfb581")], [3.0, Color("#56a8a5")], [-26.0, SEA]]:
					var edge := PackedVector2Array()
					var length := CATALOG.SIZE.y if side.x else CATALOG.SIZE.x
					edge.append(COAST.edge_point(side, 0, -2))
					for t in range(0, int(length) + 1, 32):
						edge.append(COAST.edge_point(side, t, COAST.shore_width(side, t, coord) + band[0]))
					edge.append(COAST.edge_point(side, length, -2))
					coastlines[coord].append([edge, band[1]])
	for i in range(240):
		waves.append(Vector2(rng.randf_range(0, VIEW.x), rng.randf_range(0, VIEW.y)).round())

func set_data(sector: Vector2i, discovered: Dictionary, position_in_sector: Vector2,
		known_points: Dictionary, known_secrets: Dictionary) -> void:
	current = sector
	selected = sector
	visited = discovered
	points = known_points
	secrets = known_secrets
	hero = position_in_sector
	zoom = 1.0
	pan = Vector2.ZERO
	dragging = false
	queue_redraw()

func origin() -> Vector2:
	return VIEW / 2.0 - EXTENT * zoom / 2.0 + pan

func sector_rect(coord: Vector2i) -> Rect2:
	return Rect2(origin() + Vector2(coord) * TILE * zoom, TILE * zoom)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW), SEA)
	for p: Vector2 in waves:
		draw_rect(Rect2(p, Vector2(5, 1)), Color("#326d82"))
		draw_rect(Rect2(p + Vector2(3, 2), Vector2(3, 1)), Color("#2c6279"))
	# Compass rose in the ocean margin.
	var compass := Vector2(19, 25)
	draw_rect(Rect2(compass + Vector2(-1, -8), Vector2(2, 16)), GOLD)
	draw_rect(Rect2(compass + Vector2(-6, -1), Vector2(12, 2)), GOLD)
	draw_rect(Rect2(compass + Vector2(-3, -3), Vector2(6, 6)), Color("#e8d5a2"))
	for y in range(CATALOG.DIMENSIONS.y):
		for x in range(CATALOG.DIMENSIONS.x):
			var coord := Vector2i(x, y)
			if not CATALOG.contains(coord):
				continue
			var rect := sector_rect(coord)
			var data: Dictionary = sectors[coord]
			draw_set_transform(rect.position + Vector2(rect.size.x if data.flip_x else 0, rect.size.y if data.flip_y else 0),
				0.0, Vector2(-1 if data.flip_x else 1, -1 if data.flip_y else 1))
			draw_texture_rect(data.thumbnail, Rect2(Vector2.ZERO, rect.size), false)
			draw_set_transform(Vector2.ZERO)
	for y in range(CATALOG.DIMENSIONS.y):
		for x in range(CATALOG.DIMENSIONS.x):
			var coord := Vector2i(x, y)
			if not CATALOG.contains(coord):
				continue
			var rect := sector_rect(coord)
			var scale := rect.size / CATALOG.SIZE
			draw_set_transform(rect.position, 0, scale)
			for band: Array in coastlines[coord]:
				draw_colored_polygon(band[0], band[1])
			draw_set_transform(Vector2.ZERO)
			if not visited.has(coord):
				draw_rect(rect, Color("#24354140"))
			var data: Dictionary = sectors[coord]
			var landmark: Vector2 = rect.position + Vector2(data.layout.center) * scale
			if coord in CATALOG.MARKETS:
				_market((landmark + Vector2(0, 120) * scale).round())
			elif zoom > 1.2:
				_map_landmark(landmark.round(), data.layout.landmark)
			if points.has(coord) and zoom >= 2.0:
				for structure: Dictionary in points[coord].structures:
					var marker: Vector2 = rect.position + Vector2(structure.pos) * scale
					_map_structure(marker.round(), int(structure.kind))
			if secrets.has(coord):
				var secret: Vector2 = rect.position + Vector2(secrets[coord]) * scale
				draw_rect(Rect2(secret.round() - Vector2(2, 2), Vector2(4, 4)), Color("#d69bea"))
			if coord == selected:
				draw_rect(rect.grow(-1), GOLD, false, 2.0)
			if coord == current:
				var p := rect.position + hero * scale
				draw_circle(p, 4.0, Color("#202b38"))
				draw_circle(p, 2.5, Color("#f5dd9a"))

func _market(p: Vector2) -> void:
	draw_rect(Rect2(p + Vector2(-4, -2), Vector2(9, 6)), Color("#263745"))
	draw_rect(Rect2(p + Vector2(-3, -3), Vector2(7, 2)), Color("#263745"))
	draw_rect(Rect2(p + Vector2(-3, -1), Vector2(7, 2)), Color("#ff925c"))
	draw_rect(Rect2(p + Vector2(-2, -2), Vector2(5, 1)), Color("#ffd089"))
	for x in [-2, 1]:
		draw_rect(Rect2(p + Vector2(x, 1), Vector2(2, 2)), Color("#ffe4a0"))

func _map_landmark(p: Vector2, kind: String) -> void:
	var ink := Color("#344957")
	var light := Color("#e3bf7b")
	draw_rect(Rect2(p + Vector2(-3, 0), Vector2(7, 3)), ink)
	if kind in ["tower", "spire", "crystal"]:
		draw_rect(Rect2(p + Vector2(-2, -4), Vector2(4, 5)), ink)
		draw_rect(Rect2(p + Vector2(-1, -3), Vector2(2, 4)), light)
		draw_rect(Rect2(p + Vector2(0, -5), Vector2(1, 2)), light)
	else:
		draw_rect(Rect2(p + Vector2(-3, -3), Vector2(7, 3)), ink)
		draw_rect(Rect2(p + Vector2(-2, -3), Vector2(5, 1)), light)

func _map_structure(p: Vector2, kind: int) -> void:
	draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 2)), Color("#344957"))
	draw_rect(Rect2(p + Vector2(-1, -1), Vector2(3, 1)), Color("#e8d8a8"))
	if kind in [0, 3]:
		draw_rect(Rect2(p + Vector2(0, -2), Vector2(1, 1)), Color("#e8d8a8"))

func input_event(event: InputEvent, local_mouse: Vector2) -> bool:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_change_zoom(1.35, local_mouse)
			return true
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_change_zoom(1.0 / 1.35, local_mouse)
			return true
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragging = true
				drag_start = local_mouse
				last_mouse = local_mouse
				moved = false
			else:
				if dragging and not moved:
					_select_at(local_mouse)
				dragging = false
			return true
	if event is InputEventMouseMotion and dragging:
		if local_mouse.distance_to(drag_start) > 4:
			moved = true
		if moved:
			pan += local_mouse - last_mouse
			_limit_pan()
			queue_redraw()
		last_mouse = local_mouse
		return true
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_EQUAL, KEY_PLUS: _change_zoom(1.35, VIEW / 2.0)
			KEY_MINUS: _change_zoom(1.0 / 1.35, VIEW / 2.0)
			KEY_HOME:
				selected = current
				zoom = 1
				pan = Vector2.ZERO
				queue_redraw()
			KEY_LEFT, KEY_A: _select_direction(Vector2i.LEFT)
			KEY_RIGHT, KEY_D: _select_direction(Vector2i.RIGHT)
			KEY_UP, KEY_W: _select_direction(Vector2i.UP)
			KEY_DOWN, KEY_S: _select_direction(Vector2i.DOWN)
			_: return false
		return true
	return false

func _select_at(point: Vector2) -> void:
	var coord := Vector2i(((point - origin()) / (TILE * zoom)).floor())
	if CATALOG.contains(coord):
		selected = coord
		queue_redraw()

func _select_direction(direction: Vector2i) -> void:
	var next := selected + direction
	if CATALOG.contains(next):
		selected = next
		var center := sector_rect(selected).get_center()
		var safe := Rect2(Vector2(15, 15), VIEW - Vector2(30, 30))
		if not safe.has_point(center):
			pan += VIEW / 2.0 - center
			_limit_pan()
		queue_redraw()

func _change_zoom(factor: float, anchor: Vector2) -> void:
	var before := (anchor - origin()) / (TILE * zoom)
	zoom = clampf(zoom * factor, 1.0, 5.0)
	pan = anchor - VIEW / 2.0 + EXTENT * zoom / 2.0 - before * TILE * zoom
	_limit_pan()
	queue_redraw()

func _limit_pan() -> void:
	var limit := ((EXTENT * zoom - VIEW) / 2.0 + Vector2(16, 16)).max(Vector2.ZERO)
	pan = pan.clamp(-limit, limit)
