extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")
	create_timer(30).timeout.connect(func(): printerr("Progression timed out"); quit(1))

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

const SAVE := preload("res://saves/progress.gd")
const SLOT := preload("res://saves/save_slot.gd")
const WORLD := preload("res://world/main.tscn")

func _run() -> void:
	var world = WORLD.instantiate()
	root.add_child(world)
	current_scene = world
	await physics_frame
	var hero = world.player
	var guide = world.villagers[0]
	var merchant = world.villagers[1]
	var smith = world.villagers[2]
	var bag = world.inventory
	var quests = world.quests
	var p = hero.progression
	var legacy = SAVE.capture(world)
	legacy.version = 1
	legacy.erase("progression")
	legacy.erase("quests")
	legacy.surface.mobs.back()[0] = 0
	legacy.surface.mobs.back()[2] = 3
	check(SAVE.valid(legacy), "Original save supported")
	for k in [KEY_E, KEY_S, KEY_S, KEY_E]:
		press(k)
	check(world.quest_panel.visible and not hero.is_physics_processing(), "Guide offer")
	press(KEY_E)
	check(guide.quest_mark == "." and hero.is_physics_processing(), "Accept Trail Watch")
	press(KEY_Q)
	check(world.quest_panel.visible and world.quest_panel.ids.size() == 1, "Journal lists accepted task")
	press(KEY_ESCAPE)
	check(not quests.claim(guide, bag), "No premature reward")
	check(quests.accept(merchant) and quests.accept(smith), "Multiple simultaneous jobs")
	var enemies = get_nodes_in_group("enemies")
	for i in 3:
		enemies[i].take_damage(100)
	check(guide.quest_mark == "?" and p.xp == 42, "Kill XP and progress")
	for k in [KEY_E, KEY_S, KEY_S, KEY_E, KEY_E]:
		press(k)
	check(p.level == 2 and p.xp == 12 and bag.gold == 118 and bag.count("healing_draught") == 3, "Reward and level up")
	check(not quests.claim(guide, bag) and not quests.accept(guide), "No duplicate rewards")
	bag.add_item("slime_gel", 2)
	check(merchant.quest_mark == "?" and quests.claim(merchant, bag) and not bag.count("slime_gel"), "Turn in delivery")
	for k in [KEY_C, KEY_DOWN, KEY_ENTER, KEY_TAB, KEY_ENTER, KEY_ESCAPE]:
		press(k)
	check(hero.health == 7 and hero.max_health == 7 and p.skills[0], "Spend both point types")
	press(KEY_F)
	check(hero.cyclone_left > 0, "Cast learned skill")
	check(enemies.back().species == 8, "Meadow boss")
	enemies.back().take_damage(100)
	check(smith.quest_mark == "?" and get_nodes_in_group("drops").back().item_id == "ember_fang", "Crown Hunt and sword")
	var data := SAVE.capture(world)
	var slot = SLOT.new("res://.godot/test-progression-" + str(Time.get_ticks_usec()))
	check(slot.write(data) == OK, "Save new systems")
	var bad = data.duplicate(true)
	bad.progression.stats[1] = 999
	check(not SAVE.valid(bad), "Invalid rank rejected")
	var saved = slot.read_latest()
	root.remove_child(world)
	world.queue_free()
	world = WORLD.instantiate()
	world.initial_state = saved
	root.add_child(world)
	check(world.player.progression.snapshot() == data.progression and world.player.health == 7, "Cooldowns, stats, skills and health")
	check(world.quests.snapshot() == data.quests and world.villagers[2].quest_mark == "?", "Quest state restored")
	check(world.quests.claim(world.villagers[2], world.inventory), "Claim after reload")
	check(get_nodes_in_group("drops").back().item_id == "ember_fang", "Loose boss gear saved")
	root.remove_child(world)
	world.queue_free()
	world = WORLD.instantiate()
	world.initial_state = legacy
	root.add_child(world)
	check(world.player.progression.level == 1 and world.quests.records.is_empty(), "Original journey restored")
	for path in slot.paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Progression: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
