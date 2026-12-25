extends SceneTree

const ISLAND := preload("res://world/island_catalog.gd")
const SITES := preload("res://world/points_of_interest.gd")
const NPC := preload("res://village/npc.gd")
const CHAT := preload("res://village/dialogue.gd")
const BOOK := preload("res://village/quests.gd")
const BAG := preload("res://loot/inventory.gd")

func _initialize():
	call_deferred("_test")

func _test():
	var panel := CHAT.new()
	root.add_child(panel)
	var book := BOOK.new()
	var bag := BAG.new()
	var npc := NPC.new()
	root.add_child(npc)
	for zone in ISLAND.MARKETS:
		var area := SITES.generate(zone, ISLAND.sector(zone).layout)
		var loc := ISLAND.location_id(zone)
		assert(area.well != Vector2.INF and area.villagers.size() == 6)
		for index in 6:
			npc.configure(area.villagers[index].role, ISLAND.sector(zone).name, loc)
			var key := BOOK.key_for(npc)
			if index < 3:
				assert(key == loc * 3 + index)
				continue
			panel.open(npc, "")
			await process_frame
			if index == 5:
				assert(not panel.options.has("Quest") and book.mark(npc, bag) == "" and not book.accept(npc))
				continue
			assert(panel.options.has("Quest") and book.accept(npc))
			book.record_kill(11, 3)
			assert(book.progress(key, bag) == 0)
			if index == 3:
				assert(book.search(zone, area.square).is_empty())
				assert(not book.search(zone, area.well + Vector2(0, 26)).is_empty())
				assert(book.search(zone, area.well).is_empty())
			else:
				var guide := NPC.new()
				guide.configure("guide", "", loc)
				book.visit(guide)
				assert(book.progress(key, bag) == 0)
				guide.configure("guide", "", BOOK.job(key).visit)
				book.visit(guide)
				assert(guide.delivery != "")
				guide.free()
			assert(BOOK.valid(book.snapshot()))
			var copy := BOOK.new()
			copy.restore(book.snapshot())
			assert(copy.claim(npc, bag) and not copy.claim(npc, bag))
			book = copy
	assert(book.records.size() == 30)
	assert(not BOOK.valid({191:0}) and not BOOK.valid({999:0}))
	print("Settlement dialogues and 30 errands PASS")
	quit()
