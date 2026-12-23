extends Node2D

const GEO := preload("res://world/sector_geometry.gd")
var motes: Array[Vector2] = []
var butterflies: Array[Vector2] = []
var lakes: Array = []
var river: Array = []
var elapsed := 0.0
var refresh := 0.0

func configure(layout: Dictionary) -> void:
	lakes = layout.lakes
	river = layout.river
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(layout.name)) + 1924
	motes.clear()
	butterflies.clear()
	for i in range(160):
		var p := Vector2(rng.randf_range(70, 2490), rng.randf_range(70, 1594))
		if not GEO.water_at(p, layout, 8):
			motes.append(p)
			if i % 5 == 0:
				butterflies.append(p)
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	refresh += delta
	if refresh >= 0.08:
		refresh = 0.0
		queue_redraw()

func _draw() -> void:
	for i in range(motes.size()):
		var phase := elapsed * 1.4 + float(i) * 2.3
		if sin(phase) > 0.55:
			var p := (motes[i] + Vector2(sin(phase * 0.7) * 7, cos(phase) * 5)).round()
			draw_rect(Rect2(p, Vector2(2, 1)), Color("#e6d994"))
	for lake: Vector4 in lakes:
		for i in range(8):
			var phase := elapsed * 1.5 + float(i) * 1.7
			if sin(phase) > 0.15:
				var p := Vector2(lake.x + ((i * 37) % 13 - 6) * lake.z / 9.0,
					lake.y + ((i * 19) % 9 - 4) * lake.w / 6.0).round()
				draw_rect(Rect2(p, Vector2(5, 1)), Color("#80b4b1"))
	for i in range(butterflies.size()):
		var phase := elapsed * 2.4 + float(i) * 2.1
		var p := (butterflies[i] + Vector2(sin(phase) * 12, cos(phase * 0.8) * 7)).round()
		var spread := 2 if int(elapsed * 12 + i) % 2 == 0 else 1
		draw_rect(Rect2(p + Vector2(-spread - 1, -2), Vector2(spread, 2)), Color("#e6bc76"))
		draw_rect(Rect2(p + Vector2(1, -2), Vector2(spread, 2)), Color("#f3d9a1"))
		draw_rect(Rect2(p, Vector2(1, 2)), Color("#574457"))
	for segment in range(maxi(0, river.size() - 1)):
		for i in range(3):
			if sin(elapsed * 1.8 + segment * 2 + i * 1.7) > 0.4:
				var p: Vector2 = river[segment].lerp(river[segment + 1], float(i + 1) / 4.0)
				draw_rect(Rect2(p.round(), Vector2(5, 1)), Color("#80b4b1"))
