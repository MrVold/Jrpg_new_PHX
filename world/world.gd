extends Node2D

signal checkpoint_requested
const PROGRESS := preload("res://saves/progress.gd")
const CLASSES := preload("res://player/classes.gd")
const LEVELS := preload("res://player/progression.gd")
var start_class := 0
const DANGER := preload("res://world/danger.gd")
var actions := preload("res://world/action_bar.gd").new()
var seen_tips := {}
var milestones := []
var tips_enabled := true
var tip_queue := {}
var effects_volume := 0.8
var class_history := {}
var picker = preload("res://menus/class_picker.gd").new()
var initial_state: Dictionary = {}

const CATALOG := preload("res://world/island_catalog.gd")
const GEO := preload("res://world/sector_geometry.gd")
const DECOR := preload("res://world/sector_decor.gd")
const COAST := preload("res://world/coast.gd")
const PLAYER := preload("res://player/player.tscn")
const ENEMY := preload("res://enemies/enemy.tscn")
const BOLT := preload("res://enemies/wisp_bolt.tscn")
const ATMOSPHERE := preload("res://world/atmosphere.gd")
const EXITS := preload("res://world/exit_markers.gd")
const POI := preload("res://world/points_of_interest.gd")
const STRUCTURE := preload("res://dungeons/structure.gd")
const ENTRANCE := preload("res://dungeons/entrance.gd")
const DUNGEON := preload("res://dungeons/underworld.tscn")
const NPC := preload("res://village/npc.gd")
const DIALOGUE := preload("res://village/dialogue.gd")
const QUESTS := preload("res://village/quests.gd")
const QUEST_PANEL := preload("res://village/quest_panel.gd")
const CHARACTER_PANEL := preload("res://player/character_panel.gd")
const SQUARE := preload("res://world/market_square.gd")
const DEPTH_MAP := preload("res://dungeons/depth_map.gd")
const INVENTORY := preload("res://loot/inventory.gd")
const INVENTORY_PANEL := preload("res://loot/inventory_panel.gd")
const LOOT := preload("res://loot/loot_catalog.gd")
const DROP := preload("res://loot/drop.tscn")
const IMPACT := preload("res://effects/impact.gd")
const SPECIES_TINTS := [
	Color("#db94d9"), Color("#a6c27a"), Color("#77d7d0"),
	Color("#e2b461"), Color("#b895e3"), Color("#d66b80"),
	Color("#528e9c"), Color("#7566ae")
]
const MONSTER := preload("res://enemies/enemy.gd")
const SPECIES_COUNT := MONSTER.SPECIES_COUNT
const KILL_XP := [12, 14, 16, 22, 16, 18, 20, 24]
const SOUNDS := {
	"swing": preload("res://audio/swing.wav"), "hit": preload("res://audio/hit.wav"),
	"hurt": preload("res://audio/hurt.wav"), "clear": preload("res://audio/clear.wav"),
}
const ENEMY_CAP := 14
const RESPAWN_INTERVAL := 14.0

@onready var actors: Node2D = $Actors
@onready var hud = $HUD/Display
@onready var terrain: Sprite2D = $Terrain
var player
var zone_root: Node2D
var atmosphere
var exits
var zone := CATALOG.START
var visited: Dictionary = {}
var layout: Dictionary
var obstacles: Array[Rect2] = []
var map_open := false
var remaining := 0
var respawn_left := RESPAWN_INTERVAL
var map_refresh := 0.0
var last_hp := 6
var recovery_pending := false
var rng := RandomNumberGenerator.new()
var loot_rng := RandomNumberGenerator.new()
var inventory = INVENTORY.new()
var inventory_panel
var inventory_open := false
var dungeon
var dungeon_active := false
var entrance
var poi_data: Dictionary
var poi_cache: Dictionary = {}
var discoveries: Dictionary = {}
var clues: Dictionary = {}
var claimed_treasures: Dictionary = {}
var suspended_groups: Dictionary = {}
var prompt := ""
var villagers: Array[Node2D] = []
var dialogue
var depth_map
var in_dialogue := false
var changing_gear := false
var quests = QUESTS.new()
var quest_panel
var character_panel

