extends SceneTree

const GAME := preload("res://game.tscn")
const SLOT := preload("res://saves/save_slot.gd")
const CATALOG := preload("res://world/island_catalog.gd")
const DUNGEON_POS := Vector2(491.25, 319.5)
const SURFACE_POS := Vector2(1280.5, 1031.75)
var exit_stacks: Dictionary
var failures := 0
var base := ""
var game

func _initialize() -> void:
	call_deferred("_run")
	create_timer(45).timeout.connect(func(): printerr("Persistence timeout"); quit(1))

func check(value: bool, label: String) -> void:
	if not value:
		printerr("FAIL: ", label)
		failures += 1

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func click_entry(index: int) -> void:
	var click := InputEventMouseButton.new()
	click.position = game.menu._rect(index).get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)

func _boot() -> void:
	game = GAME.instantiate()
	game.slot = SLOT.new(base)
	root.add_child(game)
	current_scene = game

func _close_game() -> void:
	game.queue_free()
	await process_frame
	await process_frame

func _prepare() -> void:
	check(game.world == null and game.menu.visible and game.menu.selected == 1, "New game available, no save")
	click_entry(1)
	check(game.world == null and game.picker.visible, "Class selection precedes new game")
	press(KEY_ENTER)
	var world = game.world
	var hero = world.player
	await physics_frame
	press(KEY_I)
	press(KEY_ESCAPE)
	check(not paused and not world.inventory_open, "Escape closes inventory first")
	press(KEY_M)
	press(KEY_ESCAPE)
	check(not paused and not world.map_open, "Escape closes map first")
	press(KEY_E)
	press(KEY_E)
	press(KEY_ESCAPE)
	check(not paused and world.clues.has(CATALOG.START), "Conversation closes, clue remains")
	world._transition(Vector2i.RIGHT)
	world._transition(Vector2i.LEFT)
	hero.position = SURFACE_POS
	hero.facing = Vector2.LEFT
	for id in ["frost_edge", "sun_guard", "wind_pin"]:
		world.inventory.add_item(id)
		world.inventory.activate(id)
	world.inventory.add_item("slime_gel", 13)
	world.inventory.add_item("reed_saber", 2)
	world.inventory.buy("moss_shard")
	hero.health = 5
	press(KEY_ESCAPE)
	check(paused and game.menu.page == "pause", "Pause opened")
	var before: float = world.respawn_left
	var age: float = get_nodes_in_group("enemies")[0].age
	Input.action_press("ui_right")
	for i in range(4):
		await physics_frame
	Input.action_release("ui_right")
	check(hero.position == SURFACE_POS and world.respawn_left == before and get_nodes_in_group("enemies")[0].age == age, "Full simulation frozen")
	press(KEY_DOWN)
	press(KEY_ENTER)
	check(paused and game.menu.note.begins_with("SAVED"), "Manual save")
	check(SLOT.new(base).read_latest().position == SURFACE_POS, "Manual save on disk")
	press(KEY_DOWN)
	press(KEY_ENTER)
	check(not paused and game.world == null and game.menu.selected == 0, "Save and return to title")
	press(KEY_DOWN)
	press(KEY_ENTER)
	check(game.menu.page == "confirm", "Overwrite warning")
	press(KEY_ESCAPE)
	check(game.menu.page == "title" and game.menu.selected == 0, "Keep old save")
	press(KEY_ENTER)
	world = game.world
	hero = world.player
	check(hero.position == SURFACE_POS and hero.facing == Vector2.LEFT and hero.health == 5, "Exact surface position, direction and HP")
	check(world.clues.has(CATALOG.START) and world.visited.size() == 2, "Surface discoveries")
	check(world.inventory.count("slime_gel") == 13 and world.inventory.gold == 96, "Items and money")
	hero.position = world.entrance.position + Vector2(0, 25)
	world._update_secret(hero.position)
	get_nodes_in_group("enemies")[0].take_damage(99)
	press(KEY_E)
	check(world.dungeon_active, "Enter dungeon")
	for i in range(2):
		hero.position = world.dungeon.down
		press(KEY_E)
	hero.position = world.dungeon.chest
	press(KEY_E)
	get_nodes_in_group("enemies")[0].take_damage(99)
	get_nodes_in_group("enemies")[1].take_damage(1)
	hero.position = DUNGEON_POS
	hero.facing = Vector2.UP
	press(KEY_ESCAPE)
	check(paused and game.menu.page == "pause", "Pause underground")
	press(KEY_E)
	check(not paused and world.dungeon_active, "Resume from pause")
	game._process(1.0)
	check(SLOT.new(base).read_latest().floor == 3, "Autosave after gear and travel")
	hero.position += Vector2(3.5, 4)
	# Change more data after autosave so the test can distinguish the exit save.
	world.inventory.add_item("tide_pearl", 6)
	exit_stacks = world.inventory.stacks.duplicate()

