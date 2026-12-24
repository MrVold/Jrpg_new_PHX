extends Control

const CATALOG := preload("res://loot/loot_catalog.gd")
const ICON := preload("res://loot/item_icon.gd")
const HERO := preload("res://player/loadout_art.gd")
const FONT: Font = preload("res://art/pixel.fnt")
const INK := Color("#172536")
const PANEL := Color("#23394a")
const GOLD := Color("#f0c77e")
const PALE := Color("#f5eed8")
const EDGE := Color("#537278")
const MUTED := Color("#acc8c4")
const READY := Color("#91e2ba")
const MISSING := Color("#ff9d90")
const VISIBLE_ROWS := 7
const SLOT_ICONS := {"weapon": "blade", "armor": "armor", "accessory": "pin", "shield": "shield"}
const STAT_KEYS := {"weapon": "bonus", "armor": "hp", "accessory": "speed", "shield": "guard"}
const STAT_NAMES := {"weapon": "ATK", "armor": "HP", "accessory": "SPD", "shield": "GUARD"}
const TRAITS := {
	"bow": "QUICK ARROWS", "crossbow": "PIERCING BOLTS",
	"repeater": "TWO SHOTS PER ATTACK", "greatsword": "HEAVY SWEEP",
	"shield": "HOLD B / CTRL TO BLOCK", "sword": "ONE HANDED SWORD",
	"armor": "INCREASES MAX HP", "accessory": "INCREASES MOVE SPEED"
}
const TITLES := {"bag": "INVENTORY", "gear": "INVENTORY", "buy": "TRADING POST", "sell": "TRADING POST", "craft": "WORKSHOP"}
const ACTIONS := {"bag": "USE / EQUIP", "gear": "REMOVE", "buy": "BUY", "sell": "SELL", "craft": "CRAFT"}

var inventory
var mode := "bag"
var selected := 0
var ids: Array[String] = []
var feedback := ""
var feedback_ok := true

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0

func set_inventory(value) -> void:
	if inventory != null and inventory.changed.is_connected(_refresh):
		inventory.changed.disconnect(_refresh)
	inventory = value
	if inventory != null:
		inventory.changed.connect(_refresh)
	_refresh()

func set_mode(next: String) -> void:
	if not TITLES.has(next):
		return
	mode = next
	feedback = ""
	selected = 0
	_refresh()

func _refresh() -> void:
	ids.clear()
	if inventory != null:
		match mode:
			"buy": ids.assign(CATALOG.SHOP.keys())
			"craft":
				# Keep starter recipes first. Show the class set before advanced gear.
				for id: String in CATALOG.RECIPES:
					if inventory.CLASSES.allows(inventory.class_id, id):
						ids.append(id)
				var index := ids.find("wind_pin") + 1
				for id: String in CATALOG.CLASS_DROPS[inventory.class_id]:
					ids.insert(index, id)
					index += 1
			"gear":
				for slot: String in inventory.SLOTS:
					ids.append(inventory.equipped(slot))
			_:
				ids.assign(inventory.stacks.keys())
				ids.sort()
	selected = clampi(selected, 0, maxi(0, ids.size() - 1))
	queue_redraw()

func handle_key(key: Key) -> void:
	match key:
		KEY_P:
			if mode == "craft" and not ids.is_empty():
				inventory.pin = "" if inventory.pin == ids[selected] else ids[selected]
				feedback_ok = true
				feedback = "RECIPE UNPINNED" if inventory.pin == "" else "RECIPE PINNED IN BAG"
				inventory.changed.emit()
			elif mode in ["bag", "sell"] and inventory.pin != "":
				inventory.pin = ""
				inventory.changed.emit()
		KEY_UP, KEY_W:
			selected = maxi(0, selected - 1)
			feedback = ""
		KEY_DOWN, KEY_S:
			selected = mini(maxi(0, ids.size() - 1), selected + 1)
			feedback = ""
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D, KEY_TAB:
			if mode in ["bag", "gear"]:
				set_mode("gear" if mode == "bag" else "bag")
			elif mode in ["buy", "sell"]:
				set_mode("sell" if mode == "buy" else "buy")
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if inventory != null and not ids.is_empty():
				_act(ids[selected])
	queue_redraw()