func _ready() -> void:
	exits = EXITS.new()
	$ExitMarkers.add_child(exits)
	atmosphere = ATMOSPHERE.new()
	add_child(atmosphere)
	player = PLAYER.instantiate()
	player.position = CATALOG.START_POSITION
	actors.add_child(player)
	player.health_changed.connect(_on_health_changed)
	player.player_defeated.connect(_on_player_defeated)
	player.attack_started.connect(_play_sound.bind("swing"))
	loot_rng.randomize()
	$HUD.add_child(picker)
	picker.picked.connect(_change_class)
	picker.cancelled.connect(_cancel_change)
	inventory.scroll_requested.connect(_open_class_picker)
	inventory.healing_requested.connect(_drink_heal)
	inventory.tonic_requested.connect(_drink_tonic)
	inventory.changed.connect(_on_inventory_changed)
	inventory_panel = INVENTORY_PANEL.new()
	$HUD.add_child(inventory_panel)
	inventory_panel.set_inventory(inventory)
	inventory_panel.hide()
	dialogue = DIALOGUE.new()
	$HUD.add_child(dialogue)
	dialogue.hide()
	dialogue.closed.connect(_end_dialogue)
	dialogue.clue_requested.connect(_mark_clue)
	dialogue.service_requested.connect(_open_service)
	dialogue.quest_requested.connect(_open_quests)
	quests.changed.connect(_on_quests_changed)
	quests.accepted.connect(func(title): hud.show_notice("ACCEPTED / " + title.to_upper()))
	quests.rewarded.connect(_award_xp)
	quest_panel = QUEST_PANEL.new()
	quest_panel.world = self
	character_panel = CHARACTER_PANEL.new()
	for panel in [quest_panel, character_panel]:
		$HUD.add_child(panel)
		panel.hide()
		panel.closed.connect(_close_panel.bind(panel))
	player.progression.changed.connect(_on_progression_changed)
	hud.hero = player
	actions.hero = player
	$HUD.add_child(actions)
	depth_map = DEPTH_MAP.new()
	$HUD.add_child(depth_map)
	depth_map.hide()
	terrain.z_index = -3
	$Coast.z_index = -2
	if initial_state.is_empty():
		player.set_class(start_class)
		inventory.adopt_class(start_class, false)
		inventory.add_item("healing_draught", 2)
		_load_zone(CATALOG.START)
	else:
		PROGRESS.restore(self, initial_state)
		initial_state = {}
	_check_tips()

func _exit_tree() -> void:
	CATALOG.release_terrain()

func _load_zone(coord: Vector2i, saved_area: Dictionary = {}) -> void:
	if not CATALOG.contains(coord):
		return
	var first_load := not is_instance_valid(zone_root)
	if is_instance_valid(zone_root):
		zone_root.queue_free()
		actors.remove_child(zone_root)
	zone = coord
	prompt = ""
	hud.set_prompt("")
	villagers.clear()
	var sector: Dictionary = CATALOG.sector(zone)
	layout = sector.layout
	visited[zone] = sector.name
	rng.seed = CATALOG.seed_at(zone)
	terrain.texture = CATALOG.terrain(zone)
	CATALOG.warm_neighbors(zone)
	terrain.flip_h = sector.flip_x
	terrain.flip_v = sector.flip_y
	$Coast.configure(zone)
	exits.configure(zone)
	zone_root = Node2D.new()
	player.arts.active = 0.0
	player.arts.flash = 0.0
	player.projectile_root = zone_root
	zone_root.y_sort_enabled = true
	actors.add_child(zone_root)
	obstacles.clear()
	_build_edges()
	_build_water()
	_build_points_of_interest()
	_build_decor(sector)
	atmosphere.configure(layout)
	remaining = 0
	respawn_left = RESPAWN_INTERVAL
	if saved_area.is_empty():
		for i in range(ENEMY_CAP):
			var boss := i == ENEMY_CAP - 1
			var pos := _boss_spawn() if boss else _find_spawn()
			if pos != Vector2.INF:
				_spawn_enemy(pos, _boss_species() if boss else i % SPECIES_COUNT)
	else:
		for mob in saved_area.mobs:
			_spawn_enemy(mob[1], mob[0], mob[2], mob[3])
		for drop in saved_area.drops:
			_create_drop(zone_root, drop[1], drop[0], drop[2])
	hud.set_zone(sector.name, zone, visited, layout, sector.thumbnail, sector.flip_x, sector.flip_y)
	_update_hud_pois()
	hud.update_status(player.health, player.max_health, remaining)
	if not first_load:
		_check_tips()
		hud.show_notice(sector.name.to_upper())
		checkpoint_requested.emit()
	_update_minimap()

func _build_decor(sector: Dictionary) -> void:
	for item: Dictionary in DECOR.generate(zone, layout, sector.id):
		var pos: Vector2 = item.pos
		if poi_data.market and Rect2(poi_data.square - Vector2(163, 99), Vector2(326, 202)).has_point(pos):
			continue
		var blocked := false
		for rect in obstacles:
			if rect.grow(34).has_point(pos):
				blocked = true
				break
		if blocked:
			continue
		var kind: String = item.kind
		if kind == "tree":
			_add_prop(pos, sector.trees[item.variant], Vector2(0, -30), Vector2(22, 14))
		elif kind == "stone":
			_add_prop(pos, preload("res://art/stone.png"), Vector2(0, -11), Vector2(16, 10))
		elif kind in ["reeds", "mushroom"]:
			var sprite := Sprite2D.new()
			sprite.texture = CATALOG.FEATURES[kind]
			sprite.position = pos + Vector2(0, -20)
			zone_root.add_child(sprite)
		else:
			_add_prop(pos, CATALOG.FEATURES[kind], Vector2(0, -20), Vector2(20, 12))
	var landmark: Texture2D = CATALOG.LANDMARKS[layout.landmark]
	_add_prop(layout.center, landmark, Vector2(0, -32 if layout.landmark == "arch" else -38), Vector2(62, 18), layout.landmark == "arch")

