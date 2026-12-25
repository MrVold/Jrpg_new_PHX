extends RefCounted

const ISLAND := preload("res://world/island_catalog.gd")
const SITES := preload("res://world/points_of_interest.gd")
const DEPTHS := preload("res://dungeons/dungeon.gd")
const ITEMS := preload("res://loot/loot_catalog.gd")
const MONSTER := preload("res://enemies/enemy.gd")
const DROP := preload("res://loot/drop.gd")
const HERO := preload("res://player/player.gd")
const LEVELS := preload("res://player/progression.gd")
const QUESTS := preload("res://village/quests.gd")
const CLASSES := preload("res://player/classes.gd")
const VERSION := 6
const DANGER := preload("res://world/danger.gd")

static func _area(parent: Node) -> Dictionary:
	var mobs := []
	var drops := []
	for child in parent.get_children():
		if child.is_queued_for_deletion():
			continue
		if child is MONSTER and child.health > 0:
			mobs.append([child.species, child.position, child.health, child.level])
		elif child is DROP and not child.taken:
			drops.append([child.item_id, child.position, child.quantity])
	return {"mobs": mobs, "drops": drops}

static func capture(world) -> Dictionary:
	var hero = world.player
	var bag = world.inventory
	var floor_number: int = world.dungeon.level if world.dungeon_active else 0
	var underground := {}
	if floor_number:
		underground = _area(world.dungeon.contents)
		underground.bonus_room = world.dungeon.bonus_room
	var surface_pos: Vector2 = world.dungeon.original_position if floor_number else hero.position
	return {
		"version": VERSION, "date": Time.get_datetime_string_from_system(false, true),
		"zone": world.zone, "floor": floor_number, "position": hero.position,
		"surface_position": surface_pos, "facing": hero.facing, "health": hero.health,
		"tips": world.seen_tips.keys(), "milestones": world.milestones.duplicate(), "pin": bag.pin, "class_id": bag.class_id, "class_history": world.class_history.duplicate(true),
		"progression": hero.progression.snapshot(), "quests": world.quests.snapshot(),
		"gold": bag.gold, "stacks": bag.stacks.duplicate(),
		"shield": bag.equipped_shield, "guard": hero.guard, "guard_delay": hero.guard_delay,
		"tonic": hero.buff_kind, "duration": hero.buff_left,
		"weapon": bag.equipped_weapon, "armor": bag.equipped_armor, "accessory": bag.equipped_accessory,
		"visited": world.visited.keys(), "secrets": world.discoveries.keys(),
		"clues": world.clues.keys(), "claimed": world.claimed_treasures.keys(),
		"surface": _area(world.zone_root), "underground": underground,
		"respawn": world.respawn_left, "spawn_rng": world.rng.state, "loot_rng": world.loot_rng.state,
	}

static func _inside(point, bounds: Vector2) -> bool:
	return point is Vector2 and point.is_finite() and Rect2(Vector2.ZERO, bounds).has_point(point)

static func _valid_area(area, size: Vector2, version: int) -> bool:
	if not area is Dictionary or not area.get("mobs") is Array or not area.get("drops") is Array:
		return false
	for mob in area.mobs:
		if not mob is Array or mob.size() not in [3, 4] or not mob[0] is int or mob[0] < 0 or mob[0] >= MONSTER.TOTAL_SPECIES:
			return false
		if not _inside(mob[1], size) or not mob[2] is int or mob[2] <= 0:
			return false
		if version >= 6:
			if mob.size() != 4 or not mob[3] is int or mob[3] < 1 or mob[3] > MONSTER.LEVEL_CAP:
				return false
			if mob[2] > MONSTER.hp_at(mob[0], mob[3]):
				return false
	for drop in area.drops:
		if not drop is Array or drop.size() != 3 or not drop[0] is String or not ITEMS.has_item(drop[0]):
			return false
		if not _inside(drop[1], size) or not drop[2] is int or drop[2] <= 0:
			return false
	return true