func _act(id: String) -> void:
	var data := CATALOG.item(id)
	var label := str(data.get("name", "")).to_upper()
	match mode:
		"buy":
			feedback_ok = inventory.buy(id)
			feedback = "BOUGHT " + label if feedback_ok else "NOT ENOUGH GOLD"
		"sell":
			if inventory.pin != "" and inventory.count(id) <= CATALOG.recipe(inventory.pin).get(id, 0):
				feedback_ok = false
				feedback = "NEEDED FOR PINNED RECIPE / P UNPIN TO SELL"
				return
			feedback_ok = inventory.sell(id)
			feedback = "SOLD " + label if feedback_ok else "CANNOT SELL THIS ITEM"
		"craft":
			feedback_ok = inventory.craft(id)
			if feedback_ok:
				feedback = "CRAFTED " + label + " / EQUIP FROM BAG"
			else:
				var recipe: Dictionary = CATALOG.recipe(id)
				for mat: String in recipe:
					if inventory.count(mat) < recipe[mat]:
						feedback = "FIND " + str(CATALOG.item(mat).name).to_upper() + " / " + CATALOG.SOURCES[mat]
						break
		"gear":
			feedback_ok = inventory.unequip(inventory.SLOTS[selected])
			feedback = "REMOVED " + label if feedback_ok else "THIS SLOT IS EMPTY" if id == "" else "CLASS GEAR / SWAP FROM BAG"
		"bag":
			feedback_ok = inventory.activate(id)
			if data.get("type") == "equipment":
				feedback = "EQUIPPED " + label if feedback_ok else "ALREADY EQUIPPED" if inventory.CLASSES.allows(inventory.class_id, id) else "REQUIRES A DIFFERENT CLASS"
			elif id == "class_scroll":
				feedback = ""
			elif data.get("type") == "consumable":
				feedback = "USED " + label
			else:
				feedback = "CRAFT AT THE WORKSHOP OR SELL TO A MERCHANT"

func _text(x: int, y: int, value: String, tint: Color, size: int = 8) -> void:
	draw_string(FONT, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint)

func _right(x: int, y: int, value: String, tint: Color) -> void:
	_text(x - value.length() * 6, y, value, tint)

func _box(x: int, y: int, w: int, h: int, tint: Color) -> void:
	draw_rect(Rect2(x, y, w, h), tint)

func _draw() -> void:
	if inventory == null:
		return
	_box(0, 0, 480, 270, Color("#0c1723b0"))
	_box(16, 13, 452, 250, Color("#10192399"))
	_box(14, 10, 452, 250, INK)
	draw_rect(Rect2(16, 12, 448, 246), EDGE, false)
	_box(18, 14, 444, 242, PANEL)
	for x: int in [16, 459]:
		for y: int in [12, 253]:
			_box(x, y, 5, 5, GOLD)
			_box(x + 1, y + 1, 3, 3, INK)
	_text(29, 38, TITLES[mode], GOLD, 16)
	_box(26, 46, 428, 1, EDGE)
	# Coin and current balance
	var balance := str(inventory.gold) + " G"
	var coin_x := 435 - 6 * balance.length()
	_box(coin_x, 28, 10, 6, GOLD)
	_box(coin_x + 2, 26, 6, 10, GOLD)
	_box(coin_x + 2, 28, 6, 6, Color("#be7f40"))
	_box(coin_x + 4, 28, 2, 5, Color("#fff1b7"))
	_right(451, 35, balance, GOLD)
	_list()
	_detail()
	if not feedback.is_empty():
		_text(29, 229, feedback, READY if feedback_ok else MISSING)
	elif mode == "craft":
		var chosen := ids[selected]
		if CATALOG.CLASS_RECIPES.has(chosen):
			var source: String = CATALOG.item(chosen).description
			_text(29, 229, "B3 DROP / " + source.to_upper() + "   ENTER FOR MATERIAL HINT", MUTED)
		else:
			_text(29, 229, "PRESS ENTER ON AN INCOMPLETE RECIPE FOR A MATERIAL HINT.", MUTED)
	elif mode in ["bag", "sell"] and inventory.pin != "":
		var plan := CATALOG.recipe(inventory.pin)
		var line: String = "P " + CATALOG.item(inventory.pin).name.to_upper() + " / "
		for mat in plan:
			if inventory.count(mat) < plan[mat]:
				line += "%d %s  " % [plan[mat] - inventory.count(mat), CATALOG.item(mat).name.to_upper()]
		_text(29, 229, line + ("READY" if inventory.can_craft(inventory.pin) else ""), GOLD)
	elif mode in ["buy", "sell"]:
		_text(29, 229, "PRICES ARE FOR ONE ITEM. EQUIPPED GEAR STAYS WITH YOU.", MUTED)
	else:
		_text(29, 229, "GEAR BONUSES" if mode == "gear" else inventory.class_label().to_upper(), GOLD)
		var guard := _value(inventory.equipped_shield, "shield")
		_right(451, 229, "ATK +%d   HP +%d   SPD %+d   GUARD %d" % [inventory.attack_bonus(), inventory.health_bonus(), inventory.speed_bonus(), guard], READY)
	_box(26, 235, 428, 1, EDGE)
	_text(29, 249, "W/S SELECT", PALE)
	if mode == "craft":
		_text(108, 249, "P UNPIN" if inventory.pin == ids[selected] else "P PIN", READY)
	else:
		_text(108, 249, "A/D TABS", PALE)
	var action: String = ACTIONS[mode]
	if mode == "bag" and not ids.is_empty():
		action = {"equipment": "EQUIP", "consumable": "USE", "scroll": "USE"}.get(CATALOG.item(ids[selected]).get("type", ""), "")
	if mode == "gear" and ids[selected].is_empty():
		action = ""
	if not action.is_empty():
		_text(184, 249, "ENTER " + action, GOLD)
	_right(451, 249, "ESC CLOSE", PALE)

