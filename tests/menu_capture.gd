extends SceneTree

const GAME := preload("res://game.tscn")
const SLOT := preload("res://saves/save_slot.gd")

func _initialize() -> void:
	call_deferred("_run")

func _snap(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	print(name, " ", image.save_png("res://.godot/" + name + ".png"))

func _run() -> void:
	var game = GAME.instantiate()
	game.slot = SLOT.new("res://.godot/menu-preview-" + str(Time.get_ticks_usec()))
	root.add_child(game)
	await _snap("title-new")
	game._choose("new")
	await _snap("choose-class")
	game.picker.handle_key(KEY_ENTER)
	await physics_frame
	for id in ["star_cleaver", "sun_guard", "star_crown"]:
		game.world.inventory.add_item(id)
		game.world.inventory.activate(id)
	game._pause()
	await _snap("pause")
	game._choose("save")
	await _snap("pause-saved")
	game._choose("title")
	await _snap("title")
	game._choose("new")
	await _snap("confirm")
	for path in game.slot.paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.queue_free()
	await process_frame
	if DisplayServer.get_name() != "headless":
		await create_timer(0.18).timeout
	await process_frame
	quit()

