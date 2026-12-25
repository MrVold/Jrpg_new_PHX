extends RefCounted

const SIZE := Vector2(2560, 1664)
const DIMENSIONS := Vector2i(9, 7)
const START := Vector2i(4, 3)
const START_POSITION := Vector2(1280, 1000)
const DIRECTIONS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const LAYOUTS := preload("res://world/island_layouts.gd")

# Rows run west to east. Empty cells form the ocean beyond the island.
const SECTORS := [
	[null, null, ["frost", "Snowmelt Fjord"], ["shale", "Icemark Pass"], ["frost", "Winterlight"], ["stone", "Beacon Crag"], ["tide", "Whale Cape"], null, null],
	[null, ["grove", "Spruce Sound"], ["frost", "Glacier Steps"], ["shale", "Shale Escarpment"], ["stone", "Northern Ramparts"], ["tide", "Pearl Strand"], ["lagoon", "Whitecap Port"], ["tide", "Gull Island"], null],
	[["briar", "Bramble Bay"], ["amber", "Foxfire Ridge"], ["briar", "Briarwood Reach"], ["frost", "Mirror Basin"], ["stone", "Citadel Ruins"], ["dunes", "Sunscar Heights"], ["lagoon", "Saltwind Bay"], ["sun", "Ochre Terrace"], ["tide", "Lantern Point"]],
	[["grove", "Fernwatch"], ["mist", "Mirefall"], ["grove", "Silverleaf Grove"], ["briar", "Thornhollow"], ["meadow", "Moonveil Meadow"], ["sun", "Golden Divide"], ["tide", "Tidehollow Coast"], ["dunes", "Glassmarket"], ["lagoon", "Siren Sound"]],
	[["tide", "Rustwater Quay"], ["meadow", "Little Orchard"], ["amber", "Cinder Grove"], ["meadow", "Willow Crossing"], ["mist", "Mistwater Fen"], ["stone", "Broken Colonnade"], ["tide", "Bluewater Reach"], ["sun", "Sunstep Fields"], ["lagoon", "Seaglass Cove"]],
	[null, ["briar", "Hearthwood"], ["grove", "Windflower Vale"], ["amber", "Autumn Shoals"], ["mist", "Sable Marsh"], ["tide", "Southern Reefs"], ["dunes", "Ember Dunes"], ["shale", "Kestrel Bluff"], null],
	[null, null, ["amber", "Maple Haven"], ["mist", "Veiled Inlet"], ["lagoon", "Pelican Keys"], ["shale", "Basalt Spires"], ["sun", "Sundown Head"], null, null],
]
const MARKETS := [
	Vector2i(4, 0), Vector2i(1, 1), Vector2i(6, 1), Vector2i(3, 2), Vector2i(8, 2),
	Vector2i(0, 3), Vector2i(2, 3), START, Vector2i(5, 3), Vector2i(7, 3),
	Vector2i(1, 4), Vector2i(5, 4), Vector2i(3, 5), Vector2i(7, 5), Vector2i(4, 6),
]

static func sector_count() -> int:
	var total := 0
	for row: Array in SECTORS:
		total += row.size() - row.count(null)
	return total

static func location_id(coord: Vector2i) -> int:
	return coord.y * DIMENSIONS.x + coord.x

# Full-size terrain stays a path here. Preloading all twelve maps costs over
# 200 MB of video memory, so terrain() loads only what the hero can reach.
const ART := {
	"meadow": ["res://art/island_meadow.png", preload("res://art/island_meadow_map.png"), "green"],
	"amber": ["res://art/island_amber.png", preload("res://art/island_amber_map.png"), "amber"],
	"mist": ["res://art/island_mist.png", preload("res://art/island_mist_map.png"), "mist"],
	"stone": ["res://art/island_stone.png", preload("res://art/island_stone_map.png"), "stone"],
	"sun": ["res://art/island_sun.png", preload("res://art/island_sun_map.png"), "amber"],
	"frost": ["res://art/island_frost.png", preload("res://art/island_frost_map.png"), "mist"],
	"briar": ["res://art/island_briar.png", preload("res://art/island_briar_map.png"), "green"],
	"tide": ["res://art/island_tide.png", preload("res://art/island_tide_map.png"), "mist"],
	"grove": ["res://art/island_grove.png", preload("res://art/island_grove_map.png"), "green"],
	"dunes": ["res://art/island_dunes.png", preload("res://art/island_dunes_map.png"), "amber"],
	"shale": ["res://art/island_shale.png", preload("res://art/island_shale_map.png"), "stone"],
	"lagoon": ["res://art/island_lagoon.png", preload("res://art/island_lagoon_map.png"), "mist"],
}
const TREES := {
	"green": [preload("res://art/tree0.png"), preload("res://art/tree1.png"), preload("res://art/tree2.png")],
	"amber": [preload("res://art/amber_tree0.png"), preload("res://art/amber_tree1.png"), preload("res://art/amber_tree2.png")],
	"mist": [preload("res://art/mist_tree0.png"), preload("res://art/mist_tree1.png"), preload("res://art/mist_tree2.png")],
	"stone": [preload("res://art/stone_tree0.png"), preload("res://art/stone_tree1.png"), preload("res://art/stone_tree2.png")],
}
const LANDMARKS := {
	"arch": preload("res://art/arch.png"),
	"tower": preload("res://art/landmark_tower.png"),
	"crystal": preload("res://art/landmark_crystal.png"),
	"ruin": preload("res://art/landmark_ruin.png"),
	"spire": preload("res://art/landmark_spire.png"),
	"grove": preload("res://art/landmark_grove.png"),
}
const FEATURES := {
	"boulder": preload("res://art/feature_boulder.png"),
	"crystal": preload("res://art/feature_crystal.png"),
	"reeds": preload("res://art/feature_reeds.png"),
	"mushroom": preload("res://art/feature_mushroom.png"),
	"cairn": preload("res://art/feature_cairn.png"),
	"column": preload("res://art/feature_column.png"),
}
const HABITATS := {
	"meadow": ["cairn", "mushroom"], "amber": ["mushroom", "cairn"],
	"mist": ["reeds", "crystal"], "stone": ["boulder", "column"],
	"sun": ["boulder", "cairn"], "frost": ["crystal", "boulder"],
	"briar": ["mushroom", "cairn"], "tide": ["reeds", "boulder"],
	"grove": ["mushroom", "crystal"], "dunes": ["cairn", "boulder"],
	"shale": ["column", "boulder"], "lagoon": ["reeds", "crystal"],
}

