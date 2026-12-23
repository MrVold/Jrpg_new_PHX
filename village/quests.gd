extends RefCounted

signal changed
signal rewarded(xp: int, message: String)
signal accepted(title: String)

const ISLAND := preload("res://world/island_catalog.gd")
const NPC := preload("res://village/npc.gd")
const ITEMS := preload("res://loot/loot_catalog.gd")
const ROLES := ["guide", "merchant", "smith"]
const DONE := -1

# Each villager gets one job. Keep the order stable across saves.
const JOBS := {
	"guide": [
		{"title":"Trail Watch", "story":"The bell at the trail post has gone quiet. Drive off the beasts so our runners can get through.",
		"goal":"Defeat foes anywhere", "need":3, "xp":30, "gold":18, "reward":"healing_draught"},
		{"title":"Lost Lanterns", "story":"Two of my trail lights floated off into the mist. Now they lure hikers into the bog.",
		"goal":"Defeat Gloam Wisps", "target":2, "need":2, "xp":40, "gold":25, "reward":"moth_dust"},
		{"title":"Night Patrol", "story":"Something with thorny paws stole the mail. Look for tracks in the briars.",
		"goal":"Defeat Briar Prowlers", "target":1, "need":2, "xp":35, "gold":20, "reward":"greater_draught"},
		{"title":"Underfoot", "story":"I hear claws beneath the road. Follow the hidden stairs into any dungeon and thin the pack.",
		"goal":"Defeat dungeon foes", "depth":1, "need":4, "xp":55, "gold":34, "reward":"echo_fragment"},
		{"title":"Silent Tide", "story":"Our last ferry came in with a hole in the hull. The crew saw pincers as long as oars.",
		"goal":"Defeat Tide Pincers", "target":6, "need":2, "xp":40, "gold":25, "reward":"wisp_essence"},
		{"title":"Deep Echoes", "story":"An echo answered me by name. Find a dungeon and hunt the creatures below the first floor.",
		"goal":"Defeat foes on B2 or B3", "depth":2, "need":3, "xp":60, "gold":35, "reward":"deep_sigil"},
		{"title":"Silk Storm", "story":"The stars are hidden by silver wings. Give the night scouts a clear sky.",
		"goal":"Defeat Moon Moths", "target":4, "need":2, "xp":35, "gold":22, "reward":"thorn_pollen"},
		{"title":"Stone Sleep", "story":"One of our old sentinels has woken. It cannot tell travelers from invaders.",
		"goal":"Defeat a Stone Warden", "target":3, "need":1, "xp":30, "gold":18, "reward":"tide_pearl"},
	],
	"merchant": [
		{"title":"Leaky Flasks", "story":"My bottles leak on the road. Slime gel makes a fine seal. Hunt slimes or buy some here.",
		"item":"slime_gel", "need":2, "xp":25, "gold":14, "reward":"briar_seed"},
		{"title":"Night Market", "story":"I need light for the evening stall. Gloam Wisps carry a glow that lasts for days.",
		"item":"wisp_essence", "need":2, "xp":45, "gold":28, "reward":"warden_core"},
		{"title":"Pearl Diver", "story":"A sailor wants a necklace for her wedding. Bring me pearls from Tide Pincers or a trader.",
		"item":"tide_pearl", "need":2, "xp":30, "gold":28, "reward":"moth_dust"},
		{"title":"Soft Landing", "story":"The new egg baskets need lining. Hunt slimes for moss shards or buy them from a trader.",
		"item":"moss_shard", "need":3, "xp":25, "gold":20, "reward":"greater_draught"},
		{"title":"Silver Ink", "story":"My charts must glow by moonlight. Find me a pinch of dust from a Moon Moth.",
		"item":"moth_dust", "need":1, "xp":35, "gold":18, "reward":"wisp_essence"},
	],
	"smith": [
		{"title":"Crown Hunt", "story":"A crowned beast stalks each sector. Look for a gold crown on your minimap. Bring it down.",
		"goal":"Defeat a mini-boss", "boss":true, "need":1, "xp":65, "gold":45, "reward":"warden_core"},
		{"title":"Hot Coals", "story":"One spark from a Stone Warden can fire this forge all winter. Bring me its core.",
		"item":"warden_core", "need":1, "xp":40, "gold":28, "reward":"echo_fragment"},
		{"title":"Thorn Trial", "story":"Every time we cut back the vines, they return. Strike at the blooms this time.",
		"goal":"Defeat Thorn Blooms", "target":5, "need":2, "xp":40, "gold":24, "reward":"moth_dust"},
		{"title":"Singing Steel", "story":"I can forge a bell that rings in a storm. First I need a fragment from an Echo Shade.",
		"item":"echo_fragment", "need":1, "xp":45, "gold":25, "reward":"thorn_pollen"},
		{"title":"Last Anvil", "story":"A crowned beast guards an ancient forge. Follow the stairs to the bottom of any dungeon.",
		"goal":"Defeat a mini-boss on B3", "boss":true, "depth":3, "need":1, "xp":90, "gold":60, "reward":"deep_sigil"},
	],
}

