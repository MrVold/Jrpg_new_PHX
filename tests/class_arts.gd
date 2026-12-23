extends SceneTree

const HERO := preload("res://player/player.tscn")
const MOB := preload("res://enemies/enemy.tscn")
const ITEMS := preload("res://loot/loot_catalog.gd")
const ARTS := preload("res://player/class_arts.gd")
const WEAPONS := ["reed_saber","reed_saber","reed_saber","iron_brand","ash_bow","twin_bow","iron_crossbow"]
var failed := false

func _initialize():
	call_deferred("_run")

func check(ok: bool, label: String):
	if not ok:
		failed = true
		printerr("FAIL ", label)

func _run():
	var hero = HERO.instantiate()
	root.add_child(hero)
	var field := Node2D.new()
	root.add_child(field)
	hero.projectile_root = field
	var mob = MOB.instantiate()
	field.add_child(mob)
	mob.set_physics_process(false)
	for role in range(7):
		var action: String = ARTS.ACTIONS[role]
		check(action.length() <= 15 and ARTS.DESCRIPTIONS[role].length() <= 63, action)
		for i in 6:
			check(ARTS.NAMES[role][i].length() <= 15 and ARTS.DETAILS[role][i].length() <= 63, action + " text")
		for upgraded in [false, true]:
			hero.progression.mastery.fill(upgraded)
			hero.set_class(role)
			hero.set_gear(ITEMS.item(WEAPONS[role]), {}, {}, ITEMS.item("oak_shield" if role == 1 else "tower_shield" if role == 2 else ""))
			hero.health = 3
			hero.invulnerable_left = 0.0
			hero.position = Vector2.ZERO
			mob.health = 100
			mob.position = Vector2(150 if role in [4, 6] else 40 if role != 5 else 28, 0)
			hero.facing = Vector2.RIGHT
			await physics_frame
			check(hero.activate_skill(KEY_V), action + " ready")
			check(hero.art_left == ARTS.COOLDOWNS[role] and not hero.activate_skill(KEY_V), action + " cooldown")
			match role:
				0, 2:
					hero.take_damage(2)
					check(hero.health == (3 if not upgraded else 4 if role == 0 else 5), action + " absorb")
				4:
					check(get_nodes_in_group("bolts").size() == (5 if upgraded else 3), "Featherstep volley")
				6:
					check(get_nodes_in_group("bolts")[0].hits == (7 if upgraded else 4), "Siege penetration")
			for i in 60:
				await physics_frame
			var base: int = [6,4,4,10,2,7,10][role]
			var improved: int = [9,6,6,14,4,20,15][role]
			check(100 - mob.health == (improved if upgraded else base), action + " damage " + str(100 - mob.health))
			if role == 1:
				check(hero.position.x > (100 if upgraded else 70), "Rush")
			if role == 4:
				check(hero.position.x < (-90 if upgraded else -65), "Leap")
			check(hero.art_left > 0.0, action + " recovery")
	hero.set_class(-1)
	check(not hero.activate_skill(KEY_V), "No V without class")
	print("Class arts ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