func _build_points_of_interest() -> void:
	poi_data = POI.generate(zone, layout)
	poi_cache[zone] = poi_data
	if poi_data.market:
		var square = SQUARE.new()
		square.position = poi_data.square
		square.z_index = -1
		square.market_seed = CATALOG.seed_at(zone)
		zone_root.add_child(square)
	for person in poi_data.villagers:
		var npc = NPC.new()
		npc.configure(person.role, visited[zone], CATALOG.location_id(zone))
		npc.position = person.pos
		zone_root.add_child(npc)
		villagers.append(npc)
		npc.quest_mark = quests.mark(npc, inventory)
		obstacles.append(Rect2(npc.position - Vector2(33, 39), Vector2(66, 50)))
	for item: Dictionary in poi_data.structures:
		var structure = STRUCTURE.new()
		structure.kind = item.kind
		structure.position = item.pos
		zone_root.add_child(structure)
		var dimensions := Vector2(64, 28)
		obstacles.append(Rect2(Vector2(item.pos) - dimensions / 2.0, dimensions))
	entrance = null
	if poi_data.secret != Vector2.INF:
		entrance = ENTRANCE.new()
		entrance.mountain = zone in POI.MOUNTAINS
		entrance.entrance_id = CATALOG.location_id(zone)
		entrance.position = poi_data.secret
		zone_root.add_child(entrance)
		if discoveries.has(zone):
			entrance.reveal()
		obstacles.append(Rect2(Vector2(poi_data.secret) - Vector2(32, 8), Vector2(64, 16)))

func _update_hud_pois() -> void:
	var secret := Vector2.INF
	if discoveries.has(zone):
		secret = discoveries[zone]
	hud.set_points(poi_data.structures, secret, poi_data.villagers)
	hud.clue = clues.get(zone, Vector2.INF) if not discoveries.has(zone) else Vector2.INF

func _mark_clue() -> void:
	if is_instance_valid(entrance) and not discoveries.has(zone):
		# Point to the search area. The precise marker appears after discovery.
		clues[zone] = entrance.position.snapped(Vector2(96, 96))
		_update_hud_pois()
		checkpoint_requested.emit()

func _update_secret(pos: Vector2) -> void:
	var next_prompt := ""
	if is_instance_valid(entrance):
		var distance: float = entrance.position.distance_to(pos)
		if distance < 92 and not discoveries.has(zone):
			discoveries[zone] = entrance.position
			entrance.reveal()
			hud.show_notice("HIDDEN ASCENT DISCOVERED" if entrance.mountain else "HIDDEN STAIR DISCOVERED")
			_tip("atlas", "M MAP / SELECT A DISCOVERED STAIR TO SEE ITS BOSS REWARD")
			_update_hud_pois()
			checkpoint_requested.emit()
		if entrance.can_enter(player.global_position):
			next_prompt = "E CLIMB MOUNTAIN" if entrance.mountain else "E ENTER HIDDEN DUNGEON"
	if next_prompt.is_empty():
		var person = _nearest_npc()
		if person:
			next_prompt = "E TALK / %s / %s" % [str(person.display_name).to_upper(), str(person.role).to_upper()]
	if next_prompt != prompt:
		prompt = next_prompt
		hud.set_prompt(prompt)

func _nearest_npc():
	var best := 50.0
	var result = null
	for npc in villagers:
		var distance: float = player.global_position.distance_to(npc.global_position)
		if distance < best:
			best = distance
			result = npc
	return result

func _local_hint() -> String:
	if zone == CATALOG.START:
		return "GO EAST PAST THE SMITH. LOOK FOR GLOWING STONES AND PRESS E AT THE STAIRS."
	if is_instance_valid(entrance):
		var offset: Vector2 = entrance.position - poi_data.square
		var compass := ["EAST", "SOUTHEAST", "SOUTH", "SOUTHWEST", "WEST", "NORTHWEST", "NORTH", "NORTHEAST"]
		var side: String = compass[posmod(roundi(offset.angle() * 4.0 / PI), 8)]
		if entrance.mountain:
			return "A SECRET TRAIL CLIMBS THE RIDGE %s OF HERE. LOOK FOR STONE STEPS." % side
		if discoveries.has(zone):
			return "YOUR MAP SHOWS THE STAIRS %s OF HERE IN PURPLE." % side
		return "LOOK FOR GLOWING STONES %s OF HERE. I MARKED THE AREA ON YOUR MINIMAP." % side
	var closest: Vector2i = CATALOG.START
	for site: Vector2i in POI.SECRET_SECTORS:
		if zone.distance_squared_to(site) < zone.distance_squared_to(closest):
			closest = site
	return "SEARCH FOR GLOWING STONES IN %s." % str(CATALOG.sector(closest).name).to_upper()

func _talk(npc) -> void:
	in_dialogue = true
	_set_simulation_paused(true)
	quests.visit(npc)
	dialogue.open(npc, _local_hint())

func _end_dialogue() -> void:
	in_dialogue = false
	_set_simulation_paused(false)

func _open_service(mode: String) -> void:
	if mode == "craft":
		_tip("craft", "P AT THE FORGE / PIN A RECIPE TO PROTECT MATERIALS IN YOUR BAG")
	in_dialogue = false
	_set_inventory_open(true, mode)

func _open_class_picker() -> void:
	if inventory.count("class_scroll") < 1:
		return
	var levels := {inventory.class_id: player.progression.level}
	for id in class_history:
		levels[id] = class_history[id].level
	inventory_panel.hide()
	inventory_open = true
	_set_simulation_paused(true)
	picker.open(inventory.class_id, levels)

func _cancel_change() -> void:
	picker.hide()
	inventory_panel.show()