# Only accepted quests are stored. Deliveries use the live bag until handover.
var records := {}

static func key_for(npc) -> int:
	return npc.location_id * ROLES.size() + ROLES.find(npc.role)

static func _coord(id: int) -> Vector2i:
	var loc := id / ROLES.size()
	return Vector2i(loc % ISLAND.DIMENSIONS.x, loc / ISLAND.DIMENSIONS.x)

static func job(id: int) -> Dictionary:
	var pool: Array = JOBS[ROLES[id % ROLES.size()]]
	return pool[posmod(id / ROLES.size() - ISLAND.location_id(ISLAND.START), pool.size())]

static func giver(id: int) -> String:
	return NPC.name_for(ROLES[id % ROLES.size()], id / ROLES.size())

static func location(id: int) -> String:
	var coord := _coord(id)
	return ISLAND.SECTORS[coord.y][coord.x][1]

static func objective(task: Dictionary) -> String:
	if task.has("item"):
		return "Deliver " + ITEMS.item(task.item).name
	return task.goal

func progress(id: int, inventory) -> int:
	var task := job(id)
	if records.get(id) == DONE:
		return task.need
	if task.has("item"):
		return mini(inventory.count(task.item), task.need)
	return records.get(id, 0)

func status(id: int, inventory) -> String:
	if not records.has(id):
		return "!"
	if records[id] == DONE:
		return ""
	return "?" if progress(id, inventory) >= job(id).need else "."

func mark(npc, inventory) -> String:
	return status(key_for(npc), inventory)

func accept(npc) -> bool:
	var id := key_for(npc)
	if records.has(id):
		return false
	records[id] = 0
	changed.emit()
	accepted.emit(job(id).title)
	return true

func record_kill(species: int, depth: int) -> void:
	var updated := false
	for id: int in records:
		if records[id] == DONE:
			continue
		var task := job(id)
		if task.has("item") or records[id] >= task.need:
			continue
		if depth < task.get("depth", 0) or task.get("target", species) != species:
			continue
		if task.get("boss", false) and species < 8:
			continue
		records[id] += 1
		updated = true
	if updated:
		changed.emit()

func claim(npc, inventory) -> bool:
	var id := key_for(npc)
	if status(id, inventory) != "?":
		return false
	var task := job(id)
	# Lock the quest before inventory observers are notified.
	records[id] = DONE
	if task.has("item") and not inventory.remove_item(task.item, task.need):
		records[id] = 0
		return false
	inventory.gold += task.gold
	inventory.add_item(task.reward)
	rewarded.emit(task.xp, "%s  +%d G" % [task.title.to_upper(), task.gold])
	changed.emit()
	return true

func snapshot() -> Dictionary:
	return records.duplicate()

func restore(data: Dictionary) -> void:
	records = data.duplicate()
	changed.emit()

static func valid(data) -> bool:
	if not data is Dictionary:
		return false
	for id in data:
		if not id is int or id < 0 or id >= ISLAND.DIMENSIONS.x * ISLAND.DIMENSIONS.y * ROLES.size():
			return false
		var coord := _coord(id)
		if not ISLAND.contains(coord) or (ROLES[id % ROLES.size()] != "guide" and coord not in ISLAND.MARKETS):
			return false
		var task := job(id)
		if not data[id] is int or data[id] < DONE or data[id] > (0 if task.has("item") else task.need):
			return false
	return true
