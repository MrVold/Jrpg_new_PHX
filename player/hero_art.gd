extends RefCounted

const INK := Color("#28263b")
const HAIR_D := Color("#604167")
const HAIR := Color("#936294")
const HAIR_L := Color("#ce99b9")
const SKIN := Color("#edb98e")
const GOLD := Color("#e8b963")
const IVORY := Color("#ffeac0")
const CAPE := Color("#a44960")
const CAPE_D := Color("#653b54")

static func r(node: CanvasItem, x: int, y: int, w: int, h: int, color: Color) -> void:
	node.draw_rect(Rect2(x, y, w, h), color)

# Origin is the character's ground anchor in both the world and equipment previews.
static func draw_hero(node: CanvasItem, facing: Vector2, phase: float, idle: float, moving: bool,
		attacking: bool, weapon: Dictionary = {}, armor: Dictionary = {}, accessory: Dictionary = {},
		origin := Vector2.ZERO, pixel_size := 1) -> void:
	var step := int(phase * 2.0) % 4 if moving else 0
	var bob := -1 if (moving and step in [1, 3]) or (not moving and sin(idle * 2.8) > 0.75) else 0
	var side := facing.x != 0
	var back := facing == Vector2.UP
	var scale := Vector2(-1 if facing == Vector2.LEFT else 1, 1) * pixel_size
	node.draw_set_transform(origin, 0.0, scale)
	r(node, -11, 8, 22, 3, Color("#26334380"))
	node.draw_set_transform(origin + Vector2(0, bob * pixel_size), 0.0, scale)
	var flutter := int(sin(idle * 4.0) > 0) + (2 if moving else 0)
	var sheathed := not weapon.is_empty() and not attacking
	if sheathed and not back:
		_sheath(node, weapon, side)
	# Trailing fabric, boots and armor have separate walking frames.
	if not back:
		_cape(node, armor, flutter, side)
	var stride := 1 if step == 1 else -1 if step == 3 else 0
	for sign_i: int in [-1, 1]:
		var x := (-6 if sign_i < 0 else 1) + (sign_i * stride * 2 if side else 0)
		var y := 3 + sign_i * stride
		r(node, x, y, 5, 6, INK)
		r(node, x + 1, y + 1, 4, 4, Color("#75504b"))
		r(node, x + 1, y + 1, 3, 1, Color("#b17c60"))
		r(node, x + (2 if side else 1), y + 4, 4, 1, Color("#463345"))
	_body(node, armor, side, attacking, stride)
	if back:
		_cape(node, armor, flutter, false)
	_head(node, side, back)
	if sheathed and back:
		_sheath(node, weapon, false)
	if not accessory.is_empty():
		_adornment(node, accessory, side, flutter)
	node.draw_set_transform(Vector2.ZERO)

static func _cape(n: CanvasItem, armor: Dictionary, flutter: int, side: bool) -> void:
	var tint: Color = armor.get("color", CAPE)
	var base := tint.lerp(INK, 0.32) if not armor.is_empty() else CAPE
	var shade := base.lerp(INK, 0.45)
	var x := -9 - flutter - (2 if side else 0)
	var width := 16 + flutter
	r(n, -8, -7, 16, 11, INK)
	r(n, x, 0, width + 1, 8, INK)
	r(n, x + 1, 0, width - 1, 7, shade)
	r(n, -7, -6, 14, 11, base)
	r(n, x + 2, 1, 4, 4, base)
	r(n, x + 1, 5, width - 2, 1, tint.lightened(0.18))
	r(n, -5, -4, 2, 8, shade)
	r(n, 3, -4, 2, 9, shade)
	r(n, -2, -3, 4, 4, GOLD)
	r(n, -1, -2, 2, 4, IVORY)

