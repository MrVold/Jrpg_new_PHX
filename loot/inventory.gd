extends RefCounted

signal changed
signal healing_requested(amount: int)
const CATALOG := preload("res://loot/loot_catalog.gd")
const SLOTS := ["weapon", "armor", "accessory"]

var stacks: Dictionary = {}
var gold := 100
var equipped_weapon := ""
var equipped_armor := ""
var equipped_accessory := ""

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
	if not CATALOG.RECIPES.has(id):
		return false
	var recipe: Dictionary = CATALOG.RECIPES[id]
	for ingredient: String in recipe:
		if count(ingredient) < recipe[ingredient]:
			return false
	return true

func craft(id: String) -> bool:
	if not can_craft(id):
		return false
	var recipe: Dictionary = CATALOG.RECIPES[id]
	for ingredient: String in recipe:
		_adjust(ingredient, -int(recipe[ingredient]))
	_adjust(id, 1)
	changed.emit()
	return true

func equipped(slot: String) -> String:
	return get("equipped_" + slot) if slot in SLOTS else ""

func unequip(slot: String) -> bool:
	var id := equipped(slot)
	if id.is_empty():
		return false
	set("equipped_" + slot, "")
	_adjust(id, 1)
	changed.emit()
	return true

func activate(id: String) -> bool:
	if count(id) <= 0:
		return false
	var data := CATALOG.item(id)
	if data.get("type") == "consumable":
		remove_item(id)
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
	return int(CATALOG.item(equipped_accessory).get("speed", 0))
