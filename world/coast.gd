extends Node2D

const CATALOG := preload("res://world/island_catalog.gd")
var coord := Vector2i.ZERO

func configure(sector: Vector2i) -> void:
	coord = sector
	queue_redraw()

static func shore_width(side: Vector2i, t: float, sector: Vector2i = Vector2i.ZERO) -> float:
	var phase := 0.0 if side == Vector2i.LEFT else 1.7 if side == Vector2i.RIGHT else 3.4 if side == Vector2i.UP else 5.1
	phase += sector.x * 2.7 + sector.y * 1.6
	return 190.0 + 80.0 * sin(t * 0.006 + phase) + 40.0 * sin(t * 0.016 + phase) + 16.0 * sin(t * 0.035)

static func edge_point(side: Vector2i, t: float, depth: float) -> Vector2:
	if side == Vector2i.LEFT: return Vector2(depth, t)
	if side == Vector2i.RIGHT: return Vector2(CATALOG.SIZE.x - depth, t)
	if side == Vector2i.UP: return Vector2(t, depth)
	return Vector2(t, CATALOG.SIZE.y - depth)

static func edge_polygon(side: Vector2i, extra: float, sector: Vector2i = Vector2i.ZERO) -> PackedVector2Array:
	var length := CATALOG.SIZE.y if side.x != 0 else CATALOG.SIZE.x
	var points := PackedVector2Array([edge_point(side, 0, -32)])
	for t in range(0, int(length) + 1, 8):
		var depth := snappedf(shore_width(side, t, sector) + extra, 2.0)
		points.append(edge_point(side, t, depth))
		if t < length:
			points.append(edge_point(side, t + 8, depth))
	points.append(edge_point(side, length, -32))
	return points

static func is_coastal(pos: Vector2, sector: Vector2i, margin: float = 0.0) -> bool:
	for side: Vector2i in CATALOG.DIRECTIONS:
		if CATALOG.contains(sector + side):
			continue
		var t := pos.y if side.x != 0 else pos.x
		var d := pos.x if side == Vector2i.LEFT else CATALOG.SIZE.x - pos.x if side == Vector2i.RIGHT else pos.y if side == Vector2i.UP else CATALOG.SIZE.y - pos.y
		if d < shore_width(side, t, sector) + margin:
			return true
	return false

func _draw() -> void:
	for side: Vector2i in CATALOG.DIRECTIONS:
		if CATALOG.contains(coord + side):
			continue
		for layer in [
			[13.0, Color("#bdab78")], [8.0, Color("#80b4a0")],
			[3.0, Color("#43969a")], [-16.0, Color("#307f90")],
			[-38.0, Color("#286a80")]
		]:
			draw_colored_polygon(edge_polygon(side, layer[0], coord), layer[1])
		var length := CATALOG.SIZE.y if side.x != 0 else CATALOG.SIZE.x
		for t in range(18, int(length), 31):
			var width := shore_width(side, t, coord)
			for d in range(10, int(width - 25), 27):
				var p := edge_point(side, t + (d * 3) % 11, d).round()
				draw_rect(Rect2(p, Vector2(8 + t % 7, 2)), Color("#5398a3"))
