extends RefCounted

const ITEMS := preload("res://loot/loot_catalog.gd")

# IDs are stored on disk. Append new classes without reordering these tables.
enum Id { DUELIST, GUARD, BULWARK, SLAYER, ARCHER, RANGER, CROSSBOWMAN }
const LABELS := ["LIGHT DUELIST", "MEDIUM GUARD", "HEAVY GUARD", "HEAVY SLAYER", "LIGHT ARCHER", "MEDIUM RANGER", "HEAVY CROSSBOWMAN"]
const WEAPONS := ["trail_blade", "trail_blade", "trail_blade", "iron_brand", "ash_bow", "twin_bow", "iron_crossbow"]
const SHIELDS := ["", "oak_shield", "tower_shield", "", "", "", ""]
const KINDS := ["sword", "sword", "sword", "greatsword", "bow", "repeater", "crossbow"]

static func valid_id(id) -> bool:
	return id is int and id >= 0 and id < LABELS.size()

static func allows(id: int, item_id: String) -> bool:
	var item := ITEMS.item(item_id)
	if item.has("class_id") and item.class_id != id:
		return false
	match item.get("slot", ""):
		"weapon": return KINDS[id] == item.get("kind", "sword")
		"shield": return id == Id.BULWARK or (id == Id.GUARD and item_id == "oak_shield")
	return true

static func compatible(id: int, weapon: String, shield: String, armor: String = "") -> bool:
	if not allows(id, armor):
		return false
	return (weapon != "" or KINDS[id] == "sword") and (shield != "" or SHIELDS[id] == "") and allows(id, weapon) and allows(id, shield)

static func infer(weapon: String, armor: String, shield: String) -> int:
	if not shield.is_empty():
		return Id.BULWARK if ITEMS.item(armor).get("hp", 0) >= 2 or shield != "oak_shield" else Id.GUARD
	return KINDS.find(ITEMS.item(weapon).get("kind", "sword"))
