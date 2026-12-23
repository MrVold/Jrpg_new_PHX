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
	var classes := ["LIGHT DUELIST", "MEDIUM GUARD", "HEAVY GUARD", "LIGHT ARCHER", "MEDIUM RANGER", "HEAVY CROSSBOWMAN", "HEAVY SLAYER"]
	var items := ["reed_saber", "oak_shield", "tower_shield", "ash_bow", "twin_bow", "iron_crossbow", "iron_brand"]
	for i in items.size():
		var id = items[i]
		bag.add_item(id)
		assert(bag.preview_class(id) == classes[i])
		assert(bag.activate(id) and bag.class_label() == classes[i])
	assert(bag.equipped_shield == "" and bag.count("tower_shield") == 1)
	assert(bag.activate("oak_shield") and bag.count("iron_brand") == 1 and bag.equipped_weapon == "")
	assert(bag.activate("reed_saber") and hero.shield.guard == 3)
	bag.add_item("tide_plate")
	assert(bag.activate("tide_plate") and hero.heavy_guard and bag.class_label() == "HEAVY GUARD")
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
	assert(scene.player.progression.skills.size() == 12 and scene.inventory.equipped_shield == "")
	print("Classes and dungeon bosses PASS")
	quit()
