extends Control

signal closed

const BOOK := preload("res://village/quests.gd")
const FACE := preload("res://village/person_art.gd")
const ICON := preload("res://loot/item_icon.gd")
const ITEMS := preload("res://loot/loot_catalog.gd")
const FONT: Font = preload("res://art/pixel.fnt")
const INK := Color("#172536")
const PANEL := Color("#23394a")
const PALE := Color("#f5eed8")
const EDGE := Color("#537278")
const MUTED := Color("#acc8c4")
const GOLD := Color("#f0c77e")
const MINT := Color("#91e2ba")
const ROWS := 6

# Goals count existing discoveries, so players continuing an old journey
# receive credit without visiting the same places again.
const GOALS := [
	["FIRST ROUTE", "Visit 4 different sectors", 4, "class_scroll", 1],
	["CAVE SURVEY", "Find 3 hidden entrances", 3, "deep_sigil", 2],
	["GOOD NEIGHBOR", "Turn in 5 village quests", 5, "warden_core", 3],
	["TRAILBLAZER", "Visit 16 different sectors", 16, "astral_relic", 2],
	["VAULT KEEPER", "Open 5 different B3 caches", 5, "class_scroll", 3],
	["ISLAND ATLAS", "Visit all 51 sectors", 51, "star_crown", 1],
]
var world
var board := false
var goal := 0
var quests
var bag
var speaker
var ids: Array[int] = []
var selected := 0
var completed := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(480, 270)
	hide()

func open(book, inventory, npc = null) -> void:
	board = false
	quests = book
	bag = inventory
	speaker = npc
	completed = false
	if speaker:
		selected = 0
		ids.assign([BOOK.key_for(speaker)])
	else:
		_list_jobs()
		if ids.is_empty() and not quests.records.is_empty():
			completed = true
			_list_jobs()
	show()
	queue_redraw()

func _list_jobs() -> void:
	selected = 0
	ids.clear()
	for id: int in quests.records:
		if (quests.records[id] == BOOK.DONE) == completed:
			ids.append(id)
	ids.reverse()

func _close() -> void:
	hide()
	speaker = null
	closed.emit()

func handle_key(key: Key) -> void:
	if not visible:
		return
	if key in [KEY_Q, KEY_ESCAPE]:
		_close()
		return
	if not speaker and key == KEY_B and is_instance_valid(world):
		board = not board
		queue_redraw()
		return
	if board:
		if key in [KEY_W, KEY_UP]: goal = posmod(goal - 1, GOALS.size())
		if key in [KEY_S, KEY_DOWN]: goal = (goal + 1) % GOALS.size()
		if key in [KEY_ENTER, KEY_E, KEY_SPACE, KEY_KP_ENTER]:
			var entry: Array = GOALS[goal]
			if not world.milestones.has(goal) and _counts()[goal] >= entry[2]:
				world.milestones.append(goal)
				bag.add_item(entry[3], entry[4])
		queue_redraw()
		return
	if speaker:
		if key in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			match quests.mark(speaker, bag):
				"!": quests.accept(speaker)
				"?": quests.claim(speaker, bag)
			_close()
		return
	match key:
		KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D:
			completed = not completed
			_list_jobs()
		KEY_UP, KEY_W:
			selected = posmod(selected - 1, maxi(1, ids.size()))
		KEY_DOWN, KEY_S:
			selected = (selected + 1) % maxi(1, ids.size())
	queue_redraw()

func _text(x: int, y: int, value: String, tint: Color, px := 8) -> void:
	draw_string(FONT, Vector2(x, y), value.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)

func _rect(x: int, y: int, w: int, h: int, tint: Color) -> void:
	draw_rect(Rect2(x, y, w, h), tint)

