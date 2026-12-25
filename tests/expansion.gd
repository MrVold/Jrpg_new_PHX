extends SceneTree

const GAME := preload("res://game.tscn")
const SAVE := preload("res://saves/progress.gd")
const SLOT := preload("res://saves/save_slot.gd")
const LOOT := preload("res://loot/loot_catalog.gd")

func _initialize():
	call_deferred("_test")

func press(key: Key):
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func snap(id: String):
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/" + id + ".png")

func _test():
	var game = GAME.instantiate()
	var base := "res://.godot/expansion-" + str(Time.get_ticks_usec())
	game.slot = SLOT.new(base)
	game.settings.path = base + ".cfg"
	root.add_child(game)
	assert(game.music.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD)
	assert(game.music.stream.get_length() > 22.9)
	press(KEY_DOWN)
	press(KEY_ENTER)
	assert(game.settings.visible)
	press(KEY_DOWN)
	press(KEY_RIGHT)
	press(KEY_DOWN)
	press(KEY_LEFT)
	press(KEY_DOWN)
	press(KEY_RIGHT)
	assert(game.settings.language == "uk" and game.settings.volumes == [90, 30, 75])
	await snap("settings")
	press(KEY_ESCAPE)
	game._start({}, 0)
	var world = game.world
	var bag = world.inventory
	await process_frame
	await process_frame
	assert(world.seen_tips.has("first"))
	press(KEY_ESCAPE)
	game._choose("settings")
	assert(paused and game.settings.visible)
	game.settings.selected = 4
	press(KEY_RIGHT)
	assert(not world.tips_enabled and world.hud.tip_left == 0)
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	assert(not paused)
	var prefs = preload("res://menus/settings.gd").new()
	prefs.path = game.settings.path
	root.add_child(prefs)
	assert(prefs.volumes == [90, 30, 75] and prefs.language == "uk" and not prefs.tips)
	prefs.queue_free()
	world.discoveries[world.zone] = world.entrance.position
	press(KEY_M)
	await snap("atlas-reward")
	press(KEY_M)
	world._set_inventory_open(true, "craft")
	press(KEY_P)
	await snap("forge")
	assert(bag.pin == "reed_saber")
	bag.add_item("moss_shard", 2)
	world.inventory_panel.set_mode("sell")
	world.inventory_panel.selected = world.inventory_panel.ids.find("moss_shard")
	press(KEY_ENTER)
	assert(bag.count("moss_shard") == 2)
	press(KEY_ESCAPE)
	for side in [Vector2i.RIGHT, Vector2i.RIGHT, Vector2i.RIGHT]:
		world._transition(side)
	press(KEY_Q)
	press(KEY_B)
	press(KEY_E)
	press(KEY_E)
	assert(bag.count("class_scroll") == 1 and world.milestones == [0])
	await snap("milestones")
	press(KEY_Q)
	var mob = get_nodes_in_group("enemies")[0]
	var rank: int = mob.level
	world.player.progression.award(2000)
	assert(mob.level == rank and rank == world.DANGER.level_for(world.zone, mob.species, 0))
	mob.take_damage(1)
	var hp: int = mob.health
	var current := SAVE.capture(world)
	assert(SAVE.valid(current))
	var legacy := current.duplicate(true)
	legacy.version = 4
	legacy.progression.skills.resize(12)
	legacy.progression.mastery.resize(6)
	legacy.progression.mastery[0] = true
	legacy.progression.erase("dispel_cd")
	legacy.class_history[2] = legacy.progression.duplicate(true)
	legacy.surface.mobs[0][2] = 3
	assert(SAVE.valid(legacy))
	game._show_title()
	game._start(legacy)
	assert(game.world.class_history[2].mastery.size() == 9 and game.world.player.progression.mastery[0])
	mob = get_nodes_in_group("enemies")[0]
	assert(mob.health == mob.max_health)
	game._show_title()
	game._start(current)
	world = game.world
	assert(world.milestones == [0] and world.inventory.pin == "reed_saber")
	assert(get_nodes_in_group("enemies")[0].health == hp)
	world._load_zone(world.CATALOG.START)
	world.player.position = world.entrance.position
	world._enter_dungeon(world.entrance.entrance_id, 3)
	var boss = get_nodes_in_group("enemies").back()
	assert(boss.level == world.DANGER.level_for(world.zone, boss.species, 6, 3))
	boss.take_damage(999)
	assert(get_nodes_in_group("drops")[0].item_id == LOOT.class_reward(0, boss.species))
	assert(SAVE.valid(SAVE.capture(world)))
	game.music.stop()
	if DisplayServer.get_name() != "headless":
		await create_timer(0.65).timeout
	for file in game.slot.paths + [game.settings.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	game.queue_free()
	await process_frame
	if DisplayServer.get_name() != "headless":
		await create_timer(0.18).timeout
	print("Expansion PASS")
	quit()
