extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")
	create_timer(30).timeout.connect(func(): printerr("Journey timed out"); quit(1))

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", message)

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func _run() -> void:
	var world = load("res://world/main.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await physics_frame
	var hero = world.player
	var bag = world.inventory
	check(world.villagers.size() == 3, "Starting market")
	press(KEY_E)
	check(world.in_dialogue and not hero.is_physics_processing(), "Guide and combat pause")
	press(KEY_E)
	check(world.dialogue.branch == "Hidden paths" and world.dialogue.hint.contains("EAST"), "Local hint")
	check(world.hud.clue != Vector2.INF and not world.entrance.revealed, "Guide marks search area")
	press(KEY_ESCAPE)
	hero.position = world.villagers[1].position + Vector2(0, 25)
	press(KEY_E)
	press(KEY_E)
	check(world.inventory_open and world.inventory_panel.mode == "buy", "Merchant opens shop")
	for i in range(3):
		press(KEY_ENTER)
	press(KEY_DOWN)
	press(KEY_ENTER)
	press(KEY_ENTER)
	press(KEY_DOWN)
	press(KEY_ENTER)
	check(bag.gold == 72, "Ingredients cost 28 G")
	press(KEY_ESCAPE)
	hero.position = world.villagers[2].position + Vector2(0, 25)
	press(KEY_E)
	press(KEY_E)
	check(world.inventory_open and world.inventory_panel.mode == "craft", "Smith opens workshop")
	for i in range(3):
		press(KEY_ENTER)
		press(KEY_DOWN)
	press(KEY_ESCAPE)
	press(KEY_I)
	for id in ["moss_mail", "reed_saber", "wind_pin"]:
		while world.inventory_panel.selected < world.inventory_panel.ids.find(id):
			press(KEY_DOWN)
		press(KEY_ENTER)
	check(hero.attack_bonus == 1 and hero.max_health == 7 and hero.speed_bonus == 10, "All three gear effects")
	check(not hero.armor.is_empty() and not hero.weapon.is_empty() and not hero.accessory.is_empty(), "Outfit active")
	press(KEY_I)
	hero.position = world.poi_data.square + Vector2(0, 34)
	Input.action_press("ui_right")
	for i in range(95):
		await physics_frame
		if hero.position.distance_to(world.poi_data.secret) < 34:
			break
	Input.action_release("ui_right")
	check(world.entrance.revealed and world.entrance.can_enter(hero.position), "Walk east and discover entrance")
	var surface: Vector2 = hero.position
	press(KEY_E)
	await physics_frame
	check(world.dungeon_active and not world.actors.is_visible_in_tree() and hero.get_parent() == world.dungeon, "Separate dungeon scene")
	if world.dungeon_active:
		check(world.dungeon.scene_file_path == "res://dungeons/underworld.tscn", "Packed dungeon map")
		press(KEY_M)
		check(world.map_open and world.depth_map.visible and not hero.is_physics_processing(), "Underground map")
		press(KEY_E)
		check(world.dungeon_active, "No travel through map")
		press(KEY_ESCAPE)
		hero.position = world.dungeon.down
		press(KEY_E)
		check(world.dungeon.level == 2, "Entered B2")
		hero.position = world.dungeon.up
		press(KEY_E)
		check(world.dungeon.level == 1, "Back to B1")
		hero.position = world.dungeon.up
		press(KEY_E)
		check(not world.dungeon_active and hero.position == surface and hero.max_health == 7, "Return with gear")
		await physics_frame
	world._transition(Vector2i.RIGHT)
	press(KEY_M)
	press(KEY_LEFT)
	press(KEY_T)
	check(world.zone == world.CATALOG.START and not world.map_open, "Visited market travel")
	check(world.entrance.revealed and hero.position == world.poi_data.square, "Discovery retained")
	check(hero.speed_bonus == 10 and bag.gold == 72, "Gear and gold survive travel")
	world.queue_free()
	await process_frame
	await process_frame
	print("Journey: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)

