extends RefCounted

const CATALOG := preload("res://world/island_catalog.gd")
const GEO := preload("res://world/sector_geometry.gd")
const COAST := preload("res://world/coast.gd")

static func generate(coord: Vector2i, layout: Dictionary, habitat: String) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = CATALOG.seed_at(coord)
	var items: Array[Dictionary] = []
	var placed: Array[Vector2] = []
	for cluster in range(105):
		var center := Vector2(rng.randf_range(105, CATALOG.SIZE.x - 105), rng.randf_range(105, CATALOG.SIZE.y - 105))
		var count := rng.randi_range(5, 13)
		for j in range(count):
			var pos := (center + Vector2(rng.randf_range(-74, 74), rng.randf_range(-52, 52))).round()
			if not GEO.safe_spawn(pos, layout) or GEO.water_at(pos, layout, 28) or COAST.is_coastal(pos, coord, 24):
				continue
			if pos.distance_to(CATALOG.START_POSITION) < 105:
				continue
			if GEO.path_distance(pos, layout.routes) < 38 or pos.distance_to(CATALOG.START_POSITION) < 55:
				continue
			var blocked := false
			for other: Vector2 in placed:
				if pos.distance_squared_to(other) < 20.0 * 20.0:
					blocked = true
					break
			if blocked:
				continue
			var roll := rng.randf()
			var kind: String = "tree" if roll < 0.65 else "stone" if roll < 0.79 else CATALOG.HABITATS[habitat][rng.randi_range(0, 1)]
			items.append({"pos": pos, "kind": kind, "variant": rng.randi_range(0, 2)})
			placed.append(pos)
	for lake: Vector4 in layout.lakes:
		for i in range(22):
			var a := TAU * float(i) / 22.0
			var pos := Vector2(lake.x + lake.z * 1.13 * cos(a), lake.y + lake.w * 1.13 * sin(a)).round()
			if not COAST.is_coastal(pos, coord, 15) and GEO.path_distance(pos, layout.routes) > 40 and not GEO.water_at(pos, layout):
				items.append({"pos": pos, "kind": "reeds", "variant": 0})
	return items
