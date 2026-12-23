extends SceneTree
const ENEMY = preload("res://enemies/enemy.tscn")
const LOOT = preload("res://loot/loot_catalog.gd")

class Dummy extends Node2D:
	var hits := 0
	func take_damage(amount, _direction):
		hits += amount

var shots := 0
var failed := false
func _initialize():
	call_deferred("_test")
func _shot(_o, _d):
	shots += 1
func test(ok: bool, note: String):
	if not ok:
		failed = true
		printerr("FAIL: ", note)
func _test():
	var rng := RandomNumberGenerator.new()
	for i in range(8):
		for floor_index in range(4):
			for _roll in range(400):
				test(LOOT.item(LOOT.roll_drop(i, rng, floor_index)).get("type") != "equipment", "normal loot")
	var grid := ColorRect.new()
	grid.color = Color("#405669")
	grid.size = Vector2(480, 270)
	root.add_child(grid)
	var preview := "--preview" in OS.get_cmdline_user_args()
	var dummy = Dummy.new()
	root.add_child(dummy)
	for row in (2 if preview else 1):
		for i in 3:
			var mob = ENEMY.instantiate()
			mob.species = 8 + i
			mob.position = Vector2(80 + i * 160, 85 + row * 115)
			mob.target = dummy
			dummy.position = mob.position + Vector2.UP * 30
			root.add_child(mob)
			mob.set_physics_process(false)
			mob.cast_requested.connect(_shot)
			test(LOOT.roll_drop(i + 8, rng, 0) in ["ember_fang", "reef_shell", "veil_crown"], "boss loot")
			if preview:
				if row == 1:
					mob.health = 7
					dummy.position = mob.position + Vector2.DOWN * 30
					mob._physics_process(0.01)
					mob._physics_process(0.38)
				continue
			dummy.hits = 0
			for _step in 30:
				mob._physics_process(1.0 / 60.0)
			test(mob.ai_state == "windup" and dummy.hits == 0, "windup")
			for _step in 60:
				mob._physics_process(1.0 / 60.0)
			test(dummy.hits == 2 if i < 2 else shots == 3, "hit")
			mob.take_damage(mob.health - 4)
			for _step in 150:
				mob._physics_process(1.0/60)
			if i == 2:
				test(shots == 8, "enraged fan")
			mob.take_damage(5)
			test(mob.is_queued_for_deletion(), "died")
	if preview:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/boss_preview.png")
	print("Boss tests ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
