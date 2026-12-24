extends SceneTree

const WORLD := preload("res://world/main.tscn")
const SAVE := preload("res://saves/progress.gd")
const LOOT := preload("res://loot/loot_catalog.gd")

func _initialize():
	call_deferred("_test")

func _test():
	var scene = WORLD.instantiate()
	root.add_child(scene)
	var bag = scene.inventory
	var hero = scene.player
	var p = hero.progression
	var old = SAVE.capture(scene)
	old.version = 2
	old.progression.skills.resize(9)
	for field in ["shield", "duration", "tonic", "guard", "guard_delay"]:
		old.erase(field)
	assert(SAVE.valid(old))
	for id in range(1, 7):
		var item = bag.CLASSES.SHIELDS[id] if id < 3 else bag.CLASSES.WEAPONS[id]
		bag.add_item(item)
		assert(not bag.activate(item) and bag.count(item) == 1 and bag.class_id == 0)
		bag.remove_item(item)
	assert(not bag.adopt_class(1, true))
	bag.add_item("class_scroll", 3)
	scene._change_class(1)
	assert(bag.class_label() == "MEDIUM GUARD" and hero.shield.guard == 3)
	bag.add_item("tide_plate")
	assert(bag.activate("tide_plate") and not hero.heavy_guard)
	scene._change_class(2)
	assert(hero.heavy_guard and bag.class_label() == "HEAVY GUARD")
	assert(bag.count("oak_shield") == 1 and bag.equipped_shield == "tower_shield")
	p.award(300)
	for i in [9, 10, 11]:
		assert(p.learn(i))
	hero.health = 1
	scene._quick_heal()
	assert(hero.health == 4)
	assert(bag.buy("might_tonic") and bag.activate("might_tonic"))
	assert(hero.attack_bonus == 3 and hero.health == 7 and hero.buff_left == 45.0)
	hero.guard = 1.5
	hero.guard_delay = 0.6
	var state := SAVE.capture(scene)
	assert(SAVE.valid(state))
	var invalid := state.duplicate(true)
	invalid.weapon = "iron_brand"
	assert(not SAVE.valid(invalid))
	root.remove_child(scene)
	scene.queue_free()
	scene = WORLD.instantiate()
	scene.initial_state = state
	root.add_child(scene)
	hero = scene.player
	assert(hero.heavy_guard and hero.guard == 1.5 and hero.guard_delay == 0.6)
	assert(hero.buff_left == 45 and hero.attack_bonus == 3 and hero.progression.skills[11])
	for i in 3:
		scene._enter_dungeon(i, 3)
		var boss = get_nodes_in_group("enemies").back()
		assert(boss.species == 11 + (i + 1) % 3)
		assert(hero.projectile_root == scene.dungeon.contents)
		boss.take_damage(999)
		assert(get_nodes_in_group("drops").back().item_id == LOOT.BOSS_DROPS[boss.species])
		scene.dungeon._leave()
		await process_frame
		assert(hero.projectile_root == scene.zone_root)
	root.remove_child(scene)
	scene.queue_free()
	scene = WORLD.instantiate()
	scene.initial_state = old
	root.add_child(scene)
	assert(scene.player.progression.skills.size() == 15 and scene.inventory.equipped_shield == "")
	print("Classes and dungeon bosses PASS")
	quit()
