extends SceneTree

const NPC := preload("res://village/npc.gd")
const DIALOGUE := preload("res://village/dialogue.gd")
var result := ""

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var field := Node2D.new()
	root.add_child(field)
	var panel = DIALOGUE.new()
	field.add_child(panel)
	panel.service_requested.connect(func(mode: String): result = mode)
	panel.closed.connect(func(): result = "closed")
	for role in ["merchant", "smith", "guide"]:
		var person = NPC.new()
		person.configure(role, "Snowmelt Fjord", 2)
		field.add_child(person)
		panel.open(person, "The stairs lie west of the market. Look for two stones carved with birds.")
		if role == "guide":
			panel.handle_key(KEY_E)
			assert(panel.branch == "Hidden paths")
			panel.handle_key(KEY_E)
			assert(panel.branch == "Down below?")
			panel.handle_key(KEY_E)
			assert(panel.branch == "")
			panel.handle_key(KEY_DOWN)
			panel.handle_key(KEY_E)
			assert(panel.branch == "Find a market" and panel._message.contains("Head"))
			panel.handle_key(KEY_ESCAPE)
			assert(result == "closed")
		else:
			panel.handle_key(KEY_DOWN)
			panel.handle_key(KEY_E)
			assert(panel.branch != "")
			panel.handle_key(KEY_ESCAPE)
			assert(result == "closed")
			panel.open(person,"")
			panel.handle_key(KEY_E)
			assert(result == ("buy" if role == "merchant" else "craft"))
		assert(not panel.visible)
	field.queue_free()
	await process_frame
	print("Village smoke: PASS")
	quit()