func _draw() -> void:
	if quests == null:
		return
	_rect(0, 0, 480, 270, Color("#0c1723b0"))
	_rect(16, 13, 452, 250, Color("#10192399"))
	_rect(14, 10, 452, 250, INK)
	draw_rect(Rect2(16, 12, 448, 246), EDGE, false)
	_rect(18, 14, 444, 242, PANEL)
	for x in [16, 459]:
		for y in [12, 253]:
			_rect(x, y, 5, 5, GOLD)
			_rect(x + 1, y + 1, 3, 3, INK)
	_rect(26, 46, 428, 1, EDGE)
	_rect(26, 228, 428, 1, EDGE)

	if board:
		_draw_board()
		return
	if speaker:
		var state: String = quests.mark(speaker, bag)
		var heading := {"!":"Quest Offer", ".":"In Progress", "?":"Quest Ready", "":"Quest Complete"}
		var action := {"!":"E  Accept quest", ".":"E  Leave", "?":"E  Claim rewards", "":"E  Leave"}
		_text(29, 38, heading[state], GOLD, 16)
		_text(346, 35, "Moonveil Island", MUTED)
		_portrait()
		_text(30, 246, action[state], MINT)
		_text(382, 246, "Esc  Close", MUTED)
	else:
		_text(29, 38, "Quest Journal", GOLD, 16)
		_text(270, 35, "Active %02d" % (quests.records.size() - quests.records.values().count(BOOK.DONE)), MUTED if completed else GOLD)
		_text(355, 35, "Completed %02d" % quests.records.values().count(BOOK.DONE), GOLD if completed else MUTED)
		_rect(355 if completed else 270, 39, 71 if completed else 53, 2, GOLD)
		_text(30, 246, "W/S BROWSE    TAB LIST    B MILESTONES", MUTED)
		_text(368, 246, "Q/Esc  Close", MUTED)
		if ids.is_empty():
			_empty()
			return
		_rows()
	_rect(193, 53, 1, 169, EDGE)
	_details(ids[selected])

func _empty() -> void:
	ICON.draw_icon(self, Vector2(216, 64), GOLD, "relic", 3)
	var title := "No completed quests" if completed else "No active quests"
	_text(240 - title.length() * 6, 141, title, GOLD, 16)
	var hint := "Return to the villager with a green ? to claim your reward." if completed else "Find a villager with a gold ! and choose Quest when you talk."
	_text(240 - hint.length() * 3, 169, hint, PALE)

func _portrait() -> void:
	var shade: Color = FACE.HUES[speaker.role][0]
	_rect(29, 53, 155, 169, INK)
	_rect(31, 55, 151, 129, shade.darkened(0.25))
	for i in range(7):
		_rect(32 + i * 5, 95 - i * 5, 149 - i * 10, 88 + i * 5, shade)
	for p in [Vector2i(48, 96), Vector2i(62, 124), Vector2i(152, 72), Vector2i(160, 143)]:
		_rect(p.x, p.y, 5, 1, GOLD)
		_rect(p.x + 2, p.y - 2, 1, 5, GOLD)
	_rect(72, 170, 68, 6, shade.darkened(0.3))
	draw_set_transform(Vector2(106, 145), 0, Vector2(3, 3))
	FACE.draw_person(self, speaker.role, speaker.variant, false, 0)
	draw_set_transform(Vector2.ZERO)
	_text(106 - speaker.display_name.length() * 6, 203, speaker.display_name, GOLD, 16)
	_text(106 - speaker.role.length() * 3, 216, speaker.role, MUTED)

func _rows() -> void:
	var first := clampi(selected - 2, 0, maxi(0, ids.size() - ROWS))
	for row in range(mini(ROWS, ids.size())):
		var i := row + first
		var id := ids[i]
		var y := 54 + row * 28
		var ready: bool = quests.status(id, bag) == "?"
		_rect(28, y, 154, 26, GOLD if i == selected else INK)
		if i == selected:
			_rect(29, y + 1, 152, 24, Color("#405956"))
		_text(35, y + 11, BOOK.job(id).title, GOLD if i == selected else PALE)
		_text(35, y + 22, BOOK.location(id), MUTED)
		if ready:
			_text(164, y + 20, "?", MINT, 16)
	if ids.size() > ROWS:
		_rect(185, 54, 3, 166, INK)
		var h := 166 * ROWS / ids.size()
		_rect(185, 54 + first * (166 - h) / (ids.size() - ROWS), 3, h, GOLD)

