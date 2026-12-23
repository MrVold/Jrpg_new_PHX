extends SceneTree

const GAME := preload("res://game.tscn")
const SLOT := preload("res://saves/save_slot.gd")
const SAVE := preload("res://saves/progress.gd")
var failures := 0

func _initialize():
	call_deferred("_run")

func check(ok: bool, label: String):
	if not ok:
		printerr("FAIL ", label)
		failures += 1

func press(key: Key):
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func _run():
	var game = GAME.instantiate()
	var base := "res://.godot/class-switch-" + str(Time.get_ticks_usec())
	game.slot = SLOT.new(base)
	root.add_child(game)
	press(KEY_ENTER)
	check(game.world == null and game.picker.visible, "Pick before writing a save")
	press(KEY_ESCAPE)
	check(game.menu.visible and game.slot.read_latest().is_empty(), "Cancel new game")
	press(KEY_ENTER)
	for i in 4:
		press(KEY_DOWN)
	press(KEY_ENTER)
	var world = game.world
	var hero = world.player
	var bag = world.inventory
	check(hero.class_id == 4 and bag.equipped_weapon == "ash_bow", "Start as archer")
	hero.progression.award(175)
	press(KEY_L)
	press(KEY_ENTER)
	press(KEY_DOWN)
	press(KEY_ENTER)
	press(KEY_ESCAPE)
	check(hero.progression.mastery[1], "Upgrade first path")
	hero.progression.spend_stat(0)
	hero.progression.learn(0)
	press(KEY_V)
	var archer = hero.progression.snapshot()
	check(archer.art_cd > 0, "Signature action")
	world._change_class(5)
	check(hero.class_id == 4, "No free swap")
	check(bag.buy("class_scroll"), "Merchant scroll")
	bag.add_item("class_scroll", 1)
	press(KEY_I)
	press(KEY_ENTER)
	check(world.picker.visible and not hero.is_physics_processing(), "Bag opens class picker")
	press(KEY_ENTER)
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	check(world.inventory_panel.visible and bag.count("class_scroll") == 2, "Cancel is free")
	press(KEY_ENTER)
	press(KEY_UP)
	press(KEY_ENTER)
	check(not world.picker.confirming and hero.class_id == 4, "Current class disabled")
	press(KEY_DOWN)
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(hero.class_id == 5 and hero.progression.level == 1 and hero.progression.mastery_points == 1, "Fresh ranger")
	check(bag.equipped_weapon == "twin_bow" and bag.count("ash_bow") == 1 and bag.count("class_scroll") == 1, "Gear and scroll")
	hero.progression.award(75)
	hero.progression.learn_mastery(3)
	var ranger = hero.progression.snapshot()
	game._choose("title")
	press(KEY_ENTER)
	world = game.world
	check(world.player.progression.snapshot() == ranger and world.class_history[4] == archer, "Both profiles saved")
	var corrupt := SAVE.capture(world)
	corrupt.class_history[4].mastery[0] = false
	check(not SAVE.valid(corrupt), "Reject invalid stored branch")
	world.inventory.activate("class_scroll")
	world.picker.selected = 4
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(world.player.progression.snapshot() == archer and world.class_history[5] == ranger, "Restore exact archer profile")
	check(world.inventory.count("class_scroll") == 0 and world.inventory.equipped_weapon == "ash_bow", "Last scroll")
	var legacy := SAVE.capture(world)
	legacy.version = 3
	legacy.erase("class_id")
	legacy.erase("class_history")
	legacy.progression.erase("mastery")
	legacy.progression.erase("art_cd")
	check(SAVE.valid(legacy), "Version 3 accepted")
	game._choose("title")
	game._start(legacy)
	check(game.world.player.class_id == 4 and game.world.player.progression.skills[0], "Infer legacy archer")
	for path in game.slot.paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.queue_free()
	await process_frame
	print("Class journey ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