static func _levels(data: Dictionary, profile = null):
	var state = data.get("progression") if profile == null else profile
	if data.version >= 5 or not state is Dictionary:
		return state
	state = state.duplicate(true)
	if data.version < 4:
		state.mastery = [false, false, false, false, false, false]
		state.art_cd = 0.0
	if state.get("skills") is Array:
		if data.version == 2 and state.skills.size() == 9:
			state.skills.append_array([false, false, false])
		if state.skills.size() == 12:
			state.skills.append_array([false, false, false])
	if state.get("mastery") is Array and state.mastery.size() == 6:
		state.mastery.append_array([false, false, false])
	state.dispel_cd = 0.0
	return state

static func _valid_loadout(data: Dictionary) -> bool:
	if not data.get("shield") is String:
		return false
	var shield := ITEMS.item(data.shield)
	if data.shield != "" and (shield.get("slot") != "shield" or ITEMS.two_handed(data.weapon)):
		return false
	for field in ["guard", "guard_delay", "duration"]:
		if not data.get(field) is float or not is_finite(data[field]) or data[field] < 0:
			return false
	if data.guard > shield.get("guard", 0) or data.guard_delay > 2.0 or data.duration > 45.0:
		return false
	return data.get("tonic") in ["might", "haste"] if data.duration > 0 else data.get("tonic") == ""

static func valid(data) -> bool:
	if not data is Dictionary or data.get("version") not in [1, 2, 3, 4, 5, VERSION] or not data.get("date") is String:
		return false
	if not data.get("zone") is Vector2i or not ISLAND.contains(data.zone):
		return false
	for field in ["floor", "health", "gold", "spawn_rng", "loot_rng"]:
		if not data.get(field) is int:
			return false
	if not data.get("respawn") is float or not is_finite(data.respawn) or data.gold < 0:
		return false
	if data.floor < 0 or data.floor > DEPTHS.FLOORS or not _inside(data.get("surface_position"), ISLAND.SIZE):
		return false
	if not _inside(data.get("position"), DEPTHS.SIZE if data.floor else ISLAND.SIZE):
		return false
	if not data.get("facing") in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		return false
	if not data.get("stacks") is Dictionary:
		return false
	for id in data.stacks:
		if not id is String or not ITEMS.has_item(id) or not data.stacks[id] is int or data.stacks[id] <= 0:
			return false
	for slot in ["weapon", "armor", "accessory"]:
		if not data.get(slot) is String or (data[slot] != "" and ITEMS.item(data[slot]).get("slot") != slot):
			return false
	var capacity := HERO.MAX_HEALTH + int(ITEMS.item(data.armor).get("hp", 0))
	if data.version >= 3 and not _valid_loadout(data):
		return false
	if data.version >= 5:
		if not data.get("pin") is String or (data.pin != "" and ITEMS.recipe(data.pin).is_empty()):
			return false
		if not data.get("milestones") is Array:
			return false
		var used := {}
		for key in data.milestones:
			if not key is int or key < 0 or key >= 6 or used.has(key):
				return false
			used[key] = true
		if not data.get("tips") is Array:
			return false
		for id in data.tips:
			if not id is String:
				return false
	if data.version >= 4:
		if not CLASSES.valid_id(data.get("class_id")) or not data.get("class_history") is Dictionary:
			return false
		if not CLASSES.compatible(data.class_id, data.weapon, data.shield, data.armor):
			return false
		for id in data.class_history:
			if not CLASSES.valid_id(id) or id == data.class_id or not data.class_history[id] is Dictionary or not LEVELS.valid(_levels(data, data.class_history[id])):
				return false
	if data.version >= 2:
		if not LEVELS.valid(_levels(data)) or not QUESTS.valid(data.get("quests")):
			return false
		capacity += LEVELS.extra_hp(data.progression)
	if data.health <= 0 or data.health > capacity:
		return false
	for key in ["visited", "secrets", "clues", "claimed"]:
		if not data.get(key) is Array:
			return false
	if not data.zone in data.visited or (data.floor and not data.zone in data.secrets):
		return false
	for coord in data.visited:
		if not coord is Vector2i or not ISLAND.contains(coord):
			return false
	var known_ids := []
	for coord in data.secrets + data.clues:
		if not coord in data.visited or not coord in SITES.SECRET_SECTORS:
			return false
		var site := ISLAND.location_id(coord)
		known_ids.append(site)
		for floor_index in range(1, DEPTHS.FLOORS + 1):
			known_ids.append(1000 + site * 10 + floor_index)
	for id in data.claimed:
		if not id in known_ids:
			return false
	if not _valid_area(data.get("surface"), ISLAND.SIZE, data.version):
		return false
	if data.floor:
		if not _valid_area(data.get("underground"), DEPTHS.SIZE, data.version):
			return false
		if data.version >= 6 and not data.underground.get("bonus_room") is bool:
			return false
	return true

