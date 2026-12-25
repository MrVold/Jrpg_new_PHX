extends RefCounted

const CATALOG := preload("res://world/island_catalog.gd")
const GEO := preload("res://world/sector_geometry.gd")
const COAST := preload("res://world/coast.gd")

const SPACING := 20.0

static func _crowded(pos: Vector2, placed: Dictionary) -> bool:
	var cell := Vector2i(pos / SPACING)
	for y in range(cell.y - 1, cell.y + 2):
		for x in range(cell.x - 1, cell.x + 2):
			for other: Vector2 in placed.get(Vector2i(x, y), []):
				if pos.distance_squared_to(other) < SPACING * SPACING:
					return true
	return false

static func generate(coord: Vector2i, layout: Dictionary, habitat: String) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = CATALOG.seed_at(coord)
	var items: Array[Dictionary] = []
	# Placed items per 20-pixel cell. Neighbors within 20 pixels share or touch a cell.
	var placed := {}
	for cluster in range(105):
		var center := Vector2(rng.randf_range(105, CATALOG.SIZE.x - 105), rng.randf_range(105, CATALOG.SIZE.y - 105))
		var count := rng.randi_range(5, 13)
		for j in range(count):
			var pos := (center + Vector2(rng.randf_range(-74, 74), rng.randf_range(-52, 52))).round()
			# Order the checks from cheap to costly. None of them consume random numbers.
			if pos.distance_to(CATALOG.START_POSITION) < 105 or _crowded(pos, placed):
				continue
			if COAST.is_coastal(pos, coord, 24) or GEO.path_distance(pos, layout.routes) < 38:
				continue
			if not GEO.safe_spawn(pos, layout) or GEO.water_at(pos, layout, 28):
				continue
			var roll := rng.randf()
			var kind: String = "tree" if roll < 0.65 else "stone" if roll < 0.79 else CATALOG.HABITATS[habitat][rng.randi_range(0, 1)]
			items.append({"pos": pos, "kind": kind, "variant": rng.randi_range(0, 2)})
			var cell := Vector2i(pos / SPACING)
			if not placed.has(cell):
				placed[cell] = []
			placed[cell].append(pos)
	for lake: Vector4 in layout.lakes:
		for i in range(22):
			var a := TAU * float(i) / 22.0
			var pos := Vector2(lake.x + lake.z * 1.13 * cos(a), lake.y + lake.w * 1.13 * sin(a)).round()
			if not COAST.is_coastal(pos, coord, 15) and GEO.path_distance(pos, layout.routes) > 40 and not GEO.water_at(pos, layout):
				items.append({"pos": pos, "kind": "reeds", "variant": 0})
	return items
