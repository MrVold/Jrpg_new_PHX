extends SceneTree

const BAG := preload("res://loot/inventory.gd")
const CATALOG := preload("res://loot/loot_catalog.gd")
const CLASSES := preload("res://player/classes.gd")
const PANEL := preload("res://loot/inventory_panel.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL ", label)
		failures += 1

func _test() -> void:
	var panel := PANEL.new()
	root.add_child(panel)
	var found := {}
	for role in CLASSES.LABELS.size():
		var bag := BAG.new()
		bag.adopt_class(role, false)
		panel.set_inventory(bag)
		panel.set_mode("craft")
		var other := (role + 1) % CLASSES.LABELS.size()
		for boss in [11, 12, 13]:
			var id := CATALOG.class_reward(role, boss)
			var item := CATALOG.item(id)
			check(not found.has(id) and id in panel.ids, "Unique workshop entry " + id)
			found[id] = true
			check(CATALOG.SELL_PRICES.has(id) and CLASSES.allows(role, id) and not CLASSES.allows(other, id), "Role restriction " + id)
			panel.selected = panel.ids.find(id)
			panel.handle_key(KEY_ENTER)
			check(not panel.feedback_ok, "Missing materials " + id)
			for mat: String in CATALOG.recipe(id):
				check(CATALOG.has_item(mat) and CATALOG.SOURCES.has(mat), "Source " + mat)
				bag.add_item(mat, CATALOG.recipe(id)[mat])
			panel.handle_key(KEY_ENTER)
			check(panel.feedback_ok and bag.count(id) == 1 and bag.activate(id), "Crafting and equipping " + id)
			check(bag.equipped(item.slot) == id, "Equipped " + id)
			if "--preview" in OS.get_cmdline_user_args() and role == 6:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://.godot/arsenal_%d.png" % boss)
		var armor := bag.equipped_armor
		var weapon := bag.equipped_weapon
		check(bag.speed_bonus() == CATALOG.item(armor).speed + CATALOG.item(weapon).speed, "Equipment speed")
		check(CLASSES.compatible(role, weapon, bag.equipped_shield, armor), "Save compatibility")
		check(not CLASSES.compatible(other, CLASSES.WEAPONS[other], CLASSES.SHIELDS[other], armor), "Reject incompatible armor")
		bag.add_item("class_scroll")
		check(bag.adopt_class(other, true), "Class change")
		check(bag.count(armor) == 1 and bag.count(weapon) == 1 and not bag.activate(armor), "Stow class gear")
	check(found.size() == CATALOG.CLASS_RECIPES.size() and found.size() == 21, "Complete boss pool")
	check(CATALOG.class_reward(0, 8).is_empty() and CATALOG.class_reward(-1, 13).is_empty(), "Invalid class and mini-boss")
	print("Arsenal ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
