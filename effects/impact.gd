extends Node2D

var lifetime := 0.26
var age := 0.0
var sparks: Array[Vector2] = []
var tint := Color("#f3d28a")
var burst := false

func configure(color: Color, large: bool = false) -> void:
	tint = color
	burst = large
	lifetime = 0.48 if large else 0.26
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x * 17 + position.y * 31) + (71 if large else 13)
	sparks.clear()
	for i in range(14 if large else 8):
		var angle := TAU * float(i) / float(14 if large else 8) + rng.randf_range(-0.2, 0.2)
		sparks.append(Vector2.RIGHT.rotated(angle) * rng.randf_range(18, 46 if large else 30))
	queue_redraw()

func _process(delta: float) -> void:
	age += delta
	if age >= lifetime:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var progress := clampf(age / lifetime, 0, 1)
	if progress < 0.35:
		var radius := 3 + int(progress * (35 if burst else 20))
		draw_rect(Rect2(-radius, -1, radius * 2, 2), Color("#fff1c8"))
		draw_rect(Rect2(-1, -radius, 2, radius * 2), Color("#fff1c8"))
	for i in range(sparks.size()):
		var p := (sparks[i] * (age * (1.7 if burst else 1.4)) + Vector2(0, age * age * 32)).round()
		var size := 3 if burst and progress < 0.5 else 2 if progress < 0.75 else 1
		draw_rect(Rect2(p, Vector2(size, size)), tint if i % 2 else Color("#fff1c8"))