static func _encounter(data: Dictionary, below: bool) -> Dictionary:
	var area: Dictionary = data.underground if below else data.surface
	if data.version >= 6:
		return area
	# Old saves used hero-scaled health. Convert once, preserving damage.
	var converted := area.duplicate(true)
	var old_level := clampi(data.progression.level, 1, 20) if data.version == 5 else 1
	for i in converted.mobs.size():
		var mob: Array = converted.mobs[i]
		var base: int = MONSTER.BASE_HP[mob[0]]
		var growth := 0.3 + base * 0.07 if mob[0] < 8 else base * 0.075
		var previous := base + roundi((old_level - 1) * growth)
		var rank := DANGER.level_for(data.zone, mob[0], i, data.floor if below else 0)
		var maximum := MONSTER.hp_at(mob[0], rank)
		var hp := clampi(roundi(float(mob[2]) / previous * maximum), 1, maximum)
		converted.mobs[i] = [mob[0], mob[1], hp, rank]
	return converted

static func location(data: Dictionary) -> String:
	if data.floor:
		var id := ISLAND.location_id(data.zone)
		if data.underground.get("bonus_room", false):
			return "HIDDEN VAULT / %d" % data.floor
		if data.zone in SITES.MOUNTAINS:
			return "%s / F%d" % [DEPTHS.MOUNTAIN_NAMES[id % DEPTHS.MOUNTAIN_NAMES.size()], data.floor]
		return "%s / B%d" % [DEPTHS.NAMES[id % DEPTHS.NAMES.size()], data.floor]
	return str(ISLAND.sector(data.zone).name).to_upper()

static func restore(world, data: Dictionary) -> void:
	var bag = world.inventory
	if data.version >= 5:
		world.milestones = data.milestones.duplicate()
		bag.pin = data.pin
		for id in data.tips:
			world.seen_tips[id] = true
	if data.version >= 4:
		bag.class_id = data.class_id
		for id in data.class_history:
			world.class_history[id] = _levels(data, data.class_history[id]).duplicate(true)
	else:
		bag.class_id = CLASSES.infer(data.weapon, data.armor, data.get("shield", "") if data.version >= 3 else "")
	world.player.set_class(bag.class_id)
	# Original saves start with an empty journal and level one.
	if data.version >= 2:
		world.player.progression.restore(_levels(data))
		world.quests.restore(data.quests)
	bag.stacks = data.stacks.duplicate()
	bag.gold = data.gold
	bag.equipped_weapon = data.weapon
	bag.equipped_armor = data.armor
	bag.equipped_accessory = data.accessory
	if data.version >= 3:
		bag.equipped_shield = data.shield
	bag.changed.emit()
	if data.version >= 3:
		world.player.guard = data.guard
		world.player.guard_delay = data.guard_delay
		world.player.apply_buff(data.tonic, data.duration)
	for coord: Vector2i in data.visited:
		var sector := ISLAND.sector(coord)
		world.visited[coord] = sector.name
		var points := SITES.generate(coord, sector.layout)
		world.poi_cache[coord] = points
		if coord in data.secrets:
			world.discoveries[coord] = points.secret
		if coord in data.clues:
			world.clues[coord] = Vector2(points.secret).snapped(Vector2(96, 96))
	for id in data.claimed:
		world.claimed_treasures[id] = true
	var hero = world.player
	hero.position = data.surface_position
	hero.health = data.health
	world.last_hp = hero.health
	world._load_zone(data.zone, _encounter(data, false))
	world.respawn_left = data.respawn
	world.rng.state = data.spawn_rng
	world.loot_rng.state = data.loot_rng
	if data.floor:
		world._enter_dungeon(ISLAND.location_id(data.zone), data.floor, _encounter(data, true))
	hero.position = data.position
	hero.facing = data.facing
	hero.invulnerable_left = 1.5
	hero.get_node("Camera2D").reset_smoothing()
	hero.health_changed.emit(hero.health, hero.max_health)
	world._update_minimap()
	world.hud.show_notice("JOURNEY RESUMED")

