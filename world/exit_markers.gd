extends Node2D

const CATALOG := preload("res://world/island_catalog.gd")
var coord := CATALOG.START

func configure(sector: Vector2i) -> void:
	coord = sector
	queue_redraw()

func _draw() -> void:
	for side: Vector2i in CATALOG.DIRECTIONS:
		if not CATALOG.contains(coord + side):
			continue
		var mid := CATALOG.SIZE / 2.0
		var at := Vector2(18, mid.y) if side == Vector2i.LEFT else Vector2(CATALOG.SIZE.x - 18, mid.y) if side == Vector2i.RIGHT else Vector2(mid.x, 18) if side == Vector2i.UP else Vector2(mid.x, CATALOG.SIZE.y - 18)
		draw_set_transform(at, Vector2(side).angle(), Vector2.ONE)
		draw_rect(Rect2(-7, -13, 14, 26), Color("#374e4b"))
		draw_rect(Rect2(-6, -12, 12, 24), Color("#718477"))
		var gold := Color("#ebd99b")
		draw_rect(Rect2(-4, -1, 7, 2), gold)
		draw_rect(Rect2(0, -4, 2, 8), gold)
		draw_rect(Rect2(2, -2, 2, 4), gold)
		draw_rect(Rect2(-2, -7, 4, 2), gold)
		draw_rect(Rect2(-2, 5, 4, 2), gold)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
