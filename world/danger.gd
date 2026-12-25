extends RefCounted

const ISLAND := preload("res://world/island_catalog.gd")

# Each cardinal crossing away from Moonveil raises the local band.
static func base_level(zone: Vector2i) -> int:
	var steps := (zone - ISLAND.START).abs()
	return 1 + 3 * (steps.x + steps.y)

static func level_for(zone: Vector2i, species: int, index: int, floor_number := 0, mountain := false, bonus := false) -> int:
	var base := base_level(zone) + floor_number * 2 + (3 if mountain else 0) + (2 if bonus else 0)
	var variation := posmod(index + ISLAND.location_id(zone), 3) - 1
	if species >= 11:
		return mini(36, base + 9 + posmod(index, 3))
	if species >= 8:
		return mini(36, base + 5 + species - 8)
	return clampi(base + variation, 1, 36)

