extends SceneTree

const FLOOR := preload("res://dungeons/dungeon.gd")
const HERO := preload("res://player/player.tscn")
const DANGER := preload("res://world/danger.gd")
const PLATE := preload("res://dungeons/spike_plate.gd")
const MAP := preload("res://dungeons/depth_map.gd")
var failures := 0

func _initialize():
	call_deferred("_test")

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", description)

func _test():
	var field := Node2D.new()
	root.add_child(field)
	var hero = HERO.instantiate()
	field.add_child(hero)
	var map = MAP.new()
	root.add_child(map)
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	var claims := {}
	var awards := []
	for peak in [false, true]:
		var site := 13 if peak else 31
		var d := FLOOR.new()
		field.add_child(d)
		d.mountain = peak
		d.claimed_ids = claims
		d.treasure_found.connect(func(id): claims[id] = true; awards.append(id))
		d.enter(hero, site)
		for level in [1, 2, 3]:
			d._build_floor(level)
			check(d.title == ("FROST SPINE" if peak else "SALT VAULT"), "Title")
			hero.position = d.secret_door
			hero.set_physics_process(false)
			d._unhandled_key_input(event)
			check(not d.bonus_room, "Paused door")
			hero.set_physics_process(true)
			d._unhandled_key_input(event)
			check(d.bonus_room and d.level == level and d.traps.size() == 4, "Hidden room")
			var enemies := get_nodes_in_group("enemies")
			check(enemies.size() == level + 2, "Monsters")
			var mob = enemies[0]
			check(mob.level == DANGER.level_for(d.zone_coord, mob.species, 0, level, peak, true), "Encounter level")
			map.inspect(d, hero.position, enemies)
			await process_frame
			var plate
			for c in d.contents.get_children():
				if c is PLATE:
					plate = c
					break
			hero.position = plate.position
			hero.health = 6
			hero.invulnerable_left = 0.0
			hero.set_physics_process(false)
			plate.phase = 2.65
			plate._physics_process(0.1)
			check(plate.phase == 2.65 and hero.health == 6, "Paused trap")
			hero.set_physics_process(true)
			plate._physics_process(0.1)
			check(hero.health == 5, "Spike damage")
			hero.position = d.chest
			var n := awards.size()
			d._unhandled_key_input(event)
			d._unhandled_key_input(event)
			check(awards.size() == n + 1 and claims.has(1000 + site * 10 + level), "One cache")
			hero.position = d.down
			d._unhandled_key_input(event)
			check(not d.bonus_room and d.level == level and not d.treasure_claimed, "Independent main cache")
			hero.position = d.secret_door
			d._unhandled_key_input(event)
			check(d.treasure_claimed, "Revisit")
			hero.position = d.up
			d._unhandled_key_input(event)
			check(not d.bonus_room, "West return")
		d._leave()
		d.queue_free()
	var restored := FLOOR.new()
	field.add_child(restored)
	restored.claimed_ids = claims
	restored.enter(hero, 31, false, 2, {"bonus_room": true, "mobs": [[0, Vector2(510, 300), 1, 17]]})
	var survivor = get_nodes_in_group("enemies")[0]
	check(restored.bonus_room and restored.treasure_claimed and survivor.health == 1 and survivor.level == 17, "Saved vault")
	print("Dungeon secrets ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
