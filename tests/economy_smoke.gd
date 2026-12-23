extends SceneTree

const INVENTORY := preload("res://loot/inventory.gd")
const CATALOG := preload("res://loot/loot_catalog.gd")
const PANEL := preload("res://loot/inventory_panel.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")
	create_timer(10.0).timeout.connect(func(): printerr("Economy timeout"); quit(1))

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", message)

func _run() -> void:
	var bag := INVENTORY.new()
	var panel := PANEL.new()
	root.add_child(panel)
	panel.set_inventory(bag)
	await process_frame
	check(not bag.buy("sun_guard") and not bag.sell("moss_shard"), "Unknown stock and empty sale")
	check(not bag.craft("unknown") and not bag.unequip("unknown"), "Reject invalid actions")
	check(not bag.activate("wind_pin") and bag.gold == 100, "Missing gear")
	for id: String in CATALOG.SHOP:
		check(CATALOG.SHOP[id] > CATALOG.SELL_PRICES[id], "Positive merchant spread")
	for id: String in CATALOG.ITEMS.keys() + CATALOG.EQUIPMENT.keys():
		check(CATALOG.SELL_PRICES.has(id), "Can sell " + id)
	panel.set_mode("buy")
	panel.handle_key(KEY_ENTER)
	check(bag.gold == 96 and bag.count("moss_shard") == 1, "Buy through panel")
	panel.handle_key(KEY_RIGHT)
	panel.handle_key(KEY_ENTER)
	check(bag.gold == 98 and bag.count("moss_shard") == 0, "Sell through panel")
	check(bag.buy("moss_shard") and not bag.craft("moss_mail"), "Partial recipe rejected")
	check(bag.count("moss_shard") == 1, "Missing materials never consumed")
	for id in ["moss_shard", "moss_shard", "slime_gel", "slime_gel", "briar_seed"]:
		check(bag.buy(id), "Buy starting ingredients")
	check(bag.gold == 70, "Total cost of starting set")
	panel.set_mode("craft")
	for i in range(3):
		panel.handle_key(KEY_ENTER)
		check(panel.feedback_ok, "Craft item through panel")
		panel.handle_key(KEY_DOWN)
	panel.set_mode("bag")
	for i in range(3):
		panel.handle_key(KEY_ENTER)
		check(panel.feedback_ok, "Equip gear through panel")
	check(bag.stacks.is_empty(), "Equipped gear leaves bag")
	check(bag.attack_bonus() == 1 and bag.health_bonus() == 1 and bag.speed_bonus() == 10, "Starting bonuses")
	check(not bag.sell("reed_saber"), "Cannot sell worn gear")
	panel.handle_key(KEY_LEFT)
	panel.handle_key(KEY_ENTER)
	check(bag.attack_bonus() == 0 and bag.count("reed_saber") == 1, "Remove from gear tab")
	bag.gold = 0
	check(not bag.buy("healing_draught") and bag.gold == 0, "Insufficient gold")
	bag = INVENTORY.new()
	bag.adopt_class(2, false)
	panel.set_inventory(bag)
	for id: String in CATALOG.RECIPES:
		var recipe: Dictionary = CATALOG.RECIPES[id]
		for ingredient: String in recipe:
			bag.add_item(ingredient, recipe[ingredient])
		check(bag.craft(id) and bag.activate(id), "Craft and wear " + id)
	check(bag.count("moss_mail") == 1 and bag.count("dusk_band") == 1, "Gear returned on swap")
	check(bag.attack_bonus() == 4 and bag.health_bonus() == 3 and bag.speed_bonus() == 25, "Final bonuses")
	for slot in bag.SLOTS:
		if slot == "shield":
			check(not bag.unequip(slot), "Guard keeps required shield")
		else:
			check(bag.unequip(slot) and not bag.unequip(slot), "Removed once")
	panel.set_mode("craft")
	panel.handle_key(KEY_ENTER)
	check(not panel.feedback_ok and panel.feedback.contains("MERCHANTS"), "Missing recipe identifies a material source")
	for mode in ["craft", "buy", "sell", "bag", "gear"]:
		if mode == "gear":
			for id in ["star_cleaver", "sun_guard", "star_crown"]:
				check(bag.activate(id), "Reequip gear")
		panel.set_mode(mode)
		for index in range(panel.ids.size()):
			if index > 0:
				panel.handle_key(KEY_DOWN)
			await process_frame
			if "--preview" in OS.get_cmdline_user_args() and index in [0, 3, 8]:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://.godot/economy_%s%d.png" % [mode, index])
	panel.queue_free()
	await process_frame
	print("Economy smoke: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
