extends Control

# A static pixel landscape. The menu draws the moving lights and hero above it.
const MOON := Vector2(338, 58)
const NIGHT := Color("#121f38")
const ROCK := Color("#1e304b")
const PINE := Color("#13283b")
const LIGHT := Color("#ffce83")
var rng := RandomNumberGenerator.new()

func _box(x: int, y: int, w: int, h: int, tint: Color) -> void:
	draw_rect(Rect2(x, y, w, h), tint)

func _disc(center: Vector2, radius: int, tint: Color) -> void:
	for y in range(-radius, radius + 1):
		var half := floori(sqrt(radius * radius - y * y))
		_box(int(center.x) - half, int(center.y) + y, half * 2 + 1, 1, tint)

func _pine(x: int, y: int, h: int, tint: Color) -> void:
	_box(x, y - h, 2, h, tint)
	for j in range(2, h - 2, 2):
		var span := 1 + int(j * 0.21) - ((j / 2) % 4)
		span = maxi(1, span)
		_box(x - span, y - h + j, 2 * span + 1, 2, tint)
		if span > 3:
			_box(x - span - 1, y - h + j + 2, 2, 1, tint)
			_box(x + span, y - h + j + 2, 2, 1, tint)

func _ridge(points: Array, bottom: int, tint: Color, trees: int) -> void:
	for i in range(0, points.size() - 2, 2):
		var x0: int = points[i]
		var x1: int = points[i + 2]
		for x in range(x0, x1, 2):
			var t := float(x - x0) / (x1 - x0)
			var y := roundi(lerpf(points[i + 1], points[i + 3], t) + 1.8 * sin(x * 0.2) + rng.randf_range(-1, 1))
			_box(x, y, 2, maxi(1, bottom - y), tint)
			if trees and rng.randf() < 0.48:
				_pine(x, y + 4, rng.randi_range(5, trees), tint)

func _tower(x: int, base: int, h: int, w: int, flag: bool) -> void:
	var y := base - h
	_box(x - w, y, w * 2, h, ROCK)
	_box(x - w, y, w, h, Color("#39506b"))
	_box(x - w - 1, y, 2 * w + 2, 3, NIGHT)
	for row in range(y + 5, base - 4, 9):
		_box(x - w + 2, row, 2, 4, LIGHT if rng.randf() > 0.35 else NIGHT)
		_box(x + 1, row, 2, 4, NIGHT)
	for i in range(w * 2 + 5):
		var width := int(pow(1.0 - float(i) / (w * 2 + 5), 1.42) * (w + 3))
		_box(x - width, y - i, width * 2 + 1, 1, NIGHT)
		_box(x - width, y - i, 1, 1, Color("#8f778a"))
	if flag:
		y -= w * 2 + 5
		_box(x, y - 10, 1, 12, NIGHT)
		_box(x + 1, y - 9, 8, 4, Color("#bd5e65"))
		_box(x + 9, y - 8, 5, 3, Color("#f09373"))
		_box(x, y - 11, 1, 2, LIGHT)

