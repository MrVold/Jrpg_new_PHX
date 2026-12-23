extends RefCounted

signal changed
signal tonic_requested(kind: String)
signal healing_requested(amount: int)
const CATALOG := preload("res://loot/loot_catalog.gd")
const SLOTS := ["weapon", "armor", "accessory", "shield"]

var stacks: Dictionary = {}
var gold := 100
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
	# A two-handed weapon and a shield share the off hand. Return the conflict
	# before emitting changed so the UI and save system see a single swap.
	if CATALOG.two_handed(id) and equipped_shield:
		_adjust(equipped_shield, 1)
		equipped_shield = ""
	elif data.slot == "shield" and CATALOG.two_handed(equipped_weapon):
		_adjust(equipped_weapon, 1)
		equipped_weapon = ""
	set("equipped_" + str(data.slot), id)
	changed.emit()
	return true

func attack_bonus() -> int:
	return int(CATALOG.item(equipped_weapon).get("bonus", 0))

func health_bonus() -> int:
	return int(CATALOG.item(equipped_armor).get("hp", 0))

func speed_bonus() -> int:
	return int(CATALOG.item(equipped_accessory).get("speed", 0))

func class_label() -> String:
	return preview_class("")

func preview_class(id: String) -> String:
	var candidate := CATALOG.item(id)
	var slot: String = candidate.get("slot", "")
	var weapon := id if slot == "weapon" else equipped_weapon
	var armor := id if slot == "armor" else equipped_armor
	var shield := id if slot == "shield" else equipped_shield
	if slot == "shield" and CATALOG.two_handed(weapon):
		weapon = ""
	match CATALOG.item(weapon).get("kind", "sword"):
		"bow": return "LIGHT ARCHER"
		"repeater": return "MEDIUM RANGER"
		"crossbow": return "HEAVY CROSSBOWMAN"
		"greatsword": return "HEAVY SLAYER"
	if shield.is_empty():
		return "LIGHT DUELIST"
	if CATALOG.item(armor).get("hp", 0) >= 2 or CATALOG.item(shield).guard >= 5:
		return "HEAVY GUARD"
	return "MEDIUM GUARD"