func _details(id: int) -> void:
	var task := BOOK.job(id)
	var state: String = quests.status(id, bag)
	var count: int = quests.progress(id, bag)
	var ready: bool = count == task.need
	_text(205, 70, task.title, GOLD, 16)
	_text(205, 84, BOOK.giver(id) + "  /  " + BOOK.location(id), MUTED)
	var line := ""
	var y := 101
	for word in task.story.split(" "):
		if line.length() + word.length() + 1 > 40:
			_text(205, y, line, PALE)
			y += 11
			line = ""
		line = word if line.is_empty() else line + " " + word
	_text(205, y, line, PALE)

	_rect(203, 133, 249, 30, INK)
	_text(210, 146, BOOK.objective(task), PALE)
	_text(423, 146, "%d/%d" % [count, task.need], MINT if ready else GOLD)
	_rect(210, 153, 235, 4, PANEL)
	_rect(210, 153, 235 * count / task.need, 4, MINT if ready else GOLD)
	var hint := "Hunt after accepting this quest."
	if task.has("item"):
		hint = "Items are taken when you claim."
	match state:
		"": hint = "Complete. Rewards claimed."
		"?": hint = "Return to " + BOOK.giver(id) + " for rewards." if not speaker else "Ready to deliver." if task.has("item") else "Ready to claim."
		".":
			if not task.has("item"):
				hint = "In progress. Keep hunting."
	if state in ["!", "."]:
		if task.has("visit"):
			hint = "Speak to the guide after accepting."
		elif task.has("lost"):
			hint = "Walk to the well to pick it up."
	_text(205, 177, hint, MINT if ready else MUTED)
	_rect(205, 186, 246, 1, EDGE)
	_text(205, 199, "Rewards", MUTED)
	_text(205, 216, "%d XP   %d G" % [task.xp, task.gold], GOLD)
	var gift := ITEMS.item(task.reward)
	ICON.draw_icon(self, Vector2(310, 188), gift.color, gift.icon, 2)
	_text(348, 209, gift.name, gift.color)

func _counts() -> Array:
	return [world.visited.size(), world.discoveries.size(), quests.records.values().count(BOOK.DONE),
		world.visited.size(), world.claimed_treasures.size(), world.visited.size()]

func _draw_board() -> void:
	_text(29, 38, "Island milestones", GOLD, 16)
	_text(365, 35, "%d / 6 claimed" % world.milestones.size(), MINT)
	var counts := _counts()
	for i in GOALS.size():
		var entry: Array = GOALS[i]
		var y := 52 + i * 28
		var done: bool = world.milestones.has(i)
		var ready: bool = counts[i] >= entry[2]
		_rect(27, y, 426, 26, Color("#405956") if goal == i else INK)
		_text(34, y + 11, entry[0], GOLD if goal == i else PALE)
		_text(34, y + 22, entry[1], MUTED)
		_text(212, y + 16, "%d/%d" % [mini(counts[i], entry[2]), entry[2]], MINT if ready else MUTED)
		var gift := ITEMS.item(entry[3])
		ICON.draw_icon(self, Vector2(260, y + 5), gift.color, gift.icon)
		_text(281, y + 16, "%d %s" % [entry[4],gift.name], gift.color)
		_text(400, y + 16, "CLAIMED" if done else "READY" if ready else "-", MUTED if done else MINT)
	_text(29, 246, "W/S SELECT    E CLAIM    B JOURNAL    Q CLOSE", PALE)
