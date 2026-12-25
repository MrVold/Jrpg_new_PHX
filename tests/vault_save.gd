extends SceneTree

const WORLD := preload("res://world/main.tscn")
const SAVE := preload("res://saves/progress.gd")
var failures := 0

func _initialize():
	call_deferred("_test")

func check(ok: bool, label: String):
	if not ok:
		printerr("FAIL: ", label)
		failures += 1

func interact(world, point: Vector2):
	world.player.position = point
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = true
	world.dungeon._unhandled_key_input(key)

func _test():
	var world = WORLD.instantiate()
	root.add_child(world)
	world.actions._process(0)
	check(world.actions.visible_slots == [0], "Starter class action")
	world.player.progression.award(500)
	for index in [0, 3, 12]:
		world.player.progression.learn(index)
	world.actions._process(0)
	check(world.actions.visible_slots == [0,1,2,3], "Learned skills on bar")
	world._load_zone(Vector2i(3, 2))
	world.player.position = world.entrance.position + Vector2(0,20)
	world._update_secret(world.player.position)
	world._enter_dungeon(world.entrance.entrance_id)
	interact(world, world.dungeon.down)
	interact(world, world.dungeon.secret_door)
	check(world.dungeon.mountain and world.dungeon.bonus_room and world.dungeon.level == 2, "Mountain vault")
	interact(world, world.dungeon.chest)
	get_nodes_in_group("enemies")[0].take_damage(100)
	get_nodes_in_group("enemies")[1].take_damage(1)
	var data := SAVE.capture(world)
	check(SAVE.valid(data), "Vault save valid")
	world.free()
	world = WORLD.instantiate()
	world.initial_state = data
	root.add_child(world)
	var after := SAVE.capture(world)
	check(after.underground == data.underground, "Ranks, drops and damage")
	check(world.dungeon.treasure_claimed and world.dungeon.bonus_room and world.dungeon.mountain, "Vault restored")
	interact(world, world.dungeon.up)
	check(not world.dungeon.treasure_claimed and not world.dungeon.bonus_room, "Main chest independent")
	interact(world, world.dungeon.secret_door)
	interact(world, world.dungeon.chest)
	check(world.inventory.stacks == data.stacks and world.dungeon.treasure_claimed, "No repeated loot")
	world.free()
	print("Vault save: ", "PASS" if failures == 0 else "FAIL")
	quit(int(failures > 0))