func _check_dungeon() -> void:
	check(game.menu.page == "title" and game.menu.selected == 0, "Continue after process restart")
	press(KEY_ENTER)
	var world = game.world
	var hero = world.player
	var bag = world.inventory
	check(world.dungeon_active and world.dungeon.level == 3, "Resume B3")
	check(hero.position == DUNGEON_POS + Vector2(3.5, 4) and hero.facing == Vector2.UP, "Exact underground position")
	check(hero.health == 5 and hero.max_health == 9 and hero.speed_bonus == 10, "Health and gear effects")
	check(bag.equipped_weapon == "frost_edge" and bag.equipped_armor == "sun_guard" and bag.equipped_accessory == "wind_pin", "Equipment slots")
	check(bag.stacks == exit_stacks and bag.count("tide_pearl") >= 6 and bag.count("reed_saber") == 2 and bag.count("slime_gel") == 13 and bag.gold == 96, "Exit snapshot has all items")
	check(world.dungeon.treasure_claimed and bag.count("deep_sigil") == 1, "Claimed cache")
	check(get_nodes_in_group("drops").size() == 1 and get_nodes_in_group("enemies").size() == 6, "Dungeon encounters retained")
	check(get_nodes_in_group("enemies")[0].health == get_nodes_in_group("enemies")[0].max_health - 1, "Damage retained")
	hero.position = world.dungeon.down
	press(KEY_E)
	check(not world.dungeon_active and world.entrance.revealed and hero.position == world.entrance.position + Vector2(0, 25), "Dungeon exit restores surface")
	check(get_nodes_in_group("drops").size() == 1 and get_nodes_in_group("enemies").size() == world.ENEMY_CAP - 1, "Surface restored")
	press(KEY_M)
	press(KEY_RIGHT)
	press(KEY_T)
	check(world.zone == CATALOG.START + Vector2i.RIGHT and not world.map_open, "Fast travel to saved market")
	press(KEY_ESCAPE)
	press(KEY_DOWN)
	press(KEY_DOWN)
	press(KEY_ENTER)
	press(KEY_DOWN)
	press(KEY_ENTER)
	press(KEY_DOWN)
	press(KEY_ENTER)
	check(game.picker.visible and game.world == null, "Overwrite waits for class choice")
	press(KEY_ENTER)
	check(game.world.visited.size() == 1 and game.world.inventory.gold == 100 and game.world.inventory.equipped_weapon == "trail_blade", "Confirmed new game resets progress")
	# Damage only the newest generation in the isolated test directory.
	var newest: String = game.slot.paths[game.slot.current]
	var file := FileAccess.open(newest, FileAccess.WRITE)
	file.store_string("truncated")
	file.close()
	var recovery = SLOT.new(base)
	var previous := recovery.read_latest()
	check(recovery.recovered and previous.gold == 96 and previous.visited.size() == 2, "Previous save recovered")
	# A failed write must never discard the live world or claim it was saved.
	var original = game.slot
	game.slot = SLOT.new(base + "/missing/slot")
	press(KEY_ESCAPE)
	click_entry(2)
	check(paused and game.menu.warning and game.world != null, "Save and return blocked on write failure")
	click_entry(4)
	check(paused and game.menu.page == "failed" and game.menu.selected == 0, "Failed quit can be cancelled")
	press(KEY_ESCAPE)
	check(game.menu.page == "pause", "Cancel keeps the current game")
	game.slot = original
	click_entry(0)
	check(not paused and not game.menu.visible, "Mouse resumes game")
	for path in game.slot.paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var separate := "--write" in args or "--read" in args
	base = "res://.godot/test-journey-" + ("restart" if separate else str(Time.get_ticks_usec()))
	if "--read" not in args:
		for path in SLOT.new(base).paths:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_boot()
	if "--read" not in args:
		await _prepare()
		if "--write" in args:
			if failures:
				quit(1)
				return
			print("Sending window close request")
			game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
			return
		game._choose("title")
		await _close_game()
		_boot()
	_check_dungeon()
	await _close_game()
	print("Persistence: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)