static func _body(n: CanvasItem, armor: Dictionary, side: bool, attacking: bool, stride: int) -> void:
	var tier := int(armor.get("hp", 0))
	var tint: Color = armor.get("color", Color("#65bed1"))
	var mid := tint.lerp(INK, 0.34)
	var dark := tint.lerp(INK, 0.60)
	var rim := tint.lerp(IVORY, 0.48)
	var trim := IVORY if tier == 3 else GOLD
	r(n, -7, -8, 14, 14, INK)
	r(n, -6, -7, 12, 11, dark)
	r(n, -5, -6, 10, 7, mid)
	r(n, -5, -6, 4, 6, tint)
	r(n, 0, -6, 4, 3, rim)
	match tier:
		1: # Staggered rows of leaf-shaped scales.
			for row in range(2):
				for col in range(3):
					var x := col * 3 - 5 + row
					r(n, x, row * 3 - 5, 2, 2, tint)
					r(n, x + 1, row * 3 - 3, 1, 1, rim)
		2: # Overlapping plates with a bright edge.
			for y in [-5, -2, 1]:
				r(n, -5, y, 10, 1, tint)
				r(n, -3, y + 1, 6, 1, rim)
		3: # A sunburst on the breastplate.
			r(n, -4, -3, 8, 2, trim)
			r(n, -1, -6, 2, 7, trim)
			r(n, -2, -4, 4, 4, tint)
			r(n, -1, -3, 2, 2, Color("#fff9d6"))
	r(n, -7, 3, 14, 2, Color("#77494e"))
	r(n, -2, 3, 4, 2, trim)
	for sign_i: int in [-1, 1]:
		var x := -10 if sign_i < 0 else 6
		if side:
			x = -3 + stride if sign_i < 0 else 4
		var y := -6 + (2 if attacking and sign_i > 0 else sign_i * stride)
		r(n, x, y, 4, 9, INK)
		r(n, x + 1, y + 1, 2, 5, mid if tier else CAPE)
		r(n, x + 1, y + 5, 2, 1, trim)
		r(n, x + 1, y + 6, 3, 2, SKIN)
		if tier == 0:
			r(n, x, y, 4, 2, GOLD)
			r(n, x + 1, y + 1, 2, 1, IVORY)
			continue
		var w := 5 + tier
		x -= w - 4 if sign_i < 0 else 0
		r(n, x, y - 1, w, 5, INK)
		r(n, x + 1, y - 2, w - 2, 5, mid)
		r(n, x + 1, y - 2, w - 2, 2, tint)
		r(n, x + 2, y - 2, 2, 1, rim)
		r(n, x + 1, y + 2, w - 2, 1, trim)
		if tier > 1:
			var tip := x if sign_i < 0 else x + w - 2
			r(n, tip, y - 3, 2, 4, rim)
			if tier == 3:
				r(n, tip, y - 5, 2, 3, tint)
				r(n, tip, y - 5, 1, 1, GOLD)

static func _head(n: CanvasItem, side: bool, back: bool) -> void:
	r(n, -7, -19, 14, 13, INK)
	r(n, -8, -16, 16, 8, INK)
	r(n, -6, -17, 12, 10, SKIN)
	r(n, -7, -19, 14, 5, HAIR_D)
	r(n, -6, -21, 11, 5, HAIR)
	r(n, -4, -22, 6, 2, HAIR_L)
	r(n, -7, -15, 3, 7, HAIR_D)
	r(n, -6, -16, 3, 4, HAIR)
	r(n, 2, -18, 4, 2, HAIR_L)
	if back:
		r(n, -6, -15, 12, 7, HAIR_D)
		r(n, -5, -15, 4, 6, HAIR)
		r(n, 1, -14, 3, 5, HAIR)
	elif side:
		r(n, -5, -14, 5, 6, HAIR_D)
		r(n, -2, -13, 3, 3, SKIN)
		r(n, 3, -13, 3, 3, INK)
		r(n, 6, -10, 2, 2, SKIN)
	else:
		r(n, -4, -13, 2, 3, INK)
		r(n, 2, -13, 2, 3, INK)
		r(n, -1, -9, 2, 1, Color("#b67466"))
	r(n, -6, -8, 12, 2, CAPE_D)
	r(n, -3, -8, 6, 1, GOLD)

static func _adornment(n: CanvasItem, item: Dictionary, side: bool, flutter: int) -> void:
	var tint: Color = item.color
	var edge := tint.lerp(INK, 0.45)
	var light := tint.lerp(Color.WHITE, 0.58)
	var tier := int(item.get("speed", 0))
	if tier < 15: # Wind Pin
		var x := -3 if side else -6
		for i in range(5):
			var dx := x - i
			var y := -17 - i * 2 + int(i == 4 and flutter > 1)
			r(n, dx - 2, y - 1, 5, 4, INK)
			r(n, dx - 1, y - 1, 3, 4, tint)
			r(n, dx, y, 1, 2, light)
		r(n, x - 2, -17, 5, 4, edge)
		r(n, x - 1, -17, 3, 3, GOLD)
		r(n, x, -16, 2, 1, IVORY)
	elif tier < 20: # Dusk Band
		r(n, -8, -18, 16, 4, INK)
		r(n, -8, -17, 16, 2, tint)
		r(n, -7, -17, 5, 1, light)
		var x := 5 if side else 0
		r(n, x - 2, -19, 5, 5, edge)
		r(n, x - 1, -18, 3, 4, light)
		r(n, x, -18, 2, 3, tint)
		r(n, -10, -17, 4, 4, edge)
		r(n, -11 - flutter, -15, 4 + flutter, 2, tint)
		r(n, -12 - flutter, -13, 3, 3, edge)
		r(n, -12 - flutter, -13, 2, 2, light)
	else: # Star Crown
		r(n, -8, -21, 16, 5, INK)
		r(n, -7, -20, 14, 3, tint)
		r(n, -7, -17, 14, 1, edge)
		for x in [-7, -3, 0, 3, 6]:
			var h := 6 if x == 0 else 4 if abs(x) > 4 else 2
			r(n, x - 1, -20 - h, 4, h, INK)
			r(n, x, -19 - h, 2, h + 1, tint)
			r(n, x, -19 - h, 1, 2, light)
		r(n, -6, -19, 12, 1, light)
		var center := 4 if side else 0
		r(n, center - 2, -21, 4, 4, edge)
		r(n, center - 1, -21, 2, 3, Color("#ea6d6f"))
		r(n, center - 1, -21, 1, 1, Color.WHITE)

