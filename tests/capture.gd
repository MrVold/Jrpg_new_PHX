extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var scene = load("res://world/main.tscn").instantiate()
	if "--guard" in OS.get_cmdline_user_args() or "--archer" in OS.get_cmdline_user_args():
		scene.start_class = 2
	if "--mastery" in OS.get_cmdline_user_args():
		scene.start_class = 5
	scene.tips_enabled = false
	root.add_child(scene)
	current_scene = scene
	var zoom_map := "--map-zoom" in OS.get_cmdline_user_args()
	var show_map := "--map" in OS.get_cmdline_user_args() or zoom_map
	var show_zone := "--zone" in OS.get_cmdline_user_args()
	var show_monsters := "--monsters" in OS.get_cmdline_user_args()
	var show_dungeon := "--dungeon" in OS.get_cmdline_user_args()
	var show_inventory := "--inventory" in OS.get_cmdline_user_args()
	var show_attack := "--attack" in OS.get_cmdline_user_args()
	var showcase := "--showcase" in OS.get_cmdline_user_args()
	var special := ""
	for option in ["bar", "mastery", "guard", "archer", "alchemy", "lord", "entrance", "depth-map", "dialogue", "shop", "workshop", "gear", "outfit", "skills", "stats", "quests", "offer", "boss"]:
		if "--" + option in OS.get_cmdline_user_args():
			special = option
	if special == "mastery":
		scene.player.progression.award(450)
		for index in [0, 3, 4]:
			scene.player.progression.learn_mastery(index)
		scene.character_panel.open_class(scene.player)
		scene.character_panel.handle_key(KEY_DOWN)
	elif special == "bar":
		scene.player.progression.award(500)
		for index in [0, 3, 12]:
			scene.player.progression.learn(index)
		scene.player.progression.art_cooldown = 3.0
		scene.player.progression.cooldowns[0] = 1.7
		scene.player.progression.dispel_cd = 4.5
	elif special == "lord":
		scene._enter_dungeon(42)
		scene.dungeon._build_floor(3)
		var lord = get_nodes_in_group("enemies").back()
		scene.player.position = lord.position - Vector2(70, 0)
		scene.player.get_node("Camera2D").reset_smoothing()
		scene.hud.notice_left = 0
	elif special in ["guard", "archer"]:
		for id in ["ember_fang", "sun_guard", "wind_pin", "tower_shield"]:
			scene.inventory.add_item(id)
			scene.inventory.activate(id)
		scene.inventory.add_item("ash_bow")
		scene._set_inventory_open(true)
		if special == "guard":
			scene.inventory_panel.handle_key(KEY_RIGHT)
			scene.inventory_panel.handle_key(KEY_UP)
	elif special in ["skills", "stats", "alchemy"]:
		var progress = scene.player.progression
		progress.award(770)
		for index in [0, 1, 3, 6]:
			progress.learn(index)
		for index in [0, 1, 1, 2]:
			progress.spend_stat(index)
		scene.character_panel.open(scene.player, special != "stats")
		if special == "alchemy":
			scene.character_panel.handle_key(KEY_LEFT)
		scene.character_panel.handle_key(KEY_DOWN)
	elif special == "quests":
		for npc in scene.villagers:
			scene.quests.accept(npc)
		scene._open_quests()
	elif special == "offer":
		scene._open_quests(scene.villagers[0])
	elif special == "boss":
		var boss = get_nodes_in_group("enemies").back()
		scene.player.position = boss.position - Vector2(70, 0)
		scene.player.get_node("Camera2D").reset_smoothing()
	elif special == "entrance" or special == "depth-map":
		scene.player.position = scene.entrance.position + Vector2(0, 27)
		scene.player.get_node("Camera2D").reset_smoothing()
		scene._update_secret(scene.player.position)
		scene.hud.notice_left = 0
		if special == "depth-map":
			scene._enter_dungeon(scene.entrance.entrance_id)
			scene._set_map_open(true)
	elif special in ["dialogue", "shop", "workshop"]:
		var npc = scene.villagers[2 if special == "workshop" else 1]
		scene.player.position = npc.position + Vector2(0, 27)
		scene.player.get_node("Camera2D").reset_smoothing()
		scene._talk(npc)
		if special == "shop":
			scene.dialogue.handle_key(KEY_E)
		if special == "workshop":
			for id in ["moss_shard", "moss_shard", "moss_shard", "slime_gel", "slime_gel", "briar_seed"]:
				scene.inventory.buy(id)
			scene.dialogue.handle_key(KEY_E)
	elif special in ["gear", "outfit"]:
		for id in ["star_cleaver", "sun_guard", "star_crown"]:
			scene.inventory.add_item(id)
			scene.inventory.activate(id)
		if special == "gear":
			scene._set_inventory_open(true)
			scene.inventory_panel.handle_key(KEY_RIGHT)
	elif show_map:
		scene._transition(Vector2i.RIGHT)
		scene._set_map_open(true)
		if zoom_map:
			scene.hud.atlas._change_zoom(3.1, Vector2(245, 105))
	elif show_zone:
		scene._load_zone(Vector2i(4, 4))
		scene.hud.notice_left = 0
	elif show_monsters:
		for child in scene.zone_root.get_children():
			if not child.is_in_group("enemies"):
				child.hide()
		var monsters := get_nodes_in_group("enemies")
		for i in range(monsters.size()):
			var monster = monsters[i]
			monster.set_physics_process(false)
			if i >= 8:
				monster.hide()
			else:
				monster.species = i
				monster.position = scene.player.position + Vector2(-105 + (i % 4) * 70, -45 if i < 4 else 35)
				if i in [2, 7]:
					monster.ai_state = "windup"
					monster.aim_dir = Vector2.DOWN
	elif show_dungeon:
		scene._enter_dungeon(42)
		scene.dungeon._build_floor(3)
		scene.player.position = Vector2(680, 320)
		scene.player.invulnerable_left = 0
		scene.hud.notice_left = 0
	elif show_inventory:
		scene.inventory.add_item("moon_blade")
		scene.inventory.add_item("warden_core", 3)
		scene.inventory.add_item("wisp_essence", 2)
		scene._set_inventory_open(true)
	elif show_attack:
		scene.player.facing = Vector2.RIGHT
		scene.player._start_attack()
		scene.player.attack_left = scene.player.ATTACK_DURATION * 0.53
		scene.player.set_physics_process(false)
	elif showcase:
		var anchor: Vector2 = scene.layout.center
		for structure: Dictionary in scene.poi_data.structures:
			if structure.kind == 3:
				anchor = structure.pos
				break
		scene.player.position = anchor + Vector2(0, 62)
		scene.player.get_node("Camera2D").reset_smoothing()
		scene.player.invulnerable_left = 0
		var monsters := get_nodes_in_group("enemies")
		for i in range(monsters.size()):
			var monster = monsters[i]
			monster.set_physics_process(false)
			if i < 3:
				monster.position = scene.player.position + [Vector2(70, 5), Vector2(105, -25), Vector2(-85, 10)][i]
			else:
				monster.hide()
	for i in range(20):
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var name := "map_zoom" if zoom_map else "map" if show_map else "zone" if show_zone else "monsters" if show_monsters else "dungeon" if show_dungeon else "inventory" if show_inventory else "attack" if show_attack else "showcase" if showcase else "preview"
	var path := "res://.godot/%s.png" % (name if special.is_empty() else special)
	print("Preview save result: ", image.save_png(path))
	scene.queue_free()
	await process_frame
	await process_frame
	quit()