func _change_class(id: int) -> void:
	var previous: int = inventory.class_id
	if previous == id or not CLASSES.valid_id(id) or inventory.count("class_scroll") < 1:
		_cancel_change()
		return
	var hp: int = player.health
	class_history[previous] = player.progression.snapshot()
	var next: Dictionary = class_history.get(id, LEVELS.new().snapshot())
	class_history.erase(id)
	player.set_class(id)
	player.progression.restore(next)
	inventory.adopt_class(id, true)
	player.health = mini(hp, player.max_health)
	player.health_changed.emit(player.health, player.max_health)
	picker.hide()
	_set_inventory_open(false)
	player.suppress_menu_attack = true
	hud.show_notice("%s / LV %d" % [inventory.class_label(), player.progression.level])
	checkpoint_requested.emit()

func _open_quests(npc = null) -> void:
	in_dialogue = false
	_set_simulation_paused(true)
	quest_panel.open(quests, inventory, npc)

func _close_panel(panel) -> void:
	panel.hide()
	player.suppress_menu_attack = true
	_set_simulation_paused(false)

func _refresh_quests() -> void:
	for npc in villagers:
		npc.quest_mark = quests.mark(npc, inventory)
		npc.queue_redraw()

func _on_quests_changed() -> void:
	_check_tips()
	_refresh_quests()
	checkpoint_requested.emit()

func _tip(id: String, message: String) -> void:
	if not seen_tips.has(id) and tips_enabled:
		tip_queue[id] = message

func _check_tips() -> void:
	if not initial_state.is_empty() or player.class_id < 0:
		return
	var p = player.progression
	_tip("first", "WASD MOVE   SHIFT RUN   J ATTACK   E INTERACT   ESC MENU")
	var art: String = preload("res://player/class_arts.gd").ACTIONS[player.class_id]
	_tip(art, "V " + art + "    L CLASS ARTS / SPEND YOUR MASTERY POINT")
	if not player.shield.is_empty():
		_tip("guard", "HOLD B TO BLOCK. RELEASE TO RECOVER GUARD.")
	if p.level >= 2:
		_tip("level", "C RAISE STATS    K LEARN SKILLS    L CLASS ARTS")
	var unlocks := {0:"F CYCLONE", 3:"R SLIPSTREAM", 12:"G DISPEL NEARBY ENEMY BOLTS"}
	for key in unlocks:
		if p.skills[key]:
			_tip("skill%d" % key, unlocks[key])
	if inventory.count("class_scroll") > 0:
		_tip("scroll", "I BAG / USE CLASS SCROLL TO CHANGE CLASS AND KEEP PROGRESS")
	if not quests.records.is_empty():
		_tip("quest", "Q JOURNAL / RETURN TO THE GIVER TO CLAIM REWARDS")
	if visited.size() >= 4:
		_tip("board", "Q THEN B / CLAIM ISLAND MILESTONES FOR EXPLORATION")
	if dungeon_active:
		_tip("depth", "M FLOOR MAP    WEST TO RETURN    EAST TO ADVANCE")

func _on_progression_changed() -> void:
	_check_tips()
	hud.queue_redraw()
	checkpoint_requested.emit()

func _award_xp(amount: int, message: String = "") -> void:
	var gained: int = player.progression.award(amount)
	if gained > 0:
		_play_sound("clear")
		message = ("LEVEL %d" % player.progression.level if message.is_empty() else message + " / LV %d" % player.progression.level)
	hud.show_notice(("" if message.is_empty() else message + "  ") + "+%d XP" % amount)

func _reward_kill(enemy, depth: int) -> void:
	_enemy_burst(enemy)
	_drop_loot(enemy, depth)
	player.on_kill()
	quests.record_kill(enemy.species, depth)
	var boss: bool = enemy.species >= SPECIES_COUNT
	var base: int = 200 if enemy.species >= MONSTER.FIRST_LORD else 80 if boss else KILL_XP[enemy.species]
	var title: String = MONSTER.BOSS_NAMES[enemy.species - SPECIES_COUNT] if boss else ""
	# Match increasing encounter time without multiplying boss rewards.
	var earned := roundi((base + 3 * depth) * (1.0 + (enemy.level - 1) * 0.04))
	_award_xp(earned, title.to_upper())

func _add_prop(pos: Vector2, texture: Texture2D, offset: Vector2, dimensions: Vector2, passage: bool = false) -> void:
	var body := StaticBody2D.new()
	body.position = pos
	body.collision_layer = 2
	body.collision_mask = 0
	zone_root.add_child(body)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = offset
	body.add_child(sprite)
	if passage:
		for x in [-29.0, 29.0]:
			var pillar := Vector2(x, 0)
			var size := Vector2(18, 12)
			_add_rectangle(body, pillar, size)
			obstacles.append(Rect2(pos + pillar - size / 2.0, size))
	else:
		_add_rectangle(body, Vector2.ZERO, dimensions)
		obstacles.append(Rect2(pos - dimensions / 2.0, dimensions))

