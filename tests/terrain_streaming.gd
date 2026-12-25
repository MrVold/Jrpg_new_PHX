extends SceneTree

const CATALOG := preload("res://world/island_catalog.gd")
const GEO := preload("res://world/sector_geometry.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", message)

func _run() -> void:
	# Tour the island and confirm only nearby terrain stays in memory.
	var seen := {}
	for y in CATALOG.DIMENSIONS.y:
		for x in CATALOG.DIMENSIONS.x:
			var coord := Vector2i(x, y)
			if not CATALOG.contains(coord):
				continue
			var texture := CATALOG.terrain(coord)
			check(texture.get_size() == CATALOG.SIZE, "Terrain size at %s" % coord)
			check(texture.resource_path == CATALOG.terrain_path(coord), "Terrain match at %s" % coord)
			texture = null
			CATALOG.warm_neighbors(coord)
			seen[CATALOG.sector(coord).id] = coord
			for i in 200:
				if _pending() == 0:
					break
				await create_timer(0.01).timeout
			CATALOG.warm_neighbors(coord)
			var held := 0
			for id: String in CATALOG.ART:
				held += int(ResourceLoader.has_cached(CATALOG.ART[id][0]))
			check(held <= 5, "%d terrain maps held at %s" % [held, coord])
	CATALOG.release_terrain()
	for id: String in CATALOG.ART:
		check(not ResourceLoader.has_cached(CATALOG.ART[id][0]), "Terrain released: " + id)
	check(seen.size() == 12, "All biomes visited")
	# The water bounds must cover every wet cell that a full scan finds.
	for coord: Vector2i in seen.values():
		var layout: Dictionary = CATALOG.sector(coord).layout
		var bounds := GEO.water_bounds(layout)
		for y in range(8, int(CATALOG.SIZE.y), 32):
			for x in range(8, int(CATALOG.SIZE.x), 32):
				var pos := Vector2(x, y)
				if GEO.water_at(pos, layout):
					check(bounds.any(func(r: Rect2): return r.has_point(pos)), "Water outside bounds at %s" % pos)
	print("Terrain streaming: ", "PASS" if failures == 0 else "FAIL")
	quit(mini(failures, 1))

func _pending() -> int:
	var count := 0
	for id: String in CATALOG.ART:
		count += int(ResourceLoader.load_threaded_get_status(CATALOG.ART[id][0]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS)
	return count
