extends SceneTree

const DUNGEON := preload("res://dungeons/dungeon.gd")
const HERO := preload("res://player/player.tscn")
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var hero = HERO.instantiate()
	world.add_child(hero)
	hero.position = Vector2(400, 400)
	var dungeon = DUNGEON.new()
	world.add_child(dungeon)
	var spawned := [0]
	dungeon.enemy_spawned.connect(func(_enemy): spawned[0] += 1)
	dungeon.enter(hero, 42)
	await physics_frame
	if dungeon.level != 1 or spawned[0] != 5:
		failed = true
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_E
	hero.position = dungeon.down
	dungeon._unhandled_key_input(key)
	if dungeon.level != 2 or spawned[0] != 11:
		failed = true
	hero.position = dungeon.down
	dungeon._unhandled_key_input(key)
	if dungeon.level != 3:
		failed = true
	hero.position = dungeon.up
	dungeon._unhandled_key_input(key)
	if dungeon.level != 2:
		failed = true
	hero.position = dungeon.up
	dungeon._unhandled_key_input(key)
	hero.position = dungeon.up
	dungeon._unhandled_key_input(key)
	if dungeon.active or hero.get_parent() != world or hero.position != Vector2(400, 400):
		failed = true
	world.queue_free()
	await process_frame
	await process_frame
	print("Dungeon smoke: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