func _list() -> void:
	if mode == "craft":
		_text(31, 66, inventory.class_label(), GOLD)
	else:
		var tabs := ["bag", "gear"] if mode in ["bag", "gear"] else ["buy", "sell"]
		for i in range(2):
			var active: bool = mode == tabs[i]
			var x := 27 + i * 57
			_box(x, 53, 54, 17, EDGE if active else INK)
			_text(x + 14, 65, str(tabs[i]).to_upper(), PALE if active else MUTED)
			if active:
				_box(x, 69, 54, 1, GOLD)
	if mode == "gear":
		_right(224, 66, "EQUIPPED", READY)
		_slots()
		return
	_right(224, 66, "%d / %d" % [selected + 1 if not ids.is_empty() else 0, ids.size()], MUTED)
	var first := clampi(selected - 3, 0, maxi(0, ids.size() - VISIBLE_ROWS))
	for row in range(VISIBLE_ROWS):
		var index := first + row
		var y := 75 + row * 20
		_box(27, y, 201, 19, Color("#3d6261") if index == selected and index < ids.size() else INK)
		if index >= ids.size():
			continue
		if index == selected:
			_box(27, y, 3, 19, GOLD)
		var id := ids[index]
		var data := CATALOG.item(id)
		ICON.draw_icon(self, Vector2(33, y + 1), data.color, data.icon)
		_text(53, y + 13, str(data.name).to_upper(), PALE)
		var value := ""
		var tint := GOLD
		match mode:
			"buy": value = "%d G" % CATALOG.SHOP[id]
			"sell": value = "%d G" % CATALOG.SELL_PRICES[id]
			"craft":
				var available: bool = inventory.can_craft(id)
				value = "READY" if available else "NEED"
				tint = READY if available else MUTED
			_: value = str(inventory.count(id))
		_right(222, y + 13, value, tint)
	if ids.size() > VISIBLE_ROWS:
		_box(230, 75, 2, 139, INK)
		var h := int(139.0 * VISIBLE_ROWS / ids.size())
		_box(230, 75 + int(float(first) * (139 - h) / (ids.size() - VISIBLE_ROWS)), 2, h, GOLD)

func _value(id: String, slot: String) -> int:
	return int(CATALOG.item(id).get(STAT_KEYS[slot], 0))

func _trait(id: String) -> String:
	var item := CATALOG.item(id)
	return TRAITS.get(item.get("kind", "sword" if item.slot == "weapon" else item.slot), "")