static func _sheath(n: CanvasItem, item: Dictionary, side: bool) -> void:
	var tint: Color = item.color
	var width := 5 if item.get("bonus", 0) >= 3 else 4
	var edge := tint.lerp(INK, 0.60)
	var light := tint.lerp(IVORY, 0.6)
	# A diagonal scabbard behind the cape, visible above and below the silhouette.
	var start := -16 if side else -14
	var end := 9 if side else 12
	for x in range(start, end):
		var y := 8 - (x - start) if not side else 8 - ((x - start) >> 1)
		r(n, x, y - 1, 1, width + 2, INK)
		r(n, x, y, 1, width, edge)
		r(n, x, y, 1, 1, tint)
		if x == start + 1 or x == end - 3:
			r(n, x, y, 1, width, GOLD)
	var gx := end - 1
	var gy := -15 if not side else -3
	for i in range(7):
		r(n, gx + i - 1, gy - i - 1, 3, 4, INK)
	for i in range(7):
		r(n, gx + i, gy - i, 1, 2, tint if i % 2 == 0 else edge)
	r(n, gx + 4, gy - 7, 4, 4, INK)
	r(n, gx + 5, gy - 6, 2, 2, light)
	for i in range(-4, 5):
		r(n, gx + i - 1, gy + i, 3, 3, INK)
	for i in range(-4, 5):
		r(n, gx + i, gy + i + 1, 1, 2, GOLD)
	r(n, gx - 1, gy, 3, 3, tint)
	r(n, gx - 1, gy, 2, 1, light)

static func _dot(n: CanvasItem, p: Vector2, width: int, tint: Color) -> void:
	var corner := (p - Vector2.ONE * (width * 0.5)).round()
	n.draw_rect(Rect2(corner, Vector2(width, width)), tint)

static func draw_swing(n: CanvasItem, facing: Vector2, progress: float, weapon: Dictionary) -> void:
	var tint: Color = weapon.get("color", Color("#94d2df"))
	var glint := tint.lerp(Color.WHITE, 0.7)
	var shade := tint.lerp(INK, 0.52)
	var tier := int(weapon.get("bonus", 0))
	var blade_width := 6 if tier > 2 else 4
	var sweep := smoothstep(0.18, 0.68, progress)
	var angle := facing.angle() - 1.65 + 3.3 * sweep
	var pivot := Vector2(0, -4)
	var direction := Vector2.RIGHT.rotated(angle)
	var normal := direction.orthogonal()
	if progress > 0.18 and progress < 0.82:
		var arc := minf(1.0, minf(sweep * 3.3, (0.82 - progress) * 6.0))
		for i in range(24, 0, -1):
			var trail := Vector2.RIGHT.rotated(angle - float(i) * 0.05 * arc)
			_dot(n, pivot + trail * 30, 2 if i > 14 else 3, glint if i < 10 else tint)
			if tier >= 2 and i < 16:
				_dot(n, pivot + trail * 25, 2, tint)
	# Draw the outline first so the stepped edges stay clean at every angle.
	for i in range(7, 35):
		var w := blade_width + 2 if i >= 13 and i < 31 else 4
		_dot(n, pivot + direction * i, w, INK)
	for i in range(8, 34):
		var p := pivot + direction * i
		if i < 13:
			_dot(n, p, 2, Color("#b37b5e"))
			continue
		var w := blade_width if i < 31 else 2
		_dot(n, p, w, shade)
		_dot(n, p + normal, w - 1, tint)
		_dot(n, p + normal * (w * 0.5), 1, glint)
		if tier >= 3 and i in [17, 20, 23]:
			_dot(n, p - normal, 2, IVORY)
	for i in range(-5, 6):
		var p := pivot + direction * 12 + normal * i
		_dot(n, p, 3, INK)
	for i in range(-5, 6):
		_dot(n, pivot + direction * 12 + normal * i, 2, GOLD)
	_dot(n, pivot + direction * 12, 3, tint)
	_dot(n, pivot + direction * 33, 2, glint)
