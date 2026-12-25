extends Node2D

const ON_SCREEN := preload("res://effects/on_screen.gd")
@export var entrance_id := 0
var mountain := false
var revealed := false
var time := 0.0
const INK := Color("#243440")
const RUNE := Color("#91f5dd")

func reveal() -> void:
	revealed = true
	queue_redraw()

func _ready() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	add_child(body)
	for x in [-23, 23]:
		var shape := RectangleShape2D.new()
		shape.size = Vector2(12, 14)
		var collision := CollisionShape2D.new()
		collision.shape = shape
		collision.position = Vector2(x, 0)
		body.add_child(collision)

func can_enter(position_in_world: Vector2) -> bool:
	return revealed and global_position.distance_to(position_in_world) < 44.0

func _process(delta: float) -> void:
	time += delta
	if ON_SCREEN.near_view(self):
		queue_redraw()

func _brick(x: int, y: int, w: int, h: int) -> void:
	draw_rect(Rect2(x, y, w, h), INK)
	draw_rect(Rect2(x + 1, y + 1, w - 2, h - 2), Color("#5d727c"))
	draw_rect(Rect2(x + 1, y + 1, w - 3, 2), Color("#a3aea6"))
	draw_rect(Rect2(x + w - 3, y + 3, 2, h - 4), Color("#425360"))

func _draw() -> void:
	if mountain:
		for side in [-1, 1]:
			for row in 5:
				_brick(side * 23 - 7, -row * 6, 14, 7)
		if revealed:
			for row in 7:
				var span := 17 - row
				_brick(-span, 6 - row * 5, span * 2, 6)
			for i in 4:
				draw_rect(Rect2(-1-i*2,-39+i*2,3+i*4,2), RUNE)
			draw_rect(Rect2(-2,-31,5,5), RUNE)
		return
	draw_rect(Rect2(-32, -4, 64, 12), Color("#274737a0"))
	draw_rect(Rect2(-26, 6, 52, 4), Color("#274737a0"))
	if revealed:
		for i in range(6):
			draw_rect(Rect2(-20 + i, -33 - i * 2, 40 - i * 2, 36 + i * 2), Color("#151b2d"))
		for i in range(6):
			draw_rect(Rect2(-17 + i, 4 - 4 * i, 34 - 2 * i, 3), Color("#778598").darkened(i * 0.115))
		for y in range(-38, 0, 8):
			_brick(-29, y, 13, 9)
			_brick(16, y, 13, 9)
		for side in [-1, 1]:
			_brick(side * 22 - 9, -38, 18, 8)
			_brick(side * 17 - 8, -45, 16, 9)
			_brick(side * 9 - 7, -50, 14, 9)
			draw_rect(Rect2(side * 22 - 1, -24, 2, 11), RUNE)
			draw_rect(Rect2(side * 22 - 3, -21, 6, 2), RUNE)
		_brick(-7, -53, 14, 14)
		draw_rect(Rect2(-4, -48, 8, 4), RUNE)
		draw_rect(Rect2(-2, -50, 4, 8), RUNE)
		draw_rect(Rect2(-1, -47, 2, 2), INK)
	else:
		_brick(-28, -12, 14, 13)
		_brick(14, -18, 14, 19)
		_brick(15, -23, 11, 6)
		for i in range(4):
			draw_rect(Rect2(-14 + i * 2, 4 - i * 3, 28 - i * 4, 2), Color("#577267"))
		draw_rect(Rect2(19, -15, 3, 8), RUNE)
	for side in [-1, 1]:
		_brick(side * 23 - 9, -5, 18, 10)
		for i in range(4):
			var x: int = side * (21 + i * 3)
			draw_rect(Rect2(x, -6 - i % 2, 4, 4 + i), Color("#426b4c"))
			draw_rect(Rect2(x, -7 - i % 2, 4, 2), Color("#88a758"))
	for i in range(6):
		var phase := fmod(time * 0.6 + i * 0.37, 1.0)
		var at := Vector2(round(sin(i * 3.8 + phase) * 13), -5 - round(phase * 28))
		draw_rect(Rect2(at, Vector2(2, 2)), Color(RUNE, 1.0 - phase))