func _slots() -> void:
	for index in range(ids.size()):
		var y := 75 + index * 35
		var slot: String = inventory.SLOTS[index]
		var id := ids[index]
		var data := CATALOG.item(id)
		var active := selected == index
		var tint: Color = data.get("color", EDGE)
		_box(27, y, 201, 33, Color("#365858") if active else INK)
		if active:
			_box(27, y, 3, 33, GOLD)
		_box(34, y + 4, 25, 25, tint)
		_box(35, y + 5, 23, 23, PANEL)
		ICON.draw_icon(self, Vector2(38, y + 8), tint, data.get("icon", SLOT_ICONS[slot]))
		_text(66, y + 13, slot.to_upper(), GOLD if active else MUTED)
		_text(66, y + 26, str(data.get("name", "Empty")).to_upper(), MUTED if id.is_empty() else PALE)
		if not id.is_empty():
			_right(221, y + 13, "%s +%d" % [STAT_NAMES[slot], _value(id, slot)], READY)

func _detail() -> void:
	_box(237, 53, 216, 161, INK)
	if ids.is_empty():
		_text(249, 80, "YOUR BAG IS EMPTY", MUTED)
		return
	var id := ids[selected]
	if mode == "gear":
		_worn(id)
		return
	var data := CATALOG.item(id)
	_text(248, 71, str(data.name).to_upper(), PALE)
	_text(248, 86, str(data.rarity).to_upper(), data.color)
	if data.get("type") == "equipment":
		_text(248, 106, "TWO HANDED" if CATALOG.two_handed(id) else str(data.slot).to_upper(), MUTED)
		var effect := "%s +%d" % [STAT_NAMES[data.slot], _value(id, data.slot)]
		if data.has("class_id") and data.speed:
			effect += "  SPD %+d" % data.speed
		_text(248, 119, effect, READY)
		_preview(id)
	else:
		ICON.draw_icon(self, Vector2(381, 63), data.color, data.icon, 3)
		_text(248, 106, "CLASS CHANGE" if id == "class_scroll" else "CONSUMABLE" if data.get("type") == "consumable" else "MATERIAL", MUTED)
		if id == "class_scroll":
			_text(248, 119, "USE FROM BAG", READY)
		elif data.get("type") == "consumable":
			_text(248, 119, "RESTORE %d HP" % data.heal if data.has("heal") else "POTION", READY)
		elif mode == "bag":
			_text(248, 119, "IN BAG  %d" % inventory.count(id), READY)
		else:
			_text(248, 119, "FOR CRAFTING" if id != "astral_relic" else "TREASURE", READY)
	_box(248, 137, 194, 1, EDGE)
	if mode == "craft":
		_text(248, 147, "MATERIALS", GOLD)
		_right(442, 147, "HAVE / NEED", MUTED)
		var y := 166
		var recipe: Dictionary = CATALOG.recipe(id)
		for mat: String in recipe:
			var item := CATALOG.item(mat)
			var have: int = inventory.count(mat)
			ICON.draw_icon(self, Vector2(246, y - 11), item.color, item.icon)
			_text(267, y, str(item.name).to_upper(), PALE)
			_right(442, y, "%d / %d" % [have, recipe[mat]], READY if have >= recipe[mat] else MISSING)
			y += 18
	elif data.get("type") == "equipment" and mode in ["bag", "buy"]:
		_compare(id, data.slot)
	else:
		var line := ""
		var y := 151
		for word in str(data.description).to_upper().split(" "):
			if (line + " " + word).length() > 31:
				_text(248, y, line, PALE)
				y += 12
				line = ""
			line = (line + " " + word).strip_edges()
		_text(248, y, line, PALE)
		if mode in ["buy", "sell"]:
			_text(248, 201, "OWNED  %d" % inventory.count(id), MUTED)
			var price: int = CATALOG.SHOP[id] if mode == "buy" else CATALOG.SELL_PRICES[id]
			_right(442, 201, "%s  %d G" % [mode.to_upper(), price], MISSING if mode == "buy" and price > inventory.gold else GOLD)
		else:
			_text(248, 201, "SELL VALUE  %d G" % CATALOG.SELL_PRICES[id], GOLD)

