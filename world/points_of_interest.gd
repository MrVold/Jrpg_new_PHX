extends RefCounted

const CATALOG := preload("res://world/island_catalog.gd")
const GEO := preload("res://world/sector_geometry.gd")
const COAST := preload("res://world/coast.gd")
const MOUNTAINS := [
	Vector2i(3,0), Vector2i(4,0), Vector2i(2,1), Vector2i(4,1),
	Vector2i(3,2), Vector2i(5,2), Vector2i(5,4), Vector2i(5,6)
]
const SECRET_SECTORS := [
	Vector2i(2, 0), Vector2i(5, 0), Vector2i(1, 1), Vector2i(3, 1),
	Vector2i(0, 2), Vector2i(2, 2), Vector2i(4, 2), Vector2i(1, 3),
	CATALOG.START, Vector2i(2, 4), Vector2i(5, 1), Vector2i(7, 1),
	Vector2i(6, 2), Vector2i(8, 3), Vector2i(6, 3), Vector2i(7, 4),
	Vector2i(4, 4), Vector2i(1, 5), Vector2i(3, 5), Vector2i(5, 5),
	Vector2i(7, 5), Vector2i(2, 6), Vector2i(4, 6), Vector2i(6, 6),
] + MOUNTAINS

static func generate(coord: Vector2i, layout: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = CATALOG.seed_at(coord) + 9031
	var structures: Array[Dictionary] = []
	var occupied: Array[Vector2] = []
	occupied.append(layout.center)
	var square: Vector2 = layout.center + Vector2(0, 120)
	var market := coord in CATALOG.MARKETS
	var villagers: Array[Dictionary] = [{"role": "guide", "pos": square + Vector2(-40, 16)}]
	if market:
		villagers.append({"role": "merchant", "pos": square + Vector2(-99, -32)})
		villagers.append({"role": "smith", "pos": square + Vector2(99, -32)})
	var secret := Vector2.INF
	if coord == CATALOG.START:
		secret = square + Vector2(192, 36)
		occupied.append(secret)
	for npc in villagers:
		occupied.append(npc.pos)
	occupied.append(square)
	# Small settlements and isolated monuments follow the old trails.
	var groups := [
		[3, 3, 4, 3], [0, 1, 5], [2, 1], [3, 4, 5]
	]
	for group_index in range(4):
		var anchor := _find_site(rng, coord, layout, occupied, 95, 220)
		if anchor == Vector2.INF:
			continue
		var kinds: Array = groups[(group_index + rng.randi_range(0, 3)) % groups.size()]
		var offsets := [Vector2(-65, -38), Vector2(65, -38), Vector2(0, 8), Vector2(-60, 42)]
		for i in range(kinds.size()):
			var pos: Vector2 = anchor + offsets[i]
			if absf(pos.x - square.x) < 198 and absf(pos.y - square.y) < 133:
				continue
			if _valid(pos, coord, layout, occupied, 58):
				structures.append({"pos": pos, "kind": kinds[i]})
				occupied.append(pos)
	if coord != CATALOG.START and coord in SECRET_SECTORS:
		secret = _find_site(rng, coord, layout, occupied, 150, 360)
	# Place homes last so existing structures and revealed stairs stay put.
	var well := Vector2.INF
	if market:
		if secret != Vector2.INF:
			occupied.append(secret)
		well = _hamlet(square, coord, layout, occupied)
		if well != Vector2.INF:
			structures.append({"kind": 4, "pos": well})
			for side in [-1, 1]:
				structures.append({"kind": 3, "pos": well + Vector2(90 * side, 0)})
				villagers.append({"role": "baker" if side < 0 else "scribe", "pos": well + Vector2(90 * side, 56)})
			villagers.append({"role": "fisher", "pos": well + Vector2(0, 100)})
	return {"structures": structures, "secret": secret, "well": well, "square": square,
		"villagers": villagers, "market": market}

static func _hamlet(square: Vector2, coord: Vector2i, layout: Dictionary, occupied: Array[Vector2]) -> Vector2:
	for radius in [195, 240, 286, 335, 390, 475, 540, 620]:
		for i in 32:
			var angle := TAU * (i + 4) / 32.0
			var well: Vector2 = (square + Vector2.from_angle(angle) * radius).round()
			var fits := true
			for dx in [-90, 0, 90]:
				for dy in [0, 48, 76, 100, 126]:
					var pos: Vector2 = well + Vector2(dx, dy)
					if not _valid(pos, coord, layout, occupied, 70):
						fits = false
						break
				if not fits:
					break
			if fits:
				return well
	return Vector2.INF

static func _find_site(rng: RandomNumberGenerator, coord: Vector2i, layout: Dictionary,
		occupied: Array[Vector2], min_path: float, max_path: float) -> Vector2:
	for attempt in range(240):
		var p := Vector2(rng.randf_range(250, CATALOG.SIZE.x - 250),
			rng.randf_range(250, CATALOG.SIZE.y - 250)).round()
		var distance := GEO.path_distance(p, layout.routes)
		if distance < min_path or distance > max_path:
			continue
		if _valid(p, coord, layout, occupied, 100):
			return p
	return Vector2.INF

static func _valid(pos: Vector2, coord: Vector2i, layout: Dictionary,
		occupied: Array[Vector2], clearance: float) -> bool:
	if pos.x < 100 or pos.y < 100 or pos.x > CATALOG.SIZE.x - 100 or pos.y > CATALOG.SIZE.y - 100:
		return false
	if COAST.is_coastal(pos, coord, 45) or GEO.water_at(pos, layout, 38):
		return false
	if GEO.path_distance(pos, layout.routes) < 52:
		return false
	for other: Vector2 in occupied:
		if pos.distance_to(other) < clearance:
			return false
	return true
