extends SceneTree

const MOB := preload("res://enemies/enemy.tscn")
const BOLT := preload("res://enemies/wisp_bolt.tscn")
const ENEMY := preload("res://enemies/enemy.gd")

class Hero extends CharacterBody2D:
	var damage := 0
	func take_damage(amount: int, _direction: Vector2) -> void:
		damage += amount

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL ", label)
		failures += 1

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var hero := Hero.new()
	hero.add_to_group("player")
	root.add_child(hero)
	for species in ENEMY.TOTAL_SPECIES:
		var mob = MOB.instantiate()
		mob.species = species
		root.add_child(mob)
		mob.set_physics_process(false)
		mob.target = hero
		var base: int = ENEMY.BASE_HP[species]
		var boss := species >= ENEMY.SPECIES_COUNT
		check(mob.level == 1 and mob.health == base, "Original level 1 HP")
		check(mob.melee_damage == (2 if boss else 1), "Original level 1 damage")
		var last_hp := base
		for rank in range(2, 37):
			mob.scale_to(rank)
			check(mob.level == rank and mob.health == mob.max_health and mob.health >= last_hp and mob.health == ENEMY.hp_at(species, rank), "Level curve")
			check(mob.melee_damage <= (4 if boss else 2) and mob.bolt_damage <= 2, "Damage caps")
			last_hp = mob.health
		mob.scale_to(99999)
		check(mob.level == 36 and mob.health == last_hp and last_hp > 2 * base, "Max rank")
		mob.take_damage(last_hp - last_hp / 3)
		var hp: int = mob.health
		for i in 12:
			mob.scale_to(1)
			check(mob.health >= 1 and mob.health <= base / 2, "Downscale preserves enrage")
			mob.scale_to(36)
			check(mob.health == hp, "No free healing or damage on repeated class changes")
		mob.health = 1
		mob.scale_to(3)
		mob.scale_to(36)
		check(mob.health == 1, "Saved HP overrides old fraction")
		hero.damage = 0
		if species == ENEMY.Species.SLIME:
			mob.ai_state = "lunge"
			mob.state_left = 0.05
			mob._physics_process(0.01)
			check(hero.damage == 2, "Contact scaling")
		if species == ENEMY.Species.REEF_TITAN:
			mob.ai_state = "windup"
			mob._physics_process(0.01)
			check(hero.damage == 4, "Boss slam scaling")
		if species == ENEMY.Species.WISP:
			var bolt = BOLT.instantiate()
			bolt.damage = mob.bolt_damage
			root.add_child(bolt)
			bolt._on_body_entered(hero)
			check(hero.damage == 2, "Projectile scaling")
		mob.take_damage(999)
		mob.scale_to(5)
		check(mob.health <= 0, "Level-up cannot revive defeated foes")
		mob.queue_free()
	await process_frame
	var mob = MOB.instantiate()
	mob.species = ENEMY.Species.WISP
	mob.target = hero
	root.add_child(mob)
	mob.set_physics_process(false)
	hero.position = Vector2(150, 0)
	hero.velocity = Vector2(0, 170)
	mob._physics_process(0.01)
	check(mob.aim_dir == Vector2.RIGHT, "Novice shoots directly")
	mob.scale_to(36)
	mob.ai_state = "hunt"
	mob._physics_process(0.01)
	var announced: Vector2 = mob.aim_dir
	check(announced.y > 0.1, "Veteran leads a moving hero")
	hero.velocity = Vector2(0, -170)
	mob._physics_process(0.1)
	check(mob.aim_dir == announced, "Announced aim stays fixed")
	mob.queue_free()
	await process_frame
	var lord = MOB.instantiate()
	lord.species = ENEMY.Species.ABYSS_SENTINEL
	lord.target = hero
	root.add_child(lord)
	lord.set_physics_process(false)
	hero.position = Vector2(30, 0)
	lord._physics_process(0.01)
	check(lord.lord.inner > 0, "Novice follows standard ring rotation")
	lord.ai_state = "hunt"
	lord.scale_to(36)
	lord._physics_process(0.01)
	check(lord.lord.inner == 0 and lord.lord.outer == 65, "Veteran punishes a close approach")
	lord.queue_free()
	await process_frame
	print("Scaling ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
