extends RefCounted

const ITEMS := {
	"class_scroll": {"name": "Class Scroll", "rarity": "Epic", "color": Color("#ffc36f"), "icon": "scroll", "description": "Use to change class. Each class keeps its own level and skills.", "type": "scroll"},
	"moss_shard": {"name": "Moss Shard", "rarity": "Common", "color": Color("#a5c987"), "icon": "shard", "description": "A shard covered in soft moss."},
	"slime_gel": {"name": "Slime Gel", "rarity": "Common", "color": Color("#cb92e1"), "icon": "gel", "description": "A springy drop of enchanted gel."},
	"briar_seed": {"name": "Briar Seed", "rarity": "Uncommon", "color": Color("#70d6a0"), "icon": "seed", "description": "A seed from a wandering prowler."},
	"wisp_essence": {"name": "Wisp Essence", "rarity": "Rare", "color": Color("#77dbe2"), "icon": "crystal", "description": "A glimmer held inside a crystal."},
	"warden_core": {"name": "Warden Core", "rarity": "Epic", "color": Color("#dc9af1"), "icon": "core", "description": "The ancient heart of a stone guardian."},
	"astral_relic": {"name": "Astral Relic", "rarity": "Legendary", "color": Color("#ffd079"), "icon": "relic", "description": "A relic from a forgotten depth."},
	"moth_dust": {"name": "Moon Dust", "rarity": "Uncommon", "color": Color("#a7c7f5"), "icon": "shard", "description": "Powder from a moon moth's wings."},
	"thorn_pollen": {"name": "Thorn Pollen", "rarity": "Rare", "color": Color("#d7a2c6"), "icon": "seed", "description": "A brilliant seed from a thorn bloom."},
	"deep_sigil": {"name": "Deep Sigil", "rarity": "Epic", "color": Color("#a8a2f1"), "icon": "core", "description": "A rune recovered from the depths."},
	"tide_pearl": {"name": "Tide Pearl", "rarity": "Uncommon", "color": Color("#9bc9bb"), "icon": "gel", "description": "A pearl found beneath a pincer shell."},
	"echo_fragment": {"name": "Echo Fragment", "rarity": "Rare", "color": Color("#a49add"), "icon": "crystal", "description": "A fragment that hums with a distant echo."},
}
const EQUIPMENT := {
	"petal_rapier": {"name": "Petal Rapier", "rarity": "Rare", "color": Color("#f8abcb"), "icon": "blade", "description": "Swift weapon from Sunbreaker.", "type": "equipment", "slot": "weapon", "class_id": 0, "speed": 14, "kind": "sword", "bonus": 3},
	"petal_coat": {"name": "Petal Coat", "rarity": "Epic", "color": Color("#f799bf"), "icon": "armor", "description": "Armor from Abyss Sentinel.", "type": "equipment", "slot": "armor", "class_id": 0, "speed": 18, "hp": 2},
	"dusk_saber": {"name": "Dusk Saber", "rarity": "Legendary", "color": Color("#d484a4"), "icon": "blade", "description": "Heavy weapon from Storm Oracle.", "type": "equipment", "slot": "weapon", "class_id": 0, "speed": -12, "kind": "sword", "bonus": 5},
	"river_saber": {"name": "River Saber", "rarity": "Rare", "color": Color("#8bddd5"), "icon": "blade", "description": "Swift weapon from Sunbreaker.", "type": "equipment", "slot": "weapon", "class_id": 1, "speed": 14, "kind": "sword", "bonus": 3},
	"river_mail": {"name": "River Mail", "rarity": "Epic", "color": Color("#71d5cc"), "icon": "armor", "description": "Armor from Abyss Sentinel.", "type": "equipment", "slot": "armor", "class_id": 1, "speed": 10, "hp": 3},
	"crest_blade": {"name": "Crest Blade", "rarity": "Legendary", "color": Color("#61b7af"), "icon": "blade", "description": "Heavy weapon from Storm Oracle.", "type": "equipment", "slot": "weapon", "class_id": 1, "speed": -12, "kind": "sword", "bonus": 5},
	"bastion_edge": {"name": "Bastion Edge", "rarity": "Rare", "color": Color("#aabad3"), "icon": "blade", "description": "Swift weapon from Sunbreaker.", "type": "equipment", "slot": "weapon", "class_id": 2, "speed": 14, "kind": "sword", "bonus": 4},
	"bastion_plate": {"name": "Bastion Plate", "rarity": "Epic", "color": Color("#97abc9"), "icon": "armor", "description": "Armor from Abyss Sentinel.", "type": "equipment", "slot": "armor", "class_id": 2, "speed": -8, "hp": 5},
	"crag_blade": {"name": "Crag Blade", "rarity": "Legendary", "color": Color("#8293ad"), "icon": "blade", "description": "Heavy weapon from Storm Oracle.", "type": "equipment", "slot": "weapon", "class_id": 2, "speed": -12, "kind": "sword", "bonus": 6},
	"gale_brand": {"name": "Gale Brand", "rarity": "Rare", "color": Color("#ffae89"), "icon": "greatsword", "description": "Swift weapon from Sunbreaker.", "type": "equipment", "slot": "weapon", "class_id": 3, "speed": 14, "kind": "greatsword", "bonus": 6},
	"wolf_plate": {"name": "Wolf Plate", "rarity": "Epic", "color": Color("#ff9c6f"), "icon": "armor", "description": "Armor from Abyss Sentinel.", "type": "equipment", "slot": "armor", "class_id": 3, "speed": 0, "hp": 4},
	"rift_cleaver": {"name": "Rift Cleaver", "rarity": "Legendary", "color": Color("#db865f"), "icon": "greatsword", "description": "Heavy weapon from Storm Oracle.", "type": "equipment", "slot": "weapon", "class_id": 3, "speed": -12, "kind": "greatsword", "bonus": 8},
	"lark_bow": {"name": "Lark Bow", "rarity": "Rare", "color": Color("#aee491"), "icon": "bow", "description": "Swift weapon from Sunbreaker.", "type": "equipment", "slot": "weapon", "class_id": 4, "speed": 14, "kind": "bow", "bonus": 3},
	"lark_mantle": {"name": "Lark Mantle", "rarity": "Epic", "color": Color("#9cde79"), "icon": "armor", "description": "Armor from Abyss Sentinel.", "type": "equipment", "slot": "armor", "class_id": 4, "speed": 16, "hp": 2},
	"thorn_bow": {"name": "Thorn Bow", "rarity": "Legendary", "color": Color("#86bf68"), "icon": "bow", "description": "Heavy weapon from Storm Oracle.", "type": "equipment", "slot": "weapon", "class_id": 4, "speed": -12, "kind": "bow", "bonus": 5},
	"swift_twins": {"name": "Swift Twins", "rarity": "Rare", "color": Color("#8fcfdd"), "icon": "crossbow", "description": "Swift weapon from Sunbreaker.", "type": "equipment", "slot": "weapon", "class_id": 5, "speed": 14, "kind": "repeater", "bonus": 1},
	"scout_mail": {"name": "Scout Mail", "rarity": "Epic", "color": Color("#77c5d5"), "icon": "armor", "description": "Armor from Abyss Sentinel.", "type": "equipment", "slot": "armor", "class_id": 5, "speed": 8, "hp": 3},
	"iron_twins": {"name": "Iron Twins", "rarity": "Legendary", "color": Color("#66a9b7"), "icon": "crossbow", "description": "Heavy weapon from Storm Oracle.", "type": "equipment", "slot": "weapon", "class_id": 5, "speed": -12, "kind": "repeater", "bonus": 3},
	"mist_arbalest": {"name": "Mist Arbalest", "rarity": "Rare", "color": Color("#d4aff0"), "icon": "crossbow", "description": "Swift weapon from Sunbreaker.", "type": "equipment", "slot": "weapon", "class_id": 6, "speed": 14, "kind": "crossbow", "bonus": 6},
	"siege_plate": {"name": "Siege Plate", "rarity": "Epic", "color": Color("#cb9ded"), "icon": "armor", "description": "Armor from Abyss Sentinel.", "type": "equipment", "slot": "armor", "class_id": 6, "speed": -2, "hp": 4},
	"doom_arbalest": {"name": "Doom Arbalest", "rarity": "Legendary", "color": Color("#af87cc"), "icon": "crossbow", "description": "Heavy weapon from Storm Oracle.", "type": "equipment", "slot": "weapon", "class_id": 6, "speed": -12, "kind": "crossbow", "bonus": 8},
	"might_tonic": {"name": "Might Tonic", "rarity": "Rare", "color": Color("#ffad67"), "icon": "potion", "description": "+2 damage for 30s. Replaces tonic.", "type": "consumable", "buff": "might"},
	"haste_tonic": {"name": "Haste Tonic", "rarity": "Rare", "color": Color("#8bffbd"), "icon": "potion", "description": "+30 speed for 30s. Replaces tonic.", "type": "consumable", "buff": "haste"},
	"oak_shield": {"name": "Oak Shield", "rarity": "Uncommon", "color": Color("#9bdebc"), "icon": "shield", "description": "Medium guard. Hold B to block.", "type": "equipment", "slot": "shield", "kind": "shield", "guard": 3},
	"tower_shield": {"name": "Tower Shield", "rarity": "Rare", "color": Color("#93b7da"), "icon": "shield", "description": "Heavy guard. Hold B to block.", "type": "equipment", "slot": "shield", "kind": "shield", "guard": 6},
	"ash_bow": {"name": "Ash Bow", "rarity": "Uncommon", "color": Color("#b3d979"), "icon": "bow", "description": "Quick arrows. Two hands.", "type": "equipment", "slot": "weapon", "kind": "bow", "bonus": 1},
	"twin_bow": {"name": "Twin Repeater", "rarity": "Rare", "color": Color("#62d2b7"), "icon": "crossbow", "description": "Two quick shots. Two hands.", "type": "equipment", "slot": "weapon", "kind": "repeater", "bonus": 0},
	"iron_crossbow": {"name": "Iron Crossbow", "rarity": "Rare", "color": Color("#ecab75"), "icon": "crossbow", "description": "Piercing bolts. Two hands.", "type": "equipment", "slot": "weapon", "kind": "crossbow", "bonus": 4},
	"iron_brand": {"name": "Iron Brand", "rarity": "Rare", "color": Color("#c7badf"), "icon": "greatsword", "description": "Heavy sweep. Two hands.", "type": "equipment", "slot": "weapon", "kind": "greatsword", "bonus": 4},
	"solar_brand": {"name": "Solar Brand", "rarity": "Legendary", "color": Color("#ffd079"), "icon": "greatsword", "description": "Sunbreaker greatsword. Two hands.", "type": "equipment", "slot": "weapon", "kind": "greatsword", "bonus": 6},
	"abyss_wall": {"name": "Abyss Wall", "rarity": "Legendary", "color": Color("#69dfdc"), "icon": "shield", "description": "Sentinel shield. Hold B to block.", "type": "equipment", "slot": "shield", "kind": "shield", "guard": 9},
	"storm_bolt": {"name": "Storm Bolt", "rarity": "Legendary", "color": Color("#dda4ff"), "icon": "crossbow", "description": "Oracle crossbow. Two hands.", "type": "equipment", "slot": "weapon", "kind": "crossbow", "bonus": 6},
	"ember_fang": {"name": "Ember Fang", "rarity": "Epic", "color": Color("#ff915f"), "icon": "blade", "description": "A sword won from the Ember Knight.", "type": "equipment", "slot": "weapon", "bonus": 3},
	"reef_shell": {"name": "Reef Shell", "rarity": "Epic", "color": Color("#62e2ce"), "icon": "armor", "description": "Living coral from the Reef Titan.", "type": "equipment", "slot": "armor", "hp": 3},
	"veil_crown": {"name": "Veil Crown", "rarity": "Epic", "color": Color("#d7a2ff"), "icon": "crown", "description": "The Veil Queen wore this in flight.", "type": "equipment", "slot": "accessory", "speed": 22},
	"reed_saber": {"name": "Reed Saber", "rarity": "Uncommon", "color": Color("#9fd268"), "icon": "blade", "description": "Reeds bound in a shell of gel.", "type": "equipment", "slot": "weapon", "bonus": 1},
	"frost_edge": {"name": "Frost Edge", "rarity": "Rare", "color": Color("#79e1fa"), "icon": "blade", "description": "A cold mist rolls off the edge.", "type": "equipment", "slot": "weapon", "bonus": 2},
	"star_cleaver": {"name": "Star Cleaver", "rarity": "Legendary", "color": Color("#ff9395"), "icon": "blade", "description": "A star forged in the depths.", "type": "equipment", "slot": "weapon", "bonus": 4},
	"moss_mail": {"name": "Moss Mail", "rarity": "Uncommon", "color": Color("#8ec661"), "icon": "armor", "description": "Soft moss cushions each blow.", "type": "equipment", "slot": "armor", "hp": 1},
	"tide_plate": {"name": "Tide Plate", "rarity": "Rare", "color": Color("#61cbd1"), "icon": "armor", "description": "Pearls line the collar of this sea green plate.", "type": "equipment", "slot": "armor", "hp": 2},
	"sun_guard": {"name": "Sun Guard", "rarity": "Legendary", "color": Color("#ef9d4c"), "icon": "armor", "description": "Polished scales hold the warmth of noon.", "type": "equipment", "slot": "armor", "hp": 3},
	"wind_pin": {"name": "Wind Pin", "rarity": "Uncommon", "color": Color("#f4b39b"), "icon": "pin", "description": "A feather that leans into the wind.", "type": "equipment", "slot": "accessory", "speed": 10},
	"dusk_band": {"name": "Dusk Band", "rarity": "Rare", "color": Color("#cc93eb"), "icon": "band", "description": "The last light of day woven into silk.", "type": "equipment", "slot": "accessory", "speed": 16},
	"star_crown": {"name": "Star Crown", "rarity": "Legendary", "color": Color("#ffda6d"), "icon": "crown", "description": "A constellation that guides every step.", "type": "equipment", "slot": "accessory", "speed": 25},
	"trail_blade": {"name": "Trail Blade", "rarity": "Uncommon", "color": Color("#70d6a0"), "icon": "blade", "description": "A balanced blade. Adds one attack damage.", "type": "equipment", "slot": "weapon", "bonus": 1},
	"moon_blade": {"name": "Moon Blade", "rarity": "Epic", "color": Color("#dc9af1"), "icon": "blade", "description": "A bright blade. Adds two attack damage.", "type": "equipment", "slot": "weapon", "bonus": 2},
	"sun_blade": {"name": "Sun Blade", "rarity": "Legendary", "color": Color("#ffd079"), "icon": "blade", "description": "A radiant blade. Adds three attack damage.", "type": "equipment", "slot": "weapon", "bonus": 3},
	"healing_draught": {"name": "Healing Draught", "rarity": "Common", "color": Color("#ed9291"), "icon": "potion", "description": "Restores two health.", "type": "consumable", "heal": 2},
	"greater_draught": {"name": "Greater Draught", "rarity": "Rare", "color": Color("#77dbe2"), "icon": "potion", "description": "Restores four health.", "type": "consumable", "heal": 4},
}
const RECIPES := {
	"reed_saber": {"moss_shard": 2, "slime_gel": 1},
	"moss_mail": {"moss_shard": 1, "slime_gel": 1},
	"wind_pin": {"briar_seed": 1},
	"frost_edge": {"wisp_essence": 2, "echo_fragment": 1, "tide_pearl": 1},
	"tide_plate": {"tide_pearl": 2, "warden_core": 1, "slime_gel": 2},
	"dusk_band": {"moth_dust": 2, "thorn_pollen": 1, "briar_seed": 1},
	"star_cleaver": {"deep_sigil": 2, "warden_core": 2, "echo_fragment": 2},
	"sun_guard": {"deep_sigil": 1, "thorn_pollen": 2, "warden_core": 3},
	"oak_shield": {"moss_shard": 2, "briar_seed": 1},
	"tower_shield": {"warden_core": 1, "moss_shard": 3},
	"star_crown": {"deep_sigil": 1, "moth_dust": 3, "wisp_essence": 2},
}
# Separate class blueprints keep the core workshop order stable.
const CLASS_DROPS := [
	["petal_rapier", "petal_coat", "dusk_saber"],
	["river_saber", "river_mail", "crest_blade"],
	["bastion_edge", "bastion_plate", "crag_blade"],
	["gale_brand", "wolf_plate", "rift_cleaver"],
	["lark_bow", "lark_mantle", "thorn_bow"],
	["swift_twins", "scout_mail", "iron_twins"],
	["mist_arbalest", "siege_plate", "doom_arbalest"],
]
const CLASS_RECIPES := {
	"petal_rapier": {"moth_dust": 2, "moss_shard": 3, "slime_gel": 2},
	"petal_coat": {"moth_dust": 2, "moss_shard": 4, "deep_sigil": 1},
	"dusk_saber": {"moth_dust": 3, "deep_sigil": 2, "warden_core": 2},
	"river_saber": {"tide_pearl": 2, "moss_shard": 3, "slime_gel": 2},
	"river_mail": {"tide_pearl": 2, "moss_shard": 4, "deep_sigil": 1},
	"crest_blade": {"tide_pearl": 3, "deep_sigil": 2, "warden_core": 2},
	"bastion_edge": {"warden_core": 2, "moss_shard": 3, "slime_gel": 2},
	"bastion_plate": {"warden_core": 2, "moss_shard": 4, "deep_sigil": 1},
	"crag_blade": {"warden_core": 3, "deep_sigil": 2, "echo_fragment": 2},
	"gale_brand": {"echo_fragment": 2, "moss_shard": 3, "slime_gel": 2},
	"wolf_plate": {"echo_fragment": 2, "moss_shard": 4, "deep_sigil": 1},
	"rift_cleaver": {"echo_fragment": 3, "deep_sigil": 2, "warden_core": 2},
	"lark_bow": {"briar_seed": 2, "moss_shard": 3, "slime_gel": 2},
	"lark_mantle": {"briar_seed": 2, "moss_shard": 4, "deep_sigil": 1},
	"thorn_bow": {"briar_seed": 3, "deep_sigil": 2, "warden_core": 2},
	"swift_twins": {"thorn_pollen": 2, "moss_shard": 3, "slime_gel": 2},
	"scout_mail": {"thorn_pollen": 2, "moss_shard": 4, "deep_sigil": 1},
	"iron_twins": {"thorn_pollen": 3, "deep_sigil": 2, "warden_core": 2},
	"mist_arbalest": {"wisp_essence": 2, "moss_shard": 3, "slime_gel": 2},
	"siege_plate": {"wisp_essence": 2, "moss_shard": 4, "deep_sigil": 1},
	"doom_arbalest": {"wisp_essence": 3, "deep_sigil": 2, "warden_core": 2},
}
const SHOP := {
	"moss_shard": 4, "slime_gel": 4, "briar_seed": 8, "tide_pearl": 10,
	"healing_draught": 9, "greater_draught": 19, "trail_blade": 26,
	"might_tonic": 14, "haste_tonic": 14,
	"oak_shield": 20, "tower_shield": 42, "ash_bow": 28, "twin_bow": 36, "iron_crossbow": 48, "iron_brand": 46, "class_scroll": 75
}
const SOURCES := {
	"moss_shard": "MERCHANTS OR SLIMES",
	"slime_gel": "MERCHANTS OR SLIMES",
	"briar_seed": "MERCHANTS OR BRIAR PROWLERS",
	"tide_pearl": "MERCHANTS OR TIDE PINCERS",
	"wisp_essence": "GLOAM WISPS",
	"echo_fragment": "ECHO SHADES",
	"thorn_pollen": "THORN BLOOMS",
	"moth_dust": "MOON MOTHS",
	"warden_core": "STONE WARDENS",
	"deep_sigil": "DUNGEON CACHES OR ECHO SHADES",
	"astral_relic": "RARE MONSTER DROPS"
}
const SELL_PRICES := {
	"petal_rapier": 36, "petal_coat": 55, "dusk_saber": 72,
	"river_saber": 36, "river_mail": 55, "crest_blade": 72,
	"bastion_edge": 36, "bastion_plate": 55, "crag_blade": 72,
	"gale_brand": 36, "wolf_plate": 55, "rift_cleaver": 72,
	"lark_bow": 36, "lark_mantle": 55, "thorn_bow": 72,
	"swift_twins": 36, "scout_mail": 55, "iron_twins": 72,
	"mist_arbalest": 36, "siege_plate": 55, "doom_arbalest": 72,
	"class_scroll": 15,
	"might_tonic": 7, "haste_tonic": 7,
	"oak_shield": 10, "tower_shield": 21, "ash_bow": 14, "twin_bow": 18, "iron_crossbow": 24, "iron_brand": 23, "solar_brand": 100, "abyss_wall": 100, "storm_bolt": 100,
	"ember_fang": 48, "reef_shell": 50, "veil_crown": 42,
	"moss_shard": 2, "slime_gel": 2, "briar_seed": 4, "tide_pearl": 5,
	"moth_dust": 5, "wisp_essence": 8, "thorn_pollen": 8, "echo_fragment": 8,
	"warden_core": 12, "deep_sigil": 15, "astral_relic": 50,
	"healing_draught": 4, "greater_draught": 9, "trail_blade": 13,
	"moon_blade": 32, "sun_blade": 55, "reed_saber": 8, "moss_mail": 6,
	"wind_pin": 6, "frost_edge": 35, "tide_plate": 32, "dusk_band": 28,
	"star_cleaver": 90, "sun_guard": 85, "star_crown": 65
}
const TABLES := {
	0: [["slime_gel", 65], ["moss_shard", 30], ["briar_seed", 4], ["astral_relic", 1]],
	1: [["briar_seed", 55], ["moss_shard", 35], ["wisp_essence", 9], ["astral_relic", 1]],
	2: [["wisp_essence", 55], ["moss_shard", 32], ["warden_core", 12], ["astral_relic", 1]],
	3: [["warden_core", 45], ["moss_shard", 38], ["wisp_essence", 15], ["astral_relic", 2]],
	4: [["moth_dust", 60], ["wisp_essence", 28], ["deep_sigil", 11], ["astral_relic", 1]],
	5: [["thorn_pollen", 55], ["briar_seed", 30], ["warden_core", 13], ["astral_relic", 2]],
	6: [["tide_pearl", 60], ["moss_shard", 28], ["wisp_essence", 10], ["astral_relic", 2]],
	7: [["echo_fragment", 55], ["wisp_essence", 28], ["deep_sigil", 15], ["astral_relic", 2]],
}
const BOSS_DROPS := {8: "ember_fang", 9: "reef_shell", 10: "veil_crown",
	11: "solar_brand", 12: "abyss_wall", 13: "storm_bolt"}

