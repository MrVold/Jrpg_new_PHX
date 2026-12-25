extends SceneTree

const ISLAND := preload("res://world/island_catalog.gd")
const COAST := preload("res://world/coast.gd")
const CELL := 8
var failures := 0
var paths := 0
var grid := AStarGrid2D.new()

func _initialize() -> void:
	call_deferred("_run")
	create_timer(120).timeout.connect(func(): printerr("Routing timed out"); quit(1))

# Conservative clearance for the hero's radius, using the actual static colliders.
func _setup(node: Node, size: Vector2, coord: Vector2i) -> void:
	grid.clear()
	grid.region = Rect2i(Vector2i.ZERO, Vector2i(size / CELL))
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for collider in node.find_children("*", "CollisionShape2D", true, false):
		if not collider.get_parent() is StaticBody2D or not collider.shape is RectangleShape2D:
			continue
		var radius: Vector2 = collider.shape.size * 0.5 + Vector2(7, 7)
		var start := Vector2i(((collider.global_position - radius) / CELL).ceil())
		var end := Vector2i(((collider.global_position + radius) / CELL).floor())
		grid.fill_solid_region(Rect2i(start, end - start + Vector2i.ONE).intersection(grid.region))
	if size != ISLAND.SIZE:
		return
	for side: Vector2i in ISLAND.DIRECTIONS:
		if ISLAND.contains(coord + side):
			continue
		var length := size.y if side.x else size.x
		for t in range(0, int(length), CELL):
			var depth := COAST.shore_width(side, t, coord) + 10
			for i in range(0, ceili(depth), CELL):
				var point := Vector2i(COAST.edge_point(side, t, i) / CELL)
				if grid.region.has_point(point):
					grid.set_point_solid(point)

func _check(origin: Vector2, destination: Vector2, description: String) -> void:
	paths += 1
	var start := Vector2i(((origin + Vector2(0, 3)) / CELL).round())
	var finish := Vector2i(((destination + Vector2(0, 3)) / CELL).round())
	if grid.get_id_path(start, finish).is_empty():
		printerr("No route / ", description, " / ", origin, " to ", destination)
		failures += 1

func _run() -> void:
	var world = load("res://world/main.tscn").instantiate()
	root.add_child(world)
	var npcs := 0
	var sites := 0
	for y in range(ISLAND.DIMENSIONS.y):
		for x in range(ISLAND.DIMENSIONS.x):
			var coord := Vector2i(x, y)
			if not ISLAND.contains(coord):
				continue
			world._load_zone(coord)
			var origin: Vector2 = world.poi_data.square
			_setup(world.zone_root, ISLAND.SIZE, coord)
			for side: Vector2i in ISLAND.DIRECTIONS:
				if ISLAND.contains(coord + side):
					_check(origin, ISLAND.arrival_from(-side), "%s exit %s" % [coord, side])
			for npc in world.villagers:
				_check(origin, npc.position + Vector2(0, 26), "%s %s" % [coord, npc.role])
				npcs += 1
			if world.poi_data.market:
				if world.poi_data.well == Vector2.INF:
					printerr("No settlement ", coord)
					failures += 1
				else:
					_check(origin, world.poi_data.well + Vector2(0, 26), "%s lost object" % coord)
			if world.entrance:
				_check(origin, world.entrance.position + Vector2(0, 26), "%s entrance" % coord)
				sites += 1
				world._enter_dungeon(world.entrance.entrance_id)
				var cave = world.dungeon
				for floor_id in range(1, cave.FLOORS + 1):
					if floor_id > 1:
						cave._build_floor(floor_id)
					_setup(cave.contents, cave.SIZE, coord)
					_check(cave.up, cave.down, "%s B%d" % [coord, floor_id])
					if floor_id == cave.FLOORS:
						_check(cave.up, cave.chest, "%s cache" % coord)
				cave._leave()
			await process_frame
	world.queue_free()
	await process_frame
	await process_frame
	if npcs != 126 or sites != 32 or paths != 473:
		failures += 1
	print("Routes: %d NPCs, %d entrances, %d paths, %d failures" % [npcs, sites, paths, failures])
	quit(0 if failures == 0 else 1)