func _worn(id: String) -> void:
	var slot: String = inventory.SLOTS[selected]
	var data := CATALOG.item(id)
	_text(248, 72, "CURRENT CLASS", GOLD)
	_text(248, 88, inventory.class_label().to_upper(), PALE)
	var has_shield: bool = not inventory.equipped_shield.is_empty()
	_text(248, 108, "B / CTRL BLOCK" if has_shield else "NO SHIELD", READY if has_shield else MUTED)
	_preview("")
	_box(248, 137, 194, 1, EDGE)
	_text(248, 151, slot.to_upper(), GOLD)
	if id.is_empty():
		_text(248, 170, "EMPTY SLOT", MUTED)
		_text(248, 201, "EQUIP FROM THE BAG TAB.", PALE)
		return
	_right(442, 151, str(data.rarity).to_upper(), data.color)
	_text(248, 170, str(data.name).to_upper(), PALE)
	_text(248, 184, _trait(id), MUTED)
	if data.has("class_id") and data.speed:
		_right(442, 184, "SPD %+d" % data.speed, READY if data.speed > 0 else MISSING)
	if slot == "shield" or CATALOG.two_handed(id):
		_text(248, 201, "CLASS GEAR / SWAP FROM BAG", GOLD)
		return
	_text(248, 201, "REMOVE", MUTED)
	_right(442, 201, "%s -%d" % [STAT_NAMES[slot], _value(id, slot)], MISSING)

func _conflict(id: String) -> String:
	if CATALOG.two_handed(id) and not inventory.equipped_shield.is_empty():
		return "shield"
	if CATALOG.item(id).get("slot") == "shield" and CATALOG.two_handed(inventory.equipped_weapon):
		return "weapon"
	return ""

func _compare(id: String, slot: String) -> void:
	var current: String = inventory.equipped(slot)
	var delta := _value(id, slot) - _value(current, slot)
	_text(248, 149, "WORN", MUTED)
	_text(281, 149, str(CATALOG.item(current).get("name", "Empty")).to_upper(), PALE)
	_right(442, 149, "%s %+d" % [STAT_NAMES[slot], delta], READY if delta > 0 else MISSING if delta < 0 else MUTED)
	_text(248, 165, "CLASS", MUTED)
	_text(287, 165, inventory.preview_class(id).to_upper(), READY)
	var other := _conflict(id)
	if not inventory.CLASSES.allows(inventory.class_id, id):
		_text(248, 181, "OTHER CLASS / USE CLASS SCROLL", MISSING)
	elif slot != "accessory" and _value(id, "accessory") != _value(current, "accessory"):
		var delta_speed := _value(id, "accessory") - _value(current, "accessory")
		_text(248, 181, _trait(id), MUTED)
		_right(442, 181, "SPD %+d" % delta_speed, READY if delta_speed > 0 else MISSING)
	elif not other.is_empty():
		_text(248, 181, "RETURNS " + other.to_upper() + " TO BAG", MISSING)
		_right(442, 181, "%s -%d" % [STAT_NAMES[other], _value(inventory.equipped(other), other)], MISSING)
	elif id == current:
		_text(248, 181, "ALREADY EQUIPPED", GOLD)
	else:
		_text(248, 181, _trait(id), MUTED)
	if mode == "buy":
		_text(248, 201, "OWNED  %d" % inventory.count(id), MUTED)
		var price: int = CATALOG.SHOP[id]
		_right(442, 201, "BUY  %d G" % price, MISSING if price > inventory.gold else GOLD)
	else:
		_text(248, 201, "EQUIP PREVIEW", GOLD)

func _preview(id: String) -> void:
	var outfit := {}
	var data := CATALOG.item(id)
	var removed := _conflict(id)
	for slot: String in inventory.SLOTS:
		outfit[slot] = {} if removed == slot else data if data.get("slot") == slot else CATALOG.item(inventory.equipped(slot))
	var ranged: bool = outfit.weapon.get("kind") in ["bow", "crossbow", "repeater"]
	HERO.draw_hero(self, Vector2.RIGHT if ranged else Vector2.DOWN, 0, 0, false, false,
		outfit.weapon, outfit.armor, outfit.accessory, Vector2(391 if ranged else 403, 106), 2, outfit.shield)