static func class_reward(class_id: int, species: int) -> String:
	if class_id < 0 or class_id >= CLASS_DROPS.size() or species < 11 or species > 13:
		return ""
	return CLASS_DROPS[class_id][species - 11]

static func recipe(id: String) -> Dictionary:
	return CLASS_RECIPES.get(id, RECIPES.get(id, {}))

static func roll(species: int, rng: RandomNumberGenerator, _depth: int = 0) -> String:
	if BOSS_DROPS.has(species):
		return BOSS_DROPS[species]
	var table: Array = TABLES.get(species, TABLES[0])
	var roll_value := rng.randi_range(1, 100)
	for entry: Array in table:
		roll_value -= int(entry[1])
		if roll_value <= 0:
			return str(entry[0])
	return str(table[0][0])

static func item(id: String) -> Dictionary:
	return ITEMS.get(id, EQUIPMENT.get(id, {}))

static func two_handed(id: String) -> bool:
	return item(id).get("kind", "") in ["bow", "repeater", "crossbow", "greatsword"]

static func has_item(id: String) -> bool:
	return ITEMS.has(id) or EQUIPMENT.has(id)

static func roll_drop(species: int, rng: RandomNumberGenerator, depth: int = 0) -> String:
	if BOSS_DROPS.has(species):
		return BOSS_DROPS[species]
	if rng.randi_range(1, 100) <= 9:
		return "greater_draught" if depth > 0 else "healing_draught"
	if depth > 0 and rng.randi_range(1, 100) <= depth * 4:
		return "deep_sigil"
	return roll(species, rng, depth)