func _draw() -> void:
	rng.seed = 875
	for y in range(0, 152, 2):
		var shade := Color("#152444").lerp(Color("#485383"), float(y) / 86.0) if y < 86 else Color("#485383").lerp(Color("#ec9686"), float(y - 86) / 65.0)
		_box(0, y, 480, 2, shade)
	for i in range(163):
		var x := rng.randi_range(0, 479)
		var y := rng.randi_range(1, 112)
		_box(x, y, 1, 1, Color("#fbead6") if i % 4 == 0 else Color("#8997b8"))
		if i % 19 == 0:
			_box(x - 1, y, 3, 1, Color("#f7d8af"))
			_box(x, y - 1, 1, 3, Color("#f7d8af"))
	for r: int in [71, 57, 48, 41, 36]:
		_disc(MOON, r, Color("#f7dba411"))
	_disc(MOON, 32, Color("#f9d697"))
	_disc(MOON + Vector2(0, -1), 31, Color("#fff1c8"))
	for i in range(25):
		var p := Vector2(rng.randi_range(-26, 26), rng.randi_range(-26, 26))
		if p.length() < 25:
			_disc(MOON + p, rng.randi_range(1, 5), Color("#f8dea276"))
	for cloud: Vector2 in [Vector2(12, 104), Vector2(194, 89), Vector2(264, 74), Vector2(346, 91), Vector2(398, 51), Vector2(274, 117)]:
		for i in range(16):
			var offset := rng.randi_range(-26, 51)
			var y := int(cloud.y) + rng.randi_range(-3, 5)
			_box(int(cloud.x) + offset, y, rng.randi_range(10, 52), 2, Color("#f5af973f"))
		_box(int(cloud.x), int(cloud.y + 6), 62, 1, Color("#f7be9670"))
	_ridge([0,105,48,125,124,91,190,126,236,99,274,127,298,114,336,139,366,125,412,95,480,63], 152, Color("#665879"), 0)
	_ridge([0,104,72,114,112,137,156,119,208,139,242,121,286,141,314,147,348,150,392,126,442,134,480,110], 152, Color("#424b70"), 9)
	for y in range(152, 270, 2):
		_box(0, y, 480, 2, Color("#667aa0").lerp(Color("#193b54"), minf(1, (y - 152) / 75.0)))
	for i in range(640):
		_box(rng.randi_range(0, 478), rng.randi_range(152, 255), rng.randi_range(2, 18), 1, Color("#9fc5d238"))
	for y in range(152, 235, 2):
		var span := rng.randi_range(6, 25 + int((y - 152) / 4))
		_box(337 - span, y, span * 2, 1, Color("#ffe4ac69"))
		_box(rng.randi_range(315, 340), y, rng.randi_range(8, 26), 1, Color("#fff0bcac"))
	# A cliffside keep and its lanterns across the strait.
	_tower(402, 151, 51, 7, true)
	_tower(423, 142, 64, 6, false)
	_tower(388, 152, 32, 5, false)
	_tower(412, 153, 37, 5, true)
	_tower(441, 146, 34, 7, false)
	_ridge([348,165,366,158,380,144,394,136,414,132,438,129,480,103], 166, ROCK, 11)
	for i in range(22):
		var x := rng.randi_range(378, 475)
		var y := rng.randi_range(141, 160)
		_box(x, y, 2, 2, LIGHT)
		_box(x, 167 + (y % 9), 4, 1, Color("#efad7c80"))
	_ridge([0,98,80,113,154,144,202,139,240,157,294,173], 174, Color("#2a405d"), 17)
	_ridge([0,121,76,151,154,156,232,189,268,203,312,202,354,215,414,238,480,218], 270, Color("#182b41"), 0)
	_ridge([0,165,92,190,196,211,228,209,272,214,318,212,350,223,410,238,480,232], 270, NIGHT, 0)
	for i in range(36):
		var x := rng.randi_range(0, 239)
		_pine(x, 213, rng.randi_range(27, 105) - int(x * 0.1), PINE)
	for x in range(218, 350, 2):
		var y := 210 + int(absf(x - 305) * 0.15) + rng.randi_range(-1, 1)
		y += maxi(0, 262 - x) / 3 + maxi(0, x - 330) / 2
		_box(x, y - 9, 2, 15, Color("#254954"))
		_box(x, y - 11, 2, 2, Color("#5d8c79"))
		_box(x, y + 6, 2, rng.randi_range(1, 10), Color("#1c374a"))
		if rng.randf() < 0.29:
			_box(x, y - 15, 1, 5, Color("#61a58a"))
			_box(x, y - 15, 2, 2, LIGHT)
	for i in range(24):
		var x := rng.randi_range(190, 258)
		_pine(x, 236, rng.randi_range(15, 43), NIGHT)
	for x in range(398, 490, 6):
		_pine(x, 258, rng.randi_range(20, 52) + int((x - 398) * 0.73), PINE)
	for x in range(0, 482, 4):
		_pine(x, 275, rng.randi_range(10, 34), Color("#101d32"))

