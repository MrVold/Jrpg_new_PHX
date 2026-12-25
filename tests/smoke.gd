extends SceneTree

const CATALOG := preload("res://world/island_catalog.gd")
const COAST := preload("res://world/coast.gd")
const POI := preload("res://world/points_of_interest.gd")
const LOOT := preload("res://loot/loot_catalog.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")
	create_timer(180.0).timeout.connect(func(): printerr("Smoke test timed out"); quit(1))

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", message)

func _run() -> void:
	var found := {CATALOG.START: true}
	var pending: Array[Vector2i] = [CATALOG.START]
	while not pending.is_empty():
		var coord: Vector2i = pending.pop_back()
		for side: Vector2i in CATALOG.DIRECTIONS:
			var next := coord + side
			if CATALOG.contains(next) and not found.has(next):
				found[next] = true
				pending.append(next)
	check(found.size() == 51 and found.size() == CATALOG.sector_count(), "All sectors connected")
	var biomes := {}
	var secrets := 0
	for coord: Vector2i in found:
		var data := CATALOG.sector(coord)
		biomes[data.id] = true
		check(CATALOG.terrain(coord).get_size() == CATALOG.SIZE, "Full-size terrain")
		var points := POI.generate(coord, data.layout)
		check(points.structures.size() >= 5, "Structures in sector %s" % coord)
		if points.secret != Vector2.INF:
			secrets += 1
		for side: Vector2i in CATALOG.DIRECTIONS:
			if not CATALOG.contains(coord + side):
				var edge := COAST.edge_point(side, 500 if side.x != 0 else 800, 0)
				check(COAST.is_coastal(edge, coord), "Ocean boundary")
	check(biomes.size() == 12 and secrets == 32, "Biomes and secret sites")

	var scene = load("res://world/main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await physics_frame
	var hero = scene.player
	scene.inventory.unequip("weapon") # Check unarmed damage.
	check(scene.remaining == scene.ENEMY_CAP, "Population initialized")
	scene._spawn_enemy(hero.position + Vector2(0, -20), 0)
	var slime = get_nodes_in_group("enemies").back()
	hero.facing = Vector2.UP
	hero._start_attack()
	hero._apply_strike()
	check(slime.health == 2, "Facing strike applies damage")
	slime.take_damage(99)
	var drops := get_nodes_in_group("drops")
	check(drops.size() == 1 and LOOT.has_item(drops[0].item_id), "Defeated enemy drops valid loot")
	var pickup = drops[0]
	pickup.position = hero.position
	pickup.age = 1.0
	var count_before: int = scene.inventory.count(pickup.item_id)
	pickup._physics_process(0.01)
	check(scene.inventory.count(pickup.item_id) == count_before + 1, "Pickup enters inventory")
	scene.inventory.add_item("moon_blade")
	check(scene.inventory.activate("moon_blade") and hero.attack_bonus == 2, "Equipment increases damage")
	hero.take_damage(2)
	check(scene.inventory.activate("healing_draught") and hero.health == hero.MAX_HEALTH, "Potion heals")
	scene._set_map_open(true)
	check(not hero.is_physics_processing(), "Atlas pauses hero")
	var zoom_before: float = scene.hud.atlas.zoom
	var zoom_event := InputEventKey.new()
	zoom_event.pressed = true
	zoom_event.physical_keycode = KEY_EQUAL
	scene.hud.map_input(zoom_event)
	check(scene.hud.atlas.zoom > zoom_before, "Atlas zooms")
	scene._set_map_open(false)
	scene._set_inventory_open(true)
	check(scene.inventory_panel.visible and not hero.is_physics_processing(), "Inventory pauses play")
	scene._set_inventory_open(false)

	# Visit a designated secret sector and enter its hidden stair.
	scene._load_zone(Vector2i(2, 0))
	hero.position = scene.poi_data.secret
	scene._update_secret(hero.position)
	check(scene.discoveries.has(scene.zone) and scene.entrance.can_enter(hero.global_position), "Secret discovered")
	var overworld_count := get_nodes_in_group("enemies").size()
	scene._enter_dungeon(scene.entrance.entrance_id)
	var dungeon = scene.dungeon
	check(scene.dungeon_active and hero.get_parent() == dungeon and dungeon.level == 1, "Enter dungeon")
	check(get_nodes_in_group("enemies").size() == 5, "Only dungeon enemies active")
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_E
	hero.position = dungeon.down
	dungeon._unhandled_key_input(key)
	check(dungeon.level == 2 and get_nodes_in_group("enemies").size() == 6, "Second floor")
	hero.position = dungeon.down
	dungeon._unhandled_key_input(key)
	check(dungeon.level == 3 and get_nodes_in_group("enemies").size() == 7, "Third floor")
	hero.position = dungeon.chest
	dungeon._unhandled_key_input(key)
	check(dungeon.treasure_claimed and scene.claimed_treasures.has(dungeon.entrance_id), "Depth cache claimed")
	get_nodes_in_group("enemies")[0].take_damage(99)
	check(get_nodes_in_group("drops").size() == 1, "Dungeon loot")
	hero.position = dungeon.down
	dungeon._unhandled_key_input(key)
	check(not scene.dungeon_active and hero.get_parent() == scene.actors, "Return to island")
	check(get_nodes_in_group("enemies").size() == overworld_count, "Overworld enemies restored")
	check(scene.discoveries.has(scene.zone), "Discovery retained")
	await process_frame
	scene._transition(Vector2i.RIGHT)
	check(scene.zone == Vector2i(3, 0), "Passage transition")
	hero.position = Vector2(2530, 832)
	Input.action_press("ui_right")
	for i in range(35):
		await physics_frame
	Input.action_release("ui_right")
	check(scene.zone == Vector2i(4, 0), "Walk through a passage")
	# Ranged enemies fire only after their telegraph.
	scene._load_zone(CATALOG.START)
	hero.position = CATALOG.START_POSITION
	await physics_frame
	scene._spawn_enemy(hero.position + Vector2(0, 100), 2)
	var wisp = get_nodes_in_group("enemies").back()
	wisp.target = hero
	wisp.ai_state = "windup"
	wisp.state_left = 0.001
	wisp.aim_dir = Vector2.UP
	wisp._physics_process(0.01)
	check(get_nodes_in_group("bolts").size() >= 1, "Wisp casts after windup")
	scene._spawn_enemy(hero.position + Vector2(0, 80), 5)
	var bloom = get_nodes_in_group("enemies").back()
	bloom.target = hero
	bloom.ai_state = "windup"
	bloom.state_left = 0.001
	bloom.aim_dir = Vector2.UP
	var bolts_before := get_nodes_in_group("bolts").size()
	bloom._physics_process(0.01)
	check(get_nodes_in_group("bolts").size() == bolts_before + 3, "Bloom fires a spread")
	scene._spawn_enemy(hero.position + Vector2(0, 40), 6)
	var pincer = get_nodes_in_group("enemies").back()
	pincer.target = hero
	pincer._physics_process(0.01)
	check(pincer.ai_state == "windup", "Pincer telegraphs its lunge")
	scene._spawn_enemy(hero.position + Vector2(0, 70), 7)
	var shade = get_nodes_in_group("enemies").back()
	shade.target = hero
	shade._physics_process(0.01)
	check(shade.ai_state == "windup", "Shade telegraphs its hop")
	shade.state_left = 0.001
	shade._physics_process(0.01)
	check(shade.ai_state == "recover", "Shade completes its hop")
	scene._load_zone(Vector2i(0, 2))
	scene._transition(Vector2i.LEFT)
	check(scene.zone == Vector2i(0, 2), "Ocean prevents transition")
	hero.position = Vector2(450, 832)
	await physics_frame
	var hit: KinematicCollision2D = hero.move_and_collide(Vector2(-500, 0), true)
	check(hit != null and hit.get_position().x > 20, "Shore collision")
	for coord: Vector2i in found:
		scene._load_zone(coord)
		check(scene.remaining == scene.ENEMY_CAP, "Population in sector %s" % coord)
		await process_frame
	hero.invulnerable_left = 0
	hero.take_damage(99)
	await process_frame
	await process_frame
	check(hero.health == hero.MAX_HEALTH, "Recovery")
	scene.queue_free()
	await process_frame
	await process_frame
	print("Island smoke: ", "PASS" if failures == 0 else "FAIL", " (", failures, " failures)")
	quit(0 if failures == 0 else 1)
