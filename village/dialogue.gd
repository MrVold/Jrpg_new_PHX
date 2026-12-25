extends Control

signal closed
signal clue_requested
signal service_requested(mode: String)
signal quest_requested(npc)

const FONT: Font = preload("res://art/pixel.fnt")
const PERSON := preload("res://village/person_art.gd")
const CATALOG := preload("res://world/island_catalog.gd")
const SITES := preload("res://world/points_of_interest.gd")
const INK := Color("#172535")
const PALE := Color("#f3efd5")
const GOLD := Color("#f4ca80")
const MUTED := Color("#a5c4ba")
const EDGE := Color("#597571")
const PANEL := Color("#203742")
const TITLES := {"baker":"Baker", "scribe":"Scribe", "fisher":"Fisher", "merchant": "Merchant", "smith": "Smith", "guide": "Guide"}
const SERVICES := {"merchant": "buy", "smith": "craft"}

var speaker
var selected := 0
var branch := ""
var options: Array[String] = []
var hint := ""
var _message := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(480, 270)
	hide()

func open(npc, location_hint: String) -> void:
	speaker = npc
	hint = location_hint.strip_edges()
	if hint.is_empty():
		hint = "Look for two mossy stones. Stand between them to find the old stairs."
	_menu()
	show()

func _menu() -> void:
	selected = 0
	branch = ""
	var place: String = speaker.sector_name
	var odd: bool = speaker.variant % 2 == 1
	match speaker.role:
		"merchant":
			_message = "Every caravan stops in %s. Even a slime can pay for supper here." % place if odd else "Welcome to %s. Care to trade? I buy monster parts and spare gear." % place
			options = ["Trade", "What sells?", "Quest", "Goodbye"]
		"smith":
			_message = "Hear that ring? The forge is hot. Bring me the right parts and I can make them sing." if odd else "I make swords, armor and charms. Pick a pattern and I will show you what I need."
			options = ["Craft gear", "How to equip?", "Quest", "Goodbye"]
		"baker":
			_message = "The oven is hot. If you smell smoke, that is the first batch." if odd else "Welcome to my kitchen. The loaves are resting. I wish I could say the same."
			options = ["Local bread", "Our village", "Quest", "Goodbye"]
		"scribe":
			_message = "I write the letters here. Some have to travel farther than I can walk." if odd else "I keep a copy of every map in %s. The old ones have a lot more islands." % place
			options = ["Old charts", "Our village", "Quest", "Goodbye"]
		"fisher":
			_message = "The one that got away was as big as this well. Ask anyone." if odd else "I used to fish for pearls. Now I fish for stories. Have a seat."
			options = ["Pearl beds", "Our village", "Goodbye"]
		"guide":
			_message = "I chart the old paths of %s. Some lead deeper than my maps can show." % place if odd else "Welcome to %s. There are old stones here, and stories older still." % place
			options = ["Hidden paths", "Find a market", "Quest", "Goodbye"]
			if not speaker.delivery.is_empty():
				_message = speaker.delivery
				speaker.delivery = ""
	queue_redraw()

func _market_hint() -> String:
	var id: int = speaker.location_id
	var here := Vector2i(id % CATALOG.DIMENSIONS.x, id / CATALOG.DIMENSIONS.x)
	if here in CATALOG.MARKETS:
		var sites := SITES.generate(here, CATALOG.sector(here).layout)
		var offset: Vector2 = sites.well - sites.square
		var directions := ["east", "southeast", "south", "southwest", "west", "northwest", "north", "northeast"]
		var side: String = directions[posmod(roundi(offset.angle() * 4.0 / PI), 8)]
		return "Trade at the striped stall. Head %s to the two cottages. The baker and scribe need help." % side
	var nearest: Vector2i = CATALOG.START
	for site: Vector2i in CATALOG.MARKETS:
		if here.distance_squared_to(site) < here.distance_squared_to(nearest):
			nearest = site
	var direction := ""
	if nearest.y != here.y:
		direction = "north" if nearest.y < here.y else "south"
	if nearest.x != here.x:
		direction += "west" if nearest.x < here.x else "east"
	return "Head %s to %s. Look for the striped stall and the glow of the forge." % [direction, CATALOG.sector(nearest).name]

