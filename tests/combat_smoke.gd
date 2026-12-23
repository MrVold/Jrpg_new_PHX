extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")
	create_timer(30).timeout.connect(func(): printerr("Combat test timed out"); quit(1))

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", message)

func _run() -> void:
	var scene = load("res://world/main.tscn").instantiate()
	root.add_child(scene)
	await physics_frame
	var hero = scene.player
	scene.inventory.unequip("weapon") # Check unarmed damage.
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	scene._spawn_enemy(hero.position + Vector2(0, -24), 0)
	var dummy = get_nodes_in_group("enemies").back()
	dummy.set_physics_process(false)
	hero.facing = Vector2.UP
	var initial := 0
	for quantity in scene.inventory.stacks.values():
		initial += int(quantity)
	for hit in range(3):
		Input.action_press("ui_accept")
		await physics_frame
		await physics_frame
		Input.action_release("ui_accept")
		for frame in range(32):
			await physics_frame
		if hit < 2:
			check(is_instance_valid(dummy) and dummy.health == 2 - hit, "Animated strike %d" % (hit + 1))
	for frame in range(60):
		await physics_frame
	var total := 0
	for quantity in scene.inventory.stacks.values():
		total += int(quantity)
	check(total == initial + 1, "Combat drop collected automatically")
	scene.queue_free()
	await process_frame
	await process_frame
	print("Combat smoke: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
