extends SceneTree

const PROGRESSION := preload("res://player/progression.gd")
const HERO := preload("res://player/player.tscn")
class Target extends Node2D:
	var health := 300
	func take_damage(amount, _direction):
		health -= amount

func _initialize():
	call_deferred("_run")

func _run():
	var hero = HERO.instantiate()
	root.add_child(hero)
	var target = Target.new()
	root.add_child(target)
	target.add_to_group("enemies")
	var p = hero.progression
	assert(PROGRESSION.valid(p.snapshot()))
	assert(p.level == 1 and p.xp == 0 and p.next_xp() == 60 and p.stat_points == 0 and p.skill_points == 0)
	assert(not p.learn(0) and not p.spend_stat(0))
	assert(not hero.activate_skill(KEY_F) and not hero.activate_skill(KEY_R))
	assert(p.award(58) == 0 and p.award(4) == 1 and p.next_xp() == 100)
	assert(p.level == 2 and p.xp == 2 and p.stat_points == 1 and p.skill_points == 1)
	assert(not p.learn(1) and not p.learn(-1) and not p.learn(17))
	assert(p.spend_stat(1) and hero.health == 7 and hero.max_health == 7)
	assert(p.learn(0) and not p.learn(0) and not p.learn(1))
	assert(p.award(25_000) >= 20)
	assert(p.stat_points == 18 and p.skill_points == 11)
	for i in range(1,12):
		assert(p.learn(i))
	for i in range(3):
		while p.spend_stat(i):
			pass
	assert(p.stat_points == 0 and p.skill_points == 0)
	assert(hero.attack_bonus == 3 and hero.max_health == 14 and hero.speed_bonus == 48)
	hero.set_gear({"bonus":1}, {"hp":1}, {"speed":10})
	assert(hero.attack_bonus == 4 and hero.max_health == 15 and hero.speed_bonus == 58)
	hero.set_gear({}, {}, {})
	hero.facing = Vector2.RIGHT
	target.position = Vector2(-40,0)
	hero._apply_strike()
	assert(target.health == 300)
	target.position = Vector2(40,0)
	hero._apply_strike()
	assert(target.health == 296)
	target.position = Vector2(-50,0)
	assert(hero.activate_skill(KEY_F) and target.health == 290)
	assert(not hero.activate_skill(KEY_F))
	for i in 28:
		await physics_frame
	assert(target.health == 284)
	target.position = Vector2(40,0)
	assert(hero.activate_skill(KEY_R) and not hero.activate_skill(KEY_R))
	hero.take_damage(999)
	assert(hero.health == 14)
	for i in 25:
		await physics_frame
	assert(target.health == 280 and is_equal_approx(hero.position.x,72.0))
	hero.take_damage(50)
	assert(hero.health == 7 and hero.invulnerable_left == 1.3 and hero.phoenix_left == 60.0)
	hero.on_kill()
	assert(hero.dash_left == 0.0 and hero.health == 7)
	hero.on_kill()
	var old = p.snapshot()
	assert(PROGRESSION.valid(old) and PROGRESSION.extra_hp(old) == 8)
	hero.on_kill()
	assert(hero.health == 8)
	p.restore(old)
	assert(p.snapshot() == old)
	old.skills[0] = false
	assert(not PROGRESSION.valid(old))
	old = p.snapshot()
	old.level = 2
	assert(not PROGRESSION.valid(old))
	hero.invulnerable_left = 0.0
	hero.take_damage(999)
	assert(hero.health == 0)
	print("Player abilities PASS")
	quit(0)