func _ask(topic: String) -> void:
	branch = topic
	selected = 0
	match topic:
		"Our village":
			_message = "We share the well. The baker lives on the left, the scribe on the right. Our fisher sits out front."
			options = ["Back", "Goodbye"]
		"Local bread":
			_message = "I grind dry briar seeds for flour. The bread stays fresh for a week. The thorns take a little longer."
			options = ["Back", "Goodbye"]
		"Old charts":
			_message = "The old stair signs look like three stones in a ring. Ask a guide to mark a search area on your map."
			options = ["Back", "Goodbye"]
		"Pearl beds":
			_message = "Tide Pincers swallow pearls. Keep a little distance and wait for them to lunge before you go in."
			options = ["Back", "Goodbye"]
		"Hidden paths":
			clue_requested.emit()
			_message = hint
			options = ["Down below?", "Back", "Goodbye"]
		"Down below?":
			_message = "Follow the stairs down three floors. Search near the far exit for a chest before heading home."
			options = ["Back", "Goodbye"]
		"Find a market":
			_message = _market_hint()
			options = ["Travel tips", "Back", "Goodbye"]
		"Travel tips":
			_message = "Hold Shift to run. On the island map, pick a market you visited and press T to travel there."
			options = ["Hidden paths", "Back", "Goodbye"]
		"What sells?":
			_message = "I buy the things you find after a fight. Check the smith first. The best pieces go into gear."
			options = ["Trade", "Back", "Goodbye"]
		"How to equip?":
			_message = "Open your bag with I. Choose a piece and press Enter. Your old gear goes back in the bag."
			options = ["Gear effects", "Back", "Goodbye"]
		"Gear effects":
			_message = "Blades cut deeper. Armor raises your health limit. Accessories give you a quicker step."
			options = ["Craft gear", "Back", "Goodbye"]
	queue_redraw()

func _close() -> void:
	hide()
	speaker = null
	closed.emit()

func handle_key(key: Key) -> void:
	if not visible:
		return
	match key:
		KEY_ESCAPE:
			_close()
		KEY_UP, KEY_W:
			selected = posmod(selected - 1, options.size())
		KEY_DOWN, KEY_S:
			selected = (selected + 1) % options.size()
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			var option := options[selected]
			match option:
				"Goodbye":
					_close()
				"Back":
					_menu()
				"Quest":
					var giver = speaker
					hide()
					speaker = null
					quest_requested.emit(giver)
				"Trade", "Craft gear":
					var mode: String = SERVICES[speaker.role]
					hide()
					speaker = null
					service_requested.emit(mode)
				_:
					_ask(option)
	queue_redraw()

func _text(x: int, y: int, message: String, tint: Color, font_size: int = 8) -> void:
	draw_string(FONT, Vector2(x, y), message.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)

func _paragraph(message: String) -> void:
	var line := ""
	var y := 202
	for word in message.split(" ", false):
		if line.length() + word.length() + 1 > 36:
			_text(96, y, line, PALE)
			y += 11
			line = ""
		line = word if line.is_empty() else line + " " + word
	_text(96, y, line, PALE)

func _draw() -> void:
	if not is_instance_valid(speaker):
		return
	draw_rect(Rect2(0,0,480,270), Color("#0c172d30"))
	draw_rect(Rect2(8,157,464,107), INK)
	draw_rect(Rect2(9,158,462,105), EDGE)
	draw_rect(Rect2(10,159,460,103), PANEL)
	draw_rect(Rect2(12,161,456,1), Color("#3d5857"))
	draw_rect(Rect2(15,165,73,91), INK)
	var hues: Array = PERSON.HUES[speaker.role]
	var backdrop: Color = hues[0]
	draw_rect(Rect2(16,166,71,89), backdrop.darkened(0.25))
	for i in range(6):
		draw_rect(Rect2(17+i*2,192-i*4,69-i*4,62+i*4), backdrop)
	for p in [Vector2(22, 185), Vector2(76,174), Vector2(77,213), Vector2(31,177)]:
		draw_rect(Rect2(p, Vector2(3,1)), GOLD)
		draw_rect(Rect2(p-Vector2(-1,1), Vector2(1,3)), GOLD)
	draw_set_transform(Vector2(51,228),0,Vector2(2,2))
	PERSON.draw_person(self, speaker.role, speaker.variant, false, 0)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(18,245,67,7), backdrop.darkened(0.2))
	_text(96,184,speaker.display_name,GOLD,16)
	_text(195,182,TITLES[speaker.role],MUTED)
	draw_rect(Rect2(96,188,216,1), EDGE)
	_paragraph(_message)
	_text(96,254,"W/S SELECT   E CHOOSE   ESC LEAVE",MUTED)
	draw_rect(Rect2(322,166,1,89), EDGE)
	var height := 19 if options.size() == 4 else 23
	for i in range(options.size()):
		var y := (167 if options.size() == 4 else 170) + i * (height + 4)
		var active := selected == i
		draw_rect(Rect2(331,y,131,height), GOLD if active else INK)
		draw_rect(Rect2(332,y+1,129,height-2), Color("#405956") if active else Color("#293f48"))
		if active:
			for j in range(3):
				draw_rect(Rect2(340+j*2,y+height/2-4+j*2,2,9-j*4),GOLD)
		var label := options[i]
		if label == "Quest" and speaker.quest_mark in ["!", "?"]:
			label += " " + speaker.quest_mark
		_text(353,y+height/2+4,label,GOLD if active else PALE)
