extends Node2D

## Ground-contact anchor. Add under a Y-sorted world node.
@export_enum("Watchtower", "Shrine", "Buried Gate", "Cottage", "Well", "Waystone") var kind := 0
const INK := Color("#344957")
const DARK := Color("#526976")
const STONE := Color("#72838a")
const LIGHT := Color("#a0aaa0")
const MOSS := Color("#53845a")
const GOLD := Color("#c8a46d")
const GLOW := Color("#8ad4c5")
const WOOD := Color("#684b3e")
const ROOF := Color("#78536a")

func _ready() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	add_child(body)
	var dimensions := [Vector2(42, 18), Vector2(26, 12), Vector2(58, 14),
		Vector2(58, 24), Vector2(28, 16), Vector2(20, 12)]
	var shape := RectangleShape2D.new()
	shape.size = dimensions[clampi(kind, 0, 5)]
	var col := CollisionShape2D.new()
	col.shape = shape
	body.add_child(col)

func _r(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)

func _base(w: float) -> void:
	_r(-w / 2 - 3, -5, w + 6, 12, INK)
	_r(-w / 2, -7, w, 10, STONE)
	_r(-w / 2 + 2, -7, w - 4, 2, LIGHT)
	for x in range(int(-w / 2 + 8), int(w / 2), 9):
		_r(x, -4, 1, 6, DARK)

func _masonry(x: int, y: int, w: int, h: int) -> void:
	_r(x, y, w, h, INK)
	for yy in range(y + 1, y + h - 2, 7):
		_r(x + 1, yy, w - 2, 5, STONE if yy % 3 else DARK)
		_r(x + 2, yy, w - 5, 1, LIGHT)
		_r(x + int(w / 2) + (2 if yy % 2 else -3), yy + 1, 1, 4, DARK)

func _draw() -> void:
	match kind:
		0: # Watchtower
			_base(44)
			_masonry(-17, -63, 34, 57)
			_r(-21, -69, 42, 8, INK)
			_r(-19, -69, 38, 5, STONE)
			for x in range(-19, 18, 10):
				_r(x, -76, 6, 9, DARK)
				_r(x, -76, 6, 2, LIGHT)
			_r(-5, -46, 10, 15, INK)
			_r(-2, -44, 4, 9, GOLD)
			_r(-5, -20, 10, 14, INK)
			_r(9, -60, 4, 7, MOSS)
		1: # Shrine
			_base(30)
			_r(-12, -16, 24, 9, DARK)
			_r(-10, -18, 20, 5, LIGHT)
			_r(-7, -35, 14, 17, INK)
			_r(-5, -34, 10, 14, GLOW)
			_r(-2, -38, 4, 5, LIGHT)
			_r(-3, -31, 2, 8, Color("#d0eee0"))
			_r(-12, -13, 4, 3, MOSS)
		2: # Buried Gate
			_base(58)
			_masonry(-27, -42, 13, 36)
			_masonry(14, -42, 13, 36)
			_masonry(-29, -49, 58, 12)
			_r(-23, -52, 45, 4, LIGHT)
			_r(-4, -47, 8, 8, GOLD)
			_r(-2, -46, 4, 5, GLOW)
			_r(-26, -39, 5, 9, MOSS)
		3: # Cottage
			_base(60)
			_r(-27, -34, 54, 28, INK)
			_r(-25, -33, 50, 26, Color("#b09a78"))
			for x in [-23, 18]:
				_r(x, -32, 4, 25, WOOD)
			_r(-5, -24, 10, 17, WOOD)
			_r(2, -17, 2, 2, GOLD)
			_r(-18, -24, 8, 8, INK)
			_r(-17, -23, 6, 5, GLOW)
			_r(10, -24, 8, 8, INK)
			_r(11, -23, 6, 5, GLOW)
			_r(14, -49, 6, 13, DARK)
			for i in range(6):
				_r(-32 + i * 4, -35 - i * 3, 64 - i * 8, 5, INK)
				_r(-30 + i * 4, -35 - i * 3, 60 - i * 8, 3, ROOF)
			_r(-21, -39, 11, 2, MOSS)
		4: # Well
			_base(34)
			_r(-14, -18, 28, 13, INK)
			_r(-12, -17, 24, 10, STONE)
			_r(-10, -19, 20, 4, GLOW)
			for x in [-15, 11]:
				_r(x, -35, 4, 22, WOOD)
			_r(-19, -37, 38, 5, INK)
			_r(-17, -37, 34, 3, ROOF)
			_r(-11, -41, 22, 5, DARK)
			_r(-1, -31, 2, 12, GOLD)
		5: # Waystone
			_base(24)
			_masonry(-9, -33, 18, 26)
			_r(-7, -39, 14, 7, DARK)
			_r(-4, -42, 8, 5, LIGHT)
			_r(-2, -29, 4, 15, GLOW)
			_r(-6, -23, 12, 3, GLOW)