func _add_rectangle(body: StaticBody2D, pos: Vector2, dimensions: Vector2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	var collision := CollisionShape2D.new()
	collision.position = pos
	collision.shape = shape
	body.add_child(collision)

func _build_edges() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	zone_root.add_child(body)
	for side: Vector2i in CATALOG.DIRECTIONS:
		if not CATALOG.contains(zone + side):
			var shape := CollisionPolygon2D.new()
			shape.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
			shape.polygon = COAST.edge_polygon(side, -2.0, zone)
			body.add_child(shape)
		elif side.x != 0:
			var x := 0.0 if side == Vector2i.LEFT else CATALOG.SIZE.x
			var segment := CATALOG.SIZE.y / 2.0 - 60.0
			_add_rectangle(body, Vector2(x, segment / 2.0), Vector2(40, segment))
			_add_rectangle(body, Vector2(x, CATALOG.SIZE.y - segment / 2.0), Vector2(40, segment))
		else:
			var y := 0.0 if side == Vector2i.UP else CATALOG.SIZE.y
			var segment := CATALOG.SIZE.x / 2.0 - 60.0
			_add_rectangle(body, Vector2(segment / 2.0, y), Vector2(segment, 40))
			_add_rectangle(body, Vector2(CATALOG.SIZE.x - segment / 2.0, y), Vector2(segment, 40))

func _build_water() -> void:
	# Merge 16-pixel water cells into horizontal collision strips.
	var body := StaticBody2D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	zone_root.add_child(body)
	const CELL := 16
	const HALF := Vector2(CELL, CELL) / 2.0
	var columns := int(CATALOG.SIZE.x) / CELL
	var rows := int(CATALOG.SIZE.y) / CELL
	# Test only cells near a lake or river. Most of a sector is dry land.
	var near := PackedByteArray()
	near.resize(columns * rows)
	for bounds: Rect2 in GEO.water_bounds(layout):
		var from := Vector2i((bounds.position / CELL).floor()).maxi(0)
		var to := Vector2i((bounds.end / CELL).ceil()).min(Vector2i(columns, rows))
		for row in range(from.y, to.y):
			for column in range(from.x, to.x):
				near[row * columns + column] = 1
	for row in rows:
		var y := row * CELL
		var start := -1
		for column in columns + 1:
			var x := column * CELL
			var wet := column < columns and near[row * columns + column] == 1 and GEO.water_at(Vector2(x, y) + HALF, layout)
			if wet and start < 0:
				start = x
			elif not wet and start >= 0:
				_add_rectangle(body, Vector2((start + x) / 2.0, y + CELL / 2.0), Vector2(x - start, CELL))
				start = -1

func _boss_species() -> int:
	return SPECIES_COUNT + posmod(zone.x - CATALOG.START.x + 2 * (zone.y - CATALOG.START.y), MONSTER.FIRST_LORD - SPECIES_COUNT)

func _boss_spawn() -> Vector2:
	# Prefer clear trail edges, away from arrivals and the market.
	var start_angle := 0.0 if zone == CATALOG.START else float(CATALOG.location_id(zone))
	for radius in [450, 550, 675]:
		for i in range(32):
			var angle := start_angle + TAU * i / 32.0
			var pos: Vector2 = (poi_data.square + Vector2.from_angle(angle) * radius).round()
			if not Rect2(Vector2.ZERO, CATALOG.SIZE).grow(-120).has_point(pos):
				continue
			if GEO.path_distance(pos, layout.routes) < 70 and _is_open_spawn(pos):
				return pos
	return _find_spawn()

func _find_spawn() -> Vector2:
	for i in range(150):
		var pos := Vector2(rng.randf_range(110, CATALOG.SIZE.x - 110), rng.randf_range(110, CATALOG.SIZE.y - 110)).round()
		if _is_open_spawn(pos):
			return pos
	return Vector2.INF

func _is_open_spawn(pos: Vector2) -> bool:
	if COAST.is_coastal(pos, zone, 30) or not GEO.safe_spawn(pos, layout):
		return false
	if pos.distance_to(poi_data.square) < (348 if poi_data.market else 192):
		return false
	if pos.distance_to(player.position) < 160:
		return false
	for rect in obstacles:
		if rect.grow(18).has_point(pos):
			return false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.position.distance_to(pos) < 45:
			return false
	return true

func _spawn_enemy(pos: Vector2, species: int, hp: int = -1, saved_level := 0) -> void:
	var enemy = ENEMY.instantiate()
	enemy.species = species
	enemy.position = pos
	zone_root.add_child(enemy)
	enemy.scale_to(saved_level if saved_level > 0 else DANGER.level_for(zone, species, remaining))
	if hp > 0:
		enemy.health = mini(hp, enemy.max_health)
	enemy.defeated.connect(_on_enemy_defeated.bind(enemy))
	enemy.damaged.connect(_on_enemy_hit.bind(enemy))
	enemy.cast_requested.connect(_on_cast_requested.bind(enemy))
	enemy.set_physics_process(not map_open)
	remaining += 1

func _on_cast_requested(origin: Vector2, direction: Vector2, caster) -> void:
	var bolt = BOLT.instantiate()
	bolt.position = origin + direction * 12.0
	bolt.direction = direction
	bolt.damage = caster.bolt_damage
	zone_root.add_child(bolt)
	bolt.add_to_group("bolts")
	bolt.set_physics_process(not map_open)

func _physics_process(delta: float) -> void:
	if map_open or inventory_open or in_dialogue or character_panel.visible or quest_panel.visible or dungeon_active or recovery_pending or not is_instance_valid(player):
		return
	var p: Vector2 = player.position
	_update_secret(p)
	var found: String = quests.search(zone, p)
	if not found.is_empty():
		hud.show_notice(found.to_upper())
	var mid := CATALOG.SIZE / 2.0
	var direction := Vector2i.ZERO
	if p.x < 16 and absf(p.y - mid.y) < 60: direction = Vector2i.LEFT
	elif p.x > CATALOG.SIZE.x - 16 and absf(p.y - mid.y) < 60: direction = Vector2i.RIGHT
	elif p.y < 16 and absf(p.x - mid.x) < 60: direction = Vector2i.UP
	elif p.y > CATALOG.SIZE.y - 16 and absf(p.x - mid.x) < 60: direction = Vector2i.DOWN
	if direction != Vector2i.ZERO and CATALOG.contains(zone + direction):
		_transition(direction)
		return
	respawn_left -= delta
	if respawn_left <= 0:
		respawn_left = RESPAWN_INTERVAL
		if remaining < ENEMY_CAP:
			var pos := _find_spawn()
			if pos != Vector2.INF:
				_spawn_enemy(pos, rng.randi_range(0, SPECIES_COUNT - 1))
				hud.update_status(player.health, player.max_health, remaining)
	map_refresh -= delta
	if map_refresh <= 0:
		map_refresh = 0.2
		_update_minimap()

func _transition(direction: Vector2i) -> void:
	if not direction in CATALOG.DIRECTIONS or not CATALOG.contains(zone + direction):
		return
	player.position = CATALOG.arrival_from(direction)
	player.velocity = Vector2.ZERO
	player.facing = Vector2(direction)
	player.get_node("Camera2D").reset_smoothing()
	_load_zone(zone + direction)
	player.invulnerable_left = maxf(player.invulnerable_left, 1.5)

func _update_minimap() -> void:
	hud.boss_pos = Vector2.INF
	var positions: Array[Vector2] = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			if enemy.species >= SPECIES_COUNT:
				hud.boss_pos = enemy.global_position
			else:
				positions.append(enemy.global_position)
	if dungeon_active:
		hud.set_dungeon_map(player.global_position, positions, dungeon.pillars, dungeon.partitions, dungeon.level, dungeon.FLOORS)
	else:
		hud.set_map_position(player.global_position, positions)

func _input(event: InputEvent) -> void:
	if not is_node_ready():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if picker.visible:
			picker.handle_key(key)
		elif character_panel.visible:
			character_panel.handle_key(key)
		elif quest_panel.visible:
			quest_panel.handle_key(key)
		elif in_dialogue:
			dialogue.handle_key(key)
		elif inventory_open:
			if key in [KEY_ESCAPE, KEY_I]:
				_set_inventory_open(false)
			else:
				inventory_panel.handle_key(key)
		elif key == KEY_I:
			if map_open:
				_set_map_open(false)
			_set_inventory_open(true)
		elif key == KEY_M or (key == KEY_ESCAPE and map_open):
			_set_map_open(not map_open)
		elif map_open:
			if key == KEY_T and not dungeon_active:
				_travel_to_market(hud.atlas.selected)
			elif not dungeon_active:
				hud.map_input(event)
		elif key == KEY_H:
			_quick_heal()
		elif key == KEY_Q:
			_open_quests()
		elif key == KEY_L:
			_set_simulation_paused(true)
			character_panel.open_class(player)
		elif key in [KEY_C, KEY_K]:
			_set_simulation_paused(true)
			character_panel.open(player, key == KEY_K)
		elif key in [KEY_F, KEY_R, KEY_V, KEY_G]:
			player.activate_skill(key)
		elif key == KEY_E and not dungeon_active:
			_update_secret(player.position)
			if is_instance_valid(entrance) and entrance.can_enter(player.global_position):
				_enter_dungeon(entrance.entrance_id)
			else:
				var person = _nearest_npc()
				if person:
					_talk(person)
		else:
			return
		get_viewport().set_input_as_handled()
	elif map_open and not dungeon_active and hud.map_input(event):
		get_viewport().set_input_as_handled()

func _travel_to_market(coord: Vector2i) -> void:
	if coord == zone or not visited.has(coord) or not coord in CATALOG.MARKETS:
		return
	_set_map_open(false)
	player.position = poi_cache[coord].square
	player.velocity = Vector2.ZERO
	player.invulnerable_left = 1.5
	player.get_node("Camera2D").reset_smoothing()
	_load_zone(coord)

func _set_map_open(open: bool) -> void:
	map_open = open
	_set_simulation_paused(open)
	if dungeon_active:
		depth_map.visible = open
		if open:
			depth_map.inspect(dungeon, player.position, get_tree().get_nodes_in_group("enemies"))
	else:
		hud.set_map_open(open, zone, visited, player.position, poi_cache, discoveries)

func _set_inventory_open(open: bool, mode: String = "bag") -> void:
	inventory_open = open
	if open:
		inventory_panel.set_mode(mode)
	inventory_panel.visible = open
	_set_simulation_paused(open)

func _set_simulation_paused(paused: bool) -> void:
	actions.visible = not paused
	player.set_physics_process(not paused)
	for group in ["enemies", "bolts", "drops"]:
		for node in get_tree().get_nodes_in_group(group):
			node.set_physics_process(not paused)

func _enter_dungeon(id: int, level: int = 1, saved_area: Dictionary = {}) -> void:
	if dungeon_active:
		return
	dungeon_active = true
	prompt = ""
	hud.set_prompt("")
	dungeon = DUNGEON.instantiate()
	player.attack_left = 0.0
	player.velocity = Vector2.ZERO
	add_child(dungeon)
	dungeon.exited.connect(_on_dungeon_exited)
	dungeon.floor_changed.connect(_on_dungeon_floor_changed)
	dungeon.enemy_spawned.connect(_on_dungeon_enemy_spawned)
	dungeon.treasure_found.connect(_on_dungeon_treasure)
	# The overworld stays loaded while its physics and group membership are suspended.
	for group in ["enemies", "bolts", "drops"]:
		var members := get_tree().get_nodes_in_group(group)
		suspended_groups[group] = members
		for node in members:
			node.remove_from_group(group)
	dungeon.zone_coord = zone
	dungeon.mountain = zone in POI.MOUNTAINS
	dungeon.claimed_ids = claimed_treasures
	dungeon.enter(player, id, claimed_treasures.has(id), level, saved_area)
	for drop in saved_area.get("drops", []):
		_create_drop(dungeon.contents, drop[1], drop[0], drop[2])
	_check_tips()
	actors.hide()
	actors.process_mode = Node.PROCESS_MODE_DISABLED
	$Terrain.hide()
	$Coast.hide()
	$ExitMarkers.hide()
	atmosphere.hide()
	hud.set_dungeon_mode(true, dungeon.level, dungeon.FLOORS)
	_update_minimap()

func _on_dungeon_exited() -> void:
	actors.process_mode = Node.PROCESS_MODE_INHERIT
	actors.show()
	$Terrain.show()
	$Coast.show()
	$ExitMarkers.show()
	atmosphere.show()
	for group in suspended_groups:
		for node in suspended_groups[group]:
			if is_instance_valid(node):
				node.add_to_group(group)
	suspended_groups.clear()
	player.arts.active = 0.0
	player.arts.flash = 0.0
	player.projectile_root = zone_root
	dungeon_active = false
	dungeon.queue_free()
	dungeon = null
	hud.set_dungeon_mode(false, 0, 0)
	player.invulnerable_left = 1.0
	hud.show_notice("RETURNED TO ISLAND")
	_update_secret(player.position)
	_update_minimap()
	checkpoint_requested.emit()

func _on_dungeon_floor_changed(level: int, total: int) -> void:
	player.arts.active = 0.0
	player.arts.flash = 0.0
	player.projectile_root = dungeon.contents
	hud.set_dungeon_mode(true, level, total)
	hud.dungeon_name = dungeon.title
	hud.show_notice("%s / %s%d" % [dungeon.title, "F" if dungeon.mountain else "B", level])
	_update_minimap()
	checkpoint_requested.emit()

func _on_dungeon_enemy_spawned(enemy) -> void:
	enemy.defeated.connect(_on_dungeon_enemy_defeated.bind(enemy))
	enemy.damaged.connect(_on_enemy_hit.bind(enemy))

func _on_dungeon_enemy_defeated(enemy) -> void:
	_reward_kill(enemy, dungeon.level)

func _on_enemy_hit(enemy) -> void:
	_play_sound("hit")
	if is_instance_valid(enemy):
		_spawn_impact(enemy.get_parent(), enemy.position + Vector2(0, -5), Color("#f3d28a"), false)

func _enemy_burst(enemy) -> void:
	if is_instance_valid(enemy):
		var tint: Color = SPECIES_TINTS[enemy.species] if enemy.species < SPECIES_COUNT else MONSTER.BOSS_TINTS[enemy.species - SPECIES_COUNT]
		_spawn_impact(enemy.get_parent(), enemy.position + Vector2(0, -4), tint, true)

func _spawn_impact(parent: Node, pos: Vector2, tint: Color, burst: bool) -> void:
	if not is_instance_valid(parent):
		return
	var effect = IMPACT.new()
	effect.position = pos
	effect.configure(tint, burst)
	parent.add_child(effect)

func _on_dungeon_treasure(id: int) -> void:
	if claimed_treasures.has(id):
		return
	claimed_treasures[id] = true
	# Local rolls keep a specific chest stable across reloads.
	var random := RandomNumberGenerator.new()
	random.seed = CATALOG.seed_at(zone) + id * 731 + 17
	var vault := id >= 1000
	var highland := zone in POI.MOUNTAINS
	var supplies := ["tide_pearl", "echo_fragment", "wisp_essence", "thorn_pollen", "moth_dust", "warden_core"]
	var extra: String = supplies[random.randi_range(0, supplies.size() - 1)]
	var quantity := random.randi_range(1, 3)
	inventory.add_item(extra, quantity)
	var tonic: String = ["might_tonic", "haste_tonic", "greater_draught"][random.randi_range(0, 2)]
	inventory.add_item(tonic)
	if not vault:
		inventory.add_item("class_scroll")
		inventory.add_item("deep_sigil")
	if vault or highland:
		var prize := LOOT.class_reward(inventory.class_id, 11 + posmod(id, 3))
		if highland or random.randf() < 0.35:
			inventory.add_item(prize)
			extra = prize
		else:
			extra = "astral_relic"
			inventory.add_item(extra)
	else:
		var gear: String = ["moon_blade", "wind_pin", "tide_plate", "dusk_band", "tower_shield"][random.randi_range(0, 4)]
		inventory.add_item(gear)
		extra = gear
	hud.show_notice(("VAULT / " if vault else "CACHE / SCROLL + ") + LOOT.item(extra).name.to_upper())

func _drink_heal(amount: int) -> void:
	player.heal(amount + int(player.progression.skills[player.Skill.REMEDY]))

func _drink_tonic(kind: String) -> void:
	player.apply_buff(kind, 45.0 if player.progression.skills[player.Skill.INFUSION] else 30.0)
	if player.progression.skills[player.Skill.ELIXIR]:
		player.heal(3)

func _quick_heal() -> void:
	if player.health >= player.max_health:
		hud.show_notice("FULL HEALTH")
		return
	if not inventory.activate("healing_draught") and not inventory.activate("greater_draught"):
		hud.show_notice("NO DRAUGHTS")

func _on_inventory_changed() -> void:
	if is_instance_valid(player):
		changing_gear = true
		player.set_gear(LOOT.item(inventory.equipped_weapon), LOOT.item(inventory.equipped_armor),
			LOOT.item(inventory.equipped_accessory), LOOT.item(inventory.equipped_shield))
		changing_gear = false
		_refresh_quests()
		_check_tips()
		hud.gold = inventory.gold
		hud.update_status(player.health, player.max_health, remaining)
		checkpoint_requested.emit()

func _drop_loot(enemy, depth: int) -> void:
	if not is_instance_valid(enemy) or not is_instance_valid(enemy.get_parent()):
		return
	if enemy.species >= MONSTER.FIRST_LORD:
		var reward := LOOT.class_reward(inventory.class_id, enemy.species)
		_create_drop(enemy.get_parent(), enemy.position + Vector2(0, -5), reward, 1)
	var item_id := LOOT.roll_drop(enemy.species, loot_rng, depth)
	_create_drop(enemy.get_parent(), enemy.position, item_id, 1)

func _create_drop(parent: Node, pos: Vector2, item_id: String, quantity: int) -> void:
	var drop = DROP.instantiate()
	drop.configure(item_id, quantity)
	drop.position = pos
	parent.add_child(drop)
	drop.add_to_group("drops")
	drop.collected.connect(inventory.add_item)

func _process(delta: float) -> void:
	var reading: bool = inventory_open or map_open or in_dialogue or character_panel.visible or quest_panel.visible
	hud.tips_paused = reading
	if not reading and tips_enabled and hud.tip_left <= 0 and not tip_queue.is_empty():
		var id: String = tip_queue.keys()[0]
		hud.tip = tip_queue[id]
		tip_queue.erase(id)
		seen_tips[id] = true
		checkpoint_requested.emit()
		hud.tip_left = 5.0
		hud.queue_redraw()
	if dungeon_active and not map_open and not inventory_open and not character_panel.visible and not quest_panel.visible:
		map_refresh -= delta
		if map_refresh <= 0:
			map_refresh = 0.2
			_update_minimap()

func _on_health_changed(current: int, maximum: int) -> void:
	if current < last_hp and not changing_gear:
		_tip("heal", "H QUICK HEAL / I OPEN BAG FOR TONICS AND GEAR")
		_play_sound("hurt")
		if is_instance_valid(player):
			_spawn_impact(player.get_parent(), player.position + Vector2(0, -5), Color("#e58483"), false)
	last_hp = current
	hud.update_status(current, maximum, remaining)

func _on_enemy_defeated(enemy) -> void:
	_reward_kill(enemy, 0)
	remaining = maxi(0, remaining - 1)
	if remaining == 0:
		_play_sound("clear")
		hud.show_notice("FIELD QUIET")
	hud.update_status(player.health, player.max_health, remaining)

func _on_player_defeated() -> void:
	if not recovery_pending:
		recovery_pending = true
		call_deferred("_recover_player")

func _recover_player() -> void:
	if not recovery_pending:
		return
	if dungeon_active and is_instance_valid(dungeon):
		player.position = dungeon.up + Vector2(35, 0)
	else:
		player.position = _recovery_position()
	player.velocity = Vector2.ZERO
	player.health = player.max_health
	player.invulnerable_left = 3.0
	player.get_node("Camera2D").reset_smoothing()
	player.health_changed.emit(player.health, player.max_health)
	hud.show_notice("RECOVERED IN ZONE")
	recovery_pending = false

func _recovery_position() -> Vector2:
	for radius in [100.0, 140.0, 180.0]:
		for i in range(12):
			var pos: Vector2 = Vector2(layout.center) + Vector2.DOWN.rotated(TAU * i / 12.0) * float(radius)
			if COAST.is_coastal(pos, zone, 24) or GEO.water_at(pos, layout, 20):
				continue
			var clear := true
			for rect in obstacles:
				if rect.grow(12).has_point(pos):
					clear = false
					break
			if clear:
				return pos
	return CATALOG.START_POSITION

func _play_sound(sound: String) -> void:
	if DisplayServer.get_name() == "headless" or effects_volume <= 0.0:
		return
	var voice := AudioStreamPlayer.new()
	voice.stream = SOUNDS[sound]
	voice.volume_db = -12.0 + linear_to_db(effects_volume)
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()
