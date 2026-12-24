extends RefCounted

signal changed
signal scroll_requested
const CLASSES := preload("res://player/classes.gd")
var class_id := 0
signal tonic_requested(kind: String)
signal healing_requested(amount: int)
const CATALOG := preload("res://loot/loot_catalog.gd")
const SLOTS := ["weapon", "armor", "accessory", "shield"]

var stacks: Dictionary = {}
var gold := 100
var pin := ""
var equipped_weapon := ""
var equipped_armor := ""
var equipped_accessory := ""
var equipped_shield := ""

# Mutate stacks privately so observers see one completed transaction.
func _adjust(id: String, delta: int) -> void:
	var total := count(id) + delta
	if total == 0:
		stacks.erase(id)
	else:
		stacks[id] = total

func add_item(id: String, quantity: int = 1) -> void:
	if not CATALOG.has_item(id) or quantity <= 0:
		return
	_adjust(id, quantity)
	changed.emit()

func count(id: String) -> int:
	return int(stacks.get(id, 0))

func remove_item(id: String, quantity: int = 1) -> bool:
	if quantity <= 0 or count(id) < quantity:
		return false
	_adjust(id, -quantity)
	changed.emit()
	return true

func buy(id: String) -> bool:
	if not CATALOG.SHOP.has(id) or gold < CATALOG.SHOP[id]:
		return false
	gold -= int(CATALOG.SHOP[id])
	_adjust(id, 1)
	changed.emit()
	return true

func sell(id: String) -> bool:
	if count(id) == 0 or not CATALOG.SELL_PRICES.has(id):
		return false
	_adjust(id, -1)
	gold += int(CATALOG.SELL_PRICES[id])
	changed.emit()
	return true

func can_craft(id: String) -> bool:
	var recipe := CATALOG.recipe(id)
	if recipe.is_empty():
		return false
	for ingredient: String in recipe:
		if count(ingredient) < recipe[ingredient]:
			return false
	return true

func craft(id: String) -> bool:
	if not can_craft(id):
		return false
	var recipe := CATALOG.recipe(id)
	for ingredient: String in recipe:
		_adjust(ingredient, -int(recipe[ingredient]))
	_adjust(id, 1)
	if pin == id:
		pin = ""
	changed.emit()
	return true

func equipped(slot: String) -> String:
	return get("equipped_" + slot) if slot in SLOTS else ""

func unequip(slot: String) -> bool:
	var id := equipped(slot)
	if id.is_empty() or (slot == "weapon" and CATALOG.two_handed(id)) or slot == "shield":
		return false
	set("equipped_" + slot, "")
	_adjust(id, 1)
	changed.emit()
	return true

func activate(id: String) -> bool:
	if count(id) <= 0:
		return false
	var data := CATALOG.item(id)
	if id == "class_scroll":
		scroll_requested.emit()
		return true
	if not CLASSES.allows(class_id, id):
		return false
	if data.get("type") == "consumable":
		remove_item(id)
		if data.has("buff"):
			tonic_requested.emit(data.buff)
		else:
			healing_requested.emit(int(data.heal))
		return true
	if data.get("type") != "equipment":
		return false
	var previous := equipped(data.slot)
	if previous == id:
		return false
	_adjust(id, -1)
	if not previous.is_empty():
		_adjust(previous, 1)
	set("equipped_" + str(data.slot), id)
	changed.emit()
	return true

func attack_bonus() -> int:
	return int(CATALOG.item(equipped_weapon).get("bonus", 0))

func health_bonus() -> int:
	return int(CATALOG.item(equipped_armor).get("hp", 0))

func speed_bonus() -> int:
	var total := 0
	for id in [equipped_accessory, equipped_weapon, equipped_armor]:
		total += int(CATALOG.item(id).get("speed", 0))
	return total

func class_label() -> String:
	return CLASSES.LABELS[class_id]

func preview_class(id: String) -> String:
	if CLASSES.allows(class_id, id):
		return class_label()
	if CATALOG.item(id).has("class_id"):
		return CLASSES.LABELS[CATALOG.item(id).class_id]
	return CLASSES.LABELS[CLASSES.infer(id, "", "")] if CATALOG.two_handed(id) else "GUARD" if CATALOG.item(id).slot == "shield" else "SWORD CLASS"

# Return old gear and fit compatible items in one transaction. Supply a
# starter when the player owns no matching item of equal or better quality.
func _fit(previous: String, starter: String, stat: String) -> String:
	if previous:
		_adjust(previous, 1)
	if starter.is_empty():
		return ""
	var best := ""
	var score := int(CATALOG.item(starter)[stat]) - 1
	for id in stacks:
		var data := CATALOG.item(id)
		if data.has(stat) and CLASSES.allows(class_id, id) and int(data[stat]) > score:
			score = data[stat]
			best = id
	if best.is_empty():
		return starter
	_adjust(best, -1)
	return best

func adopt_class(id: int, use_scroll: bool) -> bool:
	if not CLASSES.valid_id(id):
		return false
	if use_scroll:
		if id == class_id or count("class_scroll") < 1:
			return false
		_adjust("class_scroll", -1)
	class_id = id
	if not CLASSES.allows(class_id, equipped_armor):
		_adjust(equipped_armor, 1)
		equipped_armor = ""
	equipped_weapon = _fit(equipped_weapon, CLASSES.WEAPONS[id], "bonus")
	equipped_shield = _fit(equipped_shield, CLASSES.SHIELDS[id], "guard")
	changed.emit()
	return true