static var _sectors: Dictionary = {}
static var _terrains: Dictionary = {}

static func contains(coord: Vector2i) -> bool:
	return coord.x >= 0 and coord.y >= 0 and coord.x < DIMENSIONS.x and coord.y < DIMENSIONS.y and SECTORS[coord.y][coord.x] != null

static func terrain_path(coord: Vector2i) -> String:
	return ART[SECTORS[coord.y][coord.x][0]][0]

static func terrain(coord: Vector2i) -> Texture2D:
	var path := terrain_path(coord)
	if not _terrains.has(path):
		# Joins a background request started by warm_neighbors(), if any.
		var pending := ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		_terrains[path] = ResourceLoader.load_threaded_get(path) if pending else load(path)
	return _terrains[path]

# Load adjacent terrain in the background and release maps out of reach.
static func warm_neighbors(coord: Vector2i) -> void:
	var needed := {terrain_path(coord): true}
	for side: Vector2i in DIRECTIONS:
		if contains(coord + side):
			needed[terrain_path(coord + side)] = true
	for id: String in ART:
		var path: String = ART[id][0]
		if needed.has(path):
			continue
		_terrains.erase(path)
		# The loader keeps a finished request alive until someone collects it.
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(path)
	for path: String in needed:
		if not _terrains.has(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_request(path)

# Drop all terrain and collect unfinished requests when the world closes.
static func release_terrain() -> void:
	_terrains.clear()
	for id: String in ART:
		if ResourceLoader.load_threaded_get_status(ART[id][0]) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(ART[id][0])

# Sector data never changes during play. The returned dictionary is shared.
static func sector(coord: Vector2i) -> Dictionary:
	if not contains(coord):
		return {}
	if not _sectors.has(coord):
		_sectors[coord] = _describe(coord)
	return _sectors[coord]

static func _describe(coord: Vector2i) -> Dictionary:
	var entry: Array = SECTORS[coord.y][coord.x]
	var id: String = entry[0]
	var art: Array = ART[id]
	# Rotate through mirror combinations for repeated terrain in reading order.
	var variant := 0
	for y in range(coord.y + 1):
		for x in range(coord.x if y == coord.y else DIMENSIONS.x):
			var prior = SECTORS[y][x]
			if prior != null and prior[0] == id:
				variant += 1
	var flip_x := (variant & 1) != 0
	var flip_y := (variant & 2) != 0
	return {
		"id": id, "name": entry[1], "thumbnail": art[1],
		"trees": TREES[art[2]], "layout": _oriented_layout(LAYOUTS.LAYOUTS[id], flip_x, flip_y),
		"flip_x": flip_x, "flip_y": flip_y,
	}

static func _orient(point: Vector2, flip_x: bool, flip_y: bool) -> Vector2:
	return Vector2(SIZE.x - point.x if flip_x else point.x, SIZE.y - point.y if flip_y else point.y)

static func _oriented_layout(source: Dictionary, flip_x: bool, flip_y: bool) -> Dictionary:
	var result := source.duplicate(true)
	result.flip_x = flip_x
	result.flip_y = flip_y
	result.center = _orient(source.center, flip_x, flip_y)
	for i in range(source.lakes.size()):
		var lake: Vector4 = source.lakes[i]
		var center := _orient(Vector2(lake.x, lake.y), flip_x, flip_y)
		result.lakes[i] = Vector4(center.x, center.y, lake.z, lake.w)
	for i in range(source.river.size()):
		result.river[i] = _orient(source.river[i], flip_x, flip_y)
	for r in range(source.routes.size()):
		for i in range(source.routes[r].size()):
			result.routes[r][i] = _orient(source.routes[r][i], flip_x, flip_y)
	return result

static func seed_at(coord: Vector2i) -> int:
	return (hash(coord) & 0x7fffffff) + 173

static func arrival_from(direction: Vector2i) -> Vector2:
	if direction == Vector2i.RIGHT: return Vector2(32, SIZE.y / 2)
	if direction == Vector2i.LEFT: return Vector2(SIZE.x - 32, SIZE.y / 2)
	if direction == Vector2i.DOWN: return Vector2(SIZE.x / 2, 32)
	return Vector2(SIZE.x / 2, SIZE.y - 32)
