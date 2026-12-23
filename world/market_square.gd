extends Node2D

# Irregular stonework links the stalls to the landmark and the old road.
const STONES := ["#b89572", "#c5a17c", "#c1a17f", "#c4a682", "#b69875", "#b59b7b"]
const PETALS := ["#feb784", "#f7de8e", "#d5807c", "#e7b6cb"]
var market_seed := 0

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = market_seed
	for y in range(-76, 80, 6):
		var span := int(sqrt(maxf(0, 1.0 - pow(float(y) / 80, 2))) * 152)
		for x in range(-span + rng.randi_range(-5, 6), span, 12):
			if abs(x) > span - 16 and rng.randf() < 0.4:
				continue
			var stone := Color(STONES[rng.randi_range(0, STONES.size() - 1)])
			draw_rect(Rect2(x, y, 12, 6), Color("#967b61"))
			draw_rect(Rect2(x, y, 11, 5), stone)
			draw_rect(Rect2(x + 1, y, 8, 1), stone.lightened(0.13))
			if rng.randf() < 0.34:
				draw_rect(Rect2(x + 7, y + 3, 2, 1), stone.darkened(0.13))
	# Rings of sandstone and a compass inlay at the center.
	for radius: int in [38, 34, 20, 15]:
		var color := Color("#856d59") if radius in [38, 20] else Color("#d6b58a")
		for i in range(120):
			var p := (Vector2(cos(i * TAU / 120.0), sin(i * TAU / 120.0) * 0.62) * radius).round()
			draw_rect(Rect2(p, Vector2(2, 2)), color)
	for i in range(-12, 13):
		var w := maxi(1, 5 - abs(i))
		draw_rect(Rect2(i, -w, 1, w * 2), Color("#8d745e"))
		draw_rect(Rect2(-w, i, w * 2, 1), Color("#8d745e"))
	for side in [-1, 1]:
		for bed: Vector2 in [Vector2(146 * side, -54), Vector2(91 * side, 53)]:
			var size := Vector2(47, 13)
			draw_rect(Rect2(bed - size / 2, size), Color("#574735"))
			draw_rect(Rect2(bed + Vector2(-22, -6), Vector2(44, 8)), Color("#825b43"))
			draw_rect(Rect2(bed + Vector2(-22, 3), Vector2(44, 2)), Color("#ba8459"))
			for j in range(21):
				var at := bed + Vector2(rng.randi_range(-20, 19), rng.randi_range(-9, -2))
				draw_rect(Rect2(at, Vector2(3, 4)), Color("#3d6046"))
				draw_rect(Rect2(at - Vector2(2, 1), Vector2(3, 3)), Color("#779848"))
				if j % 2:
					draw_rect(Rect2(at - Vector2(0, 3), Vector2(3, 3)), Color(PETALS[rng.randi_range(0,3)]))
					draw_rect(Rect2(at - Vector2(-1, 2), Vector2.ONE), Color("#fff1ac"))
		# A pair of pennant strings frame the main street.
		for i in range(62):
			var p := Vector2((36 + i) * side, -84 + round(sin(i * PI / 61) * 9))
			draw_rect(Rect2(p, Vector2(1, 2)), Color("#694b3b"))
			if i % 12 == 5:
				var tint := Color("#db7864") if i % 24 == 5 else Color("#76c3bd")
				draw_rect(Rect2(p + Vector2(-3, 2), Vector2(7, 5)), tint)
				draw_rect(Rect2(p + Vector2(-2, 7), Vector2(5, 2)), tint)
				draw_rect(Rect2(p + Vector2(-1, 9), Vector2(3, 2)), tint)
				draw_rect(Rect2(p + Vector2(-3, 2), Vector2(7, 1)), Color("#ffd689"))
		for xx in [36, 97]:
			var x: int = xx * side
			draw_rect(Rect2(x - 2, -89, 5, 24), Color("#58443b"))
			draw_rect(Rect2(x - 1, -87, 2, 20), Color("#ab744c"))
			draw_rect(Rect2(x - 3, -89, 7, 4), Color("#efbd6e"))

