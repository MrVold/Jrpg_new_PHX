extends RefCounted

signal changed

enum Stat { POWER, VIGOR, HASTE }
enum Skill { CYCLONE, LONG_EDGE, AFTERSHOCK, SLIPSTREAM, RAZOR_WIND, TAILWIND, SIPHON, VEIL, PHOENIX, REMEDY, INFUSION, ELIXIR, DISPEL, SHATTER, RECLAIM }
const STAT_CAPS := [3, 8, 8]
const PATH_LENGTH := 3
const COOLDOWNS := [5.0, 3.0, 60.0]

var level := 1
var xp := 0
var stats := [0, 0, 0]
const MASTERY_SIZE := 9
const DISPEL_CD := 8.0
var dispel_cd := 0.0
var skills: Array = []
var mastery: Array = []

func _init() -> void:
	skills.resize(Skill.size())
	skills.fill(false)
	mastery.resize(MASTERY_SIZE)
	mastery.fill(false)

var art_cooldown := 0.0
var mastery_points: int:
	get: return mini(level, mastery.size()) - mastery.count(true)

func can_master(index: int) -> bool:
	return index >= 0 and index < mastery.size() and mastery_points > 0 and not mastery[index] \
		and (index % PATH_LENGTH == 0 or mastery[index - 1])

func learn_mastery(index: int) -> bool:
	if not can_master(index):
		return false
	mastery[index] = true
	changed.emit()
	return true

var siphon_kills := 0
var cooldowns := [0.0, 0.0, 0.0]

# Points are derived from earned levels so loading cannot duplicate unspent points.
var stat_points: int:
	get:
		return mini(level - 1, STAT_CAPS[0] + STAT_CAPS[1] + STAT_CAPS[2]) - stats[0] - stats[1] - stats[2]
var skill_points: int:
	get:
		return mini(level - 1, skills.size()) - skills.count(true)

static func _threshold(rank: int) -> int:
	return 60 + (rank - 1) * 40

func next_xp() -> int:
	return _threshold(level)

func award(amount: int) -> int:
	if amount <= 0:
		return 0
	var old_level := level
	xp += amount
	while xp >= next_xp():
		xp -= next_xp()
		level += 1
	changed.emit()
	return level - old_level

func spend_stat(index: int) -> bool:
	if index < 0 or index >= stats.size() or stat_points <= 0 or stats[index] >= STAT_CAPS[index]:
		return false
	stats[index] += 1
	changed.emit()
	return true

func can_learn(index: int) -> bool:
	return index >= 0 and index < skills.size() and skill_points > 0 and not skills[index] \
		and (index % PATH_LENGTH == 0 or skills[index - 1])

func learn(index: int) -> bool:
	if not can_learn(index):
		return false
	skills[index] = true
	changed.emit()
	return true

func snapshot() -> Dictionary:
	return {
		"level": level, "xp": xp, "stats": stats.duplicate(), "skills": skills.duplicate(),
		"mastery": mastery.duplicate(), "dispel_cd": dispel_cd, "art_cd": art_cooldown,
		"siphon": siphon_kills, "cooldowns": cooldowns.duplicate(),
	}

static func extra_hp(data: Dictionary) -> int:
	return 0 if data.is_empty() else data.stats[Stat.VIGOR]

static func valid(data) -> bool:
	if not data is Dictionary or not data.get("level") is int or not data.get("xp") is int:
		return false
	if data.level < 1 or data.level > 1000000000 or data.xp < 0 or data.xp >= _threshold(data.level):
		return false
	if not data.get("stats") is Array or data.stats.size() != STAT_CAPS.size():
		return false
	var spent := 0
	for i in STAT_CAPS.size():
		var rank = data.stats[i]
		if not rank is int or rank < 0 or rank > STAT_CAPS[i]:
			return false
		spent += rank
	if spent >= data.level or not data.get("skills") is Array or data.skills.size() != Skill.size():
		return false
	for i in data.skills.size():
		if not data.skills[i] is bool or (data.skills[i] and i % PATH_LENGTH != 0 and not data.skills[i - 1]):
			return false
	if data.skills.count(true) >= data.level:
		return false
	if not data.get("mastery") is Array or data.mastery.size() != MASTERY_SIZE or data.mastery.count(true) > data.level:
		return false
	for i in data.mastery.size():
		if not data.mastery[i] is bool or (data.mastery[i] and i % PATH_LENGTH != 0 and not data.mastery[i - 1]):
			return false
	if not data.get("dispel_cd") is float or not is_finite(data.dispel_cd) or data.dispel_cd < 0 or data.dispel_cd > DISPEL_CD:
		return false
	if not data.get("art_cd") is float or not is_finite(data.art_cd) or data.art_cd < 0 or data.art_cd > 60:
		return false
	if not data.get("siphon") is int or data.siphon < 0 or data.siphon > 2:
		return false
	if not data.get("cooldowns") is Array or data.cooldowns.size() != COOLDOWNS.size():
		return false
	for i in COOLDOWNS.size():
		var seconds = data.cooldowns[i]
		if not seconds is float or not is_finite(seconds) or seconds < 0.0 or seconds > COOLDOWNS[i]:
			return false
	return true

func restore(data: Dictionary) -> void:
	if not valid(data):
		return
	level = data.level
	xp = data.xp
	stats = data.stats.duplicate()
	skills = data.skills.duplicate()
	mastery = data.mastery.duplicate()
	dispel_cd = data.dispel_cd
	art_cooldown = data.art_cd
	siphon_kills = data.siphon
	cooldowns = data.cooldowns.duplicate()
	changed.emit()
