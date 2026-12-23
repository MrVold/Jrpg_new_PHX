extends SceneTree

const ITEMS := preload("res://loot/loot_catalog.gd")

func _initialize():
	call_deferred("_test")

func _test():
	var h = load("res://player/player.tscn").instantiate()
	root.add_child(h)
	h.facing = Vector2.RIGHT
	var field = Node2D.new()
	root.add_child(field)
	h.projectile_root = field
	var targets = []
	for x in [80,140]:
		var m = load("res://enemies/enemy.tscn").instantiate()
		field.add_child(m)
		m.set_physics_process(false)
		m.health = 100
		m.position.x = x
		targets.append(m)
	await physics_frame
	h.set_gear(ITEMS.item("ash_bow"), {}, {})
	h._start_attack()
	for i in 35: await physics_frame
	assert(targets[0].health == 98 and targets[1].health == 100)
	h.set_gear(ITEMS.item("iron_crossbow"), {}, {})
	h._start_attack()
	for i in 62: await physics_frame
	assert(targets[0].health == 93 and targets[1].health == 95)
	h.set_gear(ITEMS.item("twin_bow"), {}, {})
	h._start_attack()
	for i in 47: await physics_frame
	assert(targets[0].health == 91 and targets[1].health == 95)
	h.set_gear(ITEMS.item("iron_brand"), {}, {})
	targets[0].position.x = 50
	h._start_attack()
	for i in 47: await physics_frame
	assert(targets[0].health == 86)
	h.set_gear({}, {}, {}, ITEMS.item("oak_shield"))
	h.blocking = true
	h.take_damage(2)
	assert(h.guard == 1 and h.health == 6)
	h.invulnerable_left = 0.0
	h.take_damage(1)
	assert(h.guard == 0 and not h.blocking)
	h.apply_buff("might",0.5)
	assert(h.attack_bonus==2)
	for i in 250: await physics_frame
	assert(h.guard == 3 and h.attack_bonus==0)
	h.set_gear({}, ITEMS.item("tide_plate"), {}, ITEMS.item("oak_shield"))
	h.blocking = true
	h.take_damage(2)
	assert(h.guard == 2 and h.health == 6)
	h.set_gear(ITEMS.item("ash_bow"), {}, {})
	h.apply_buff("haste", 15)
	assert(h.speed_bonus == 30)
	h.apply_buff("might", 10)
	assert(h.speed_bonus == 0 and h.attack_bonus == 3)
	# A wall must stop an arrow before it reaches the target.
	var wall := StaticBody2D.new()
	wall.collision_layer = 2
	wall.position.x = 24
	var collider := CollisionShape2D.new()
	collider.shape = RectangleShape2D.new()
	wall.add_child(collider)
	field.add_child(wall)
	h._start_attack()
	for i in 48: await physics_frame
	assert(targets[0].health == 86 and get_nodes_in_group("bolts").is_empty())
	print("Loadout combat PASS")
	quit(0)
