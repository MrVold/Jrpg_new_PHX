extends SceneTree

const HERO := preload("res://player/player.tscn")
const MOB := preload("res://enemies/enemy.tscn")
const PANEL := preload("res://player/character_panel.gd")
const BOLT := preload("res://enemies/wisp_bolt.gd")
const ITEMS := preload("res://loot/loot_catalog.gd")
const CLASSES := preload("res://player/classes.gd")
var failures := 0

func _initialize():
	call_deferred("_run")

func check(ok: bool, label: String):
	if not ok:
		printerr("FAIL ", label)
		failures += 1

func _run():
	var hero = HERO.instantiate()
	root.add_child(hero)
	hero.projectile_root = Node2D.new()
	root.add_child(hero.projectile_root)
	hero.set_class(0)
	var panel = PANEL.new()
	root.add_child(panel)
	var p = hero.progression
	p.award(2000)
	panel.open(hero, true)
	panel.handle_key(KEY_LEFT)
	check(panel.skill == 12 and not p.learn(13), "Ward prerequisites")
	for i in 3:
		panel.handle_key(KEY_ENTER)
		panel.handle_key(KEY_DOWN)
	check(p.skills.count(true) == 3, "Ward path")
	panel.open_class(hero)
	panel.handle_key(KEY_LEFT)
	check(panel.mastery == 6 and not p.learn_mastery(7), "Third path prerequisites")
	for i in 3:
		panel.handle_key(KEY_ENTER)
		panel.handle_key(KEY_DOWN)
	check(p.mastery.count(true) == 3, "Third path")
	var mob = MOB.instantiate()
	root.add_child(mob)
	mob.set_physics_process(false)
	mob.health = 100
	mob.position = Vector2.RIGHT * 18
	hero.facing = Vector2.RIGHT
	hero.art_left = 4.0
	check(not hero.activate_skill(KEY_G) and not hero.dispel_left, "Empty dispel")
	var bolt = BOLT.new()
	root.add_child(bolt)
	bolt.add_to_group("bolts")
	bolt.position = Vector2.RIGHT * 50
	check(hero.activate_skill(KEY_G) and bolt.spent and mob.health == 96, "Shatter")
	check(hero.art_left == 2 and hero.dispel_left == 8 and not hero.activate_skill(KEY_G), "Reclaim")
	var save = p.snapshot()
	p.dispel_cd = 0.0
	p.restore(save)
	check(p.dispel_cd == 8, "Dispel cooldown persists")
	save.mastery[6] = false
	check(not p.valid(save), "Missing prerequisite invalid")
	for role in 7:
		hero.set_class(role)
		hero.position = Vector2.ZERO
		hero.invulnerable_left = 0.0
		hero.set_gear(ITEMS.item(CLASSES.WEAPONS[role]), {}, {}, ITEMS.item(CLASSES.SHIELDS[role]))
		hero.health = 3
		hero.guard = 0.0
		check(hero.activate_skill(KEY_V), "Signature ready")
		match role:
			0:
				hero.take_damage(2)
				var hp: int = mob.health
				hero._apply_strike()
				check(hero.art_left == 3 and hp - mob.health == 4, "Riposte follow-up")
			1:
				hero.arts.tick(hero, 0.3)
				var hp: int = mob.health
				mob.position = hero.position - Vector2.RIGHT * 45
				hero._apply_strike()
				check(hero.invulnerable_left > 0 and hp - mob.health == 5, "Outrider")
			2:
				check(hero.guard == 2, "Bastion reserve")
				hero.arts.active = 0
				hero.blocking = true
				hero.take_damage(3)
				check(hero.art_left == 6 and hero.invulnerable_left > 0.9, "Guard break")
			3:
				hero.take_damage(2)
				mob.health = 1
				hero.arts.tick(hero, 1)
				check(hero.health == 4 and hero.arts.follow_up > 0, "Slam immunity and heal")
				mob = MOB.instantiate()
				root.add_child(mob)
				mob.set_physics_process(false)
				mob.health = 100
			4:
				hero.arts.tick(hero, 1)
				hero._apply_strike()
				var shots = hero.projectile_root.get_children()
				check(shots.size() == 6 and shots[4].speed == 480 and shots[4].damage == 5, "Fork")
			5:
				hero.arts.tick(hero, 0.1)
				hero._apply_strike()
				check(hero.invulnerable_left > 0 and hero.projectile_root.get_children().back().hits == 2, "Mine")
			6:
				hero._apply_strike()
				var shot = hero.projectile_root.get_children().back()
				check(hero.invulnerable_left > 0 and shot.distance == 320 and shot.damage == 8, "Siege follow-up")
	print("Talents ", "PASS" if failures == 0 else "FAIL")
	quit(1 if failures else 0)
