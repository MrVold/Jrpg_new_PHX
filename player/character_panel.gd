extends Control

signal closed

const CLASSES := preload("res://player/classes.gd")
const ARTS := preload("res://player/class_arts.gd")
const FONT := preload("res://art/pixel.fnt")
const ART := preload("res://player/loadout_art.gd")
const INK := Color("#142236")
const PANEL := Color("#233849")
const EDGE := Color("#486573")
const PALE := Color("#fff1cc")
const MUTED := Color("#afc7c6")
const GOLD := Color("#ffd079")
const AQUA := Color("#82efd5")
const COLORS := [Color("#ff9a79"), Color("#78e2cf"), Color("#d0abff"), GOLD, Color("#89bfff")]
const BRANCHES := ["ARMS", "WIND", "SPIRIT", "ALCHEMY", "WARD"]
const NAMES := ["CYCLONE", "LONG EDGE", "AFTERSHOCK", "SLIPSTREAM", "RAZOR WIND", "TAILWIND", "SIPHON", "VEIL", "PHOENIX", "REMEDY", "INFUSION", "ELIXIR", "DISPEL", "SHATTER", "RECLAIM"]
const DETAILS := [
	"F   Spin plus guard recovery or a ranged volley.   5s cooldown",
	"Add 12 pixels of melee reach or 90 pixels of shot range.",
	"Cyclone strikes a second time after 0.4 seconds.",
	"R   Dash forward with brief immunity.   3s cooldown",
	"Hit enemies along your dash for normal attack damage.",
	"Each kill instantly refreshes Slipstream.",
	"Recover 1 HP for every 3 foes you defeat.",
	"Gain an extra 0.5 seconds of immunity after taking damage.",
	"Survive a fatal blow with half your HP.   60s cooldown",
	"Healing draughts restore 1 extra HP. Press H for a quick heal.",
	"Might and Haste tonics last 45 seconds instead of 30.",
	"Drinking a Might or Haste tonic also restores 3 HP.",
	"G   Erase hostile bolts within 92 pixels. 8s cooldown.",
	"Dispel a bolt to deal 4 damage to foes within 92 pixels.",
	"Dispel a bolt to cut 2 seconds from your class cooldown.",
]
const STATS := ["POWER", "VIGOR", "HASTE"]
const BONUSES := ["+1 ATTACK", "+1 MAX HP", "+6 SPEED"]
# Nine-pixel glyphs, from the top of each skill path downwards.
const GLYPHS := [
	[60, 194, 265, 150, 178, 210, 268, 134, 120],
	[7, 15, 30, 60, 248, 112, 232, 384, 256],
	[16, 146, 84, 56, 511, 56, 84, 146, 16],
	[0, 7, 254, 28, 255, 60, 248, 96, 0],
	[1, 15, 62, 249, 19, 63, 254, 112, 128],
	[0, 204, 102, 51, 25, 51, 102, 204, 0],
	[0, 198, 495, 511, 254, 124, 56, 16, 0],
	[16, 124, 455, 341, 313, 146, 68, 40, 16],
	[257, 387, 471, 254, 124, 56, 84, 146, 16],
	[56, 16, 16, 124, 238, 198, 238, 124, 56],
	[254, 68, 40, 16, 16, 40, 84, 124, 254],
	[56, 16, 146, 124, 495, 124, 146, 16, 56],
	[16, 124, 455, 273, 297, 146, 84, 40, 16],
	[273, 146, 56, 84, 455, 84, 56, 146, 273],
	[16, 112, 240, 498, 274, 258, 132, 120, 0],
]

const CLASS_GLYPHS := [
	[7, 1, 6, 5, 4, 2, 3, 14, 1],
	[3, 4, 6, 10, 7, 5, 12, 4, 13],
	[10, 2, 6, 5, 7, 8, 7, 13, 14],
	[10, 4, 2, 5, 1, 6, 7, 6, 13],
	[3, 4, 7, 1, 5, 8, 4, 2, 3],
	[0, 2, 11, 5, 4, 6, 3, 7, 4],
	[1, 4, 2, 3, 10, 8, 12, 4, 13],
]

var hero
var progress
enum Page { STATS, SKILLS, CLASS }
const PAGE_KEYS := [KEY_C, KEY_K, KEY_L]
var page := Page.STATS
var mastery := 0
var skill := 0
var stat := 0
var hint := ""

func open(player, skills: bool) -> void:
	hero = player
	progress = hero.progression
	page = Page.SKILLS if skills else Page.STATS
	hint = ""
	show()
	queue_redraw()

func open_class(player) -> void:
	open(player, false)
	page = Page.CLASS

func handle_key(key: Key) -> void:
	hint = ""
	if key == KEY_ESCAPE or key == PAGE_KEYS[page]:
		closed.emit()
		return
	if key in PAGE_KEYS:
		page = PAGE_KEYS.find(key) as Page
	elif key == KEY_TAB:
		page = ((page + 1) % PAGE_KEYS.size()) as Page
	elif key in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if page == Page.CLASS:
			if hero.class_id >= 0 and progress.learn_mastery(mastery):
				hint = "LEARNED " + ARTS.NAMES[hero.class_id][mastery]
		elif page == Page.SKILLS:
			if progress.learn(skill):
				hint = "LEARNED " + NAMES[skill]
		elif progress.spend_stat(stat):
			hint = STATS[stat] + " INCREASED"
	elif page != Page.STATS:
		var index := skill if page == Page.SKILLS else mastery
		var col := index / 3
		var row := index % 3
		if key in [KEY_LEFT, KEY_A]: col -= 1
		if key in [KEY_RIGHT, KEY_D]: col += 1
		if key in [KEY_UP, KEY_W]: row -= 1
		if key in [KEY_DOWN, KEY_S]: row += 1
		if page == Page.CLASS:
			mastery = posmod(col, 3) * 3 + posmod(row, 3)
		else:
			skill = posmod(col, BRANCHES.size()) * 3 + posmod(row, 3)
	elif key in [KEY_UP, KEY_W, KEY_LEFT, KEY_A]:
		stat = posmod(stat - 1, 3)
	elif key in [KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D]:
		stat = (stat + 1) % 3
	queue_redraw()

func _text(x: int, y: int, value: String, tint := PALE, size := 8) -> void:
	draw_string(FONT, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint)

func _frame(r: Rect2, edge: Color, fill: Color) -> void:
	draw_rect(r, edge)
	draw_rect(r.grow(-1), fill)

func _icon(index: int, x: int, y: int, color: Color) -> void:
	for row in range(9):
		for col in range(9):
			if GLYPHS[index][row] & (256 >> col):
				draw_rect(Rect2(x + col * 2, y + row * 2, 2, 2), color)

func _draw() -> void:
	if not is_instance_valid(hero):
		return
	draw_rect(Rect2(0, 0, 480, 270), Color("#0c172cbd"))
	_frame(Rect2(10, 8, 460, 254), EDGE, INK)
	draw_rect(Rect2(15, 13, 450, 31), PANEL)
	_text(24, 36, ["CHARACTER", "SKILL TREE", "CLASS ARTS"][page], GOLD, 16)
	_text(202, 33, "LV %d" % progress.level)
	_text(266, 33, "%d / %d XP" % [progress.xp, progress.next_xp()], AQUA)
	var points: int = [progress.stat_points, progress.skill_points, progress.mastery_points][page]
	_text(398, 33, "%d PT" % points if points == 1 else "%d PTS" % points, GOLD)
	if page == Page.CLASS:
		_class_tree()
	elif page == Page.SKILLS:
		_tree()
	else:
		_stats()
	draw_rect(Rect2(20, 235, 440, 1), EDGE)
	_text(21, 251, "WASD MOVE", MUTED)
	_text(91, 251, "ENTER RAISE" if page == Page.STATS else "ENTER LEARN", GOLD)
	_text(175, 251, "TAB", PALE)
	for i in PAGE_KEYS.size():
		_text(204 + i * 64, 251, ["C STATS", "K SKILLS", "L CLASS"][i], AQUA if i == page else MUTED)
	_text(397, 251, "ESC BACK", MUTED)

func _class_tree() -> void:
	var id: int = hero.class_id
	if id < 0:
		_text(90, 126, "USE A CLASS SCROLL FROM THE MERCHANT.", GOLD)
		return
	_text(23, 59, CLASSES.LABELS[id].to_upper(), AQUA)
	_frame(Rect2(210, 47, 15, 15), GOLD, PANEL)
	_text(215, 58, "V", GOLD)
	_text(232, 59, ARTS.ACTIONS[id].to_upper(), GOLD)
	var cooldown := "CD %sS" % str(ARTS.COOLDOWNS[id])
	_text(394, 59, "%dS LEFT" % ceili(hero.art_left) if hero.art_left > 0 else cooldown, MUTED)
	_text(23, 74, ARTS.DESCRIPTIONS[id].to_upper())
	for branch in 3:
		var x := 20 + branch * 148
		var tint: Color = COLORS[branch]
		var path: String = ARTS.PATHS[id][branch].to_upper()
		for offset in [2, 119]:
			draw_rect(Rect2(x + offset, 86, 21, 1), tint.darkened(0.45))
		_text(x + 70 - path.length() * 3, 90, path, tint)
		for tier in 3:
			var i := branch * 3 + tier
			var y := 95 + tier * 29
			var known: bool = progress.mastery[i]
			var unlocked: bool = tier == 0 or progress.mastery[i - 1]
			var focus := i == mastery
			if tier > 0:
				draw_rect(Rect2(x + 16, y - 5, 2, 5), tint if unlocked else EDGE)
			var color: Color = tint if unlocked else Color("#768c9f")
			var fill := PANEL.lerp(tint, 0.18 if known else 0.0) if unlocked else Color("#1c2d40")
			_frame(Rect2(x, y, 140, 24), GOLD if focus else tint if known else EDGE, fill)
			if focus:
				draw_rect(Rect2(x + 1, y + 1, 2, 22), GOLD)
			_icon(CLASS_GLYPHS[id][i], x + 8, y + 3, color)
			_text(x + 31, y + 16, ARTS.NAMES[id][i].to_upper(), PALE if unlocked else MUTED)
			_text(x + 112, y + 16, "SET" if known else "1 PT" if unlocked else "LOCK", color)
	var status := "LEARNED" if progress.mastery[mastery] else "ENTER TO LEARN" if progress.can_master(mastery) else "LEVEL UP FOR A POINT"
	if mastery % 3 != 0 and not progress.mastery[mastery - 1]:
		status = "REQUIRES " + ARTS.NAMES[id][mastery - 1].to_upper()
	draw_rect(Rect2(20, 184, 440, 44), PANEL)
	_text(30, 201, ARTS.NAMES[id][mastery].to_upper(), COLORS[mastery / 3])
	_text(257, 201, hint.to_upper() if hint else status, GOLD)
	_text(30, 219, ARTS.DETAILS[id][mastery].to_upper())

func _tree() -> void:
	for branch in BRANCHES.size():
		var x := 20 + branch * 89
		var tint: Color = COLORS[branch]
		draw_rect(Rect2(x + 2, 56, 13, 1), tint.darkened(0.45))
		draw_rect(Rect2(x + 69, 56, 13, 1), tint.darkened(0.45))
		_text(x + 42 - BRANCHES[branch].length() * 3, 60, BRANCHES[branch], tint)
		for tier in range(3):
			var i := branch * 3 + tier
			var y := 67 + tier * 39
			var known: bool = progress.skills[i]
			var unlocked: bool = tier == 0 or progress.skills[i - 1]
			var focus := i == skill
			if tier > 0:
				draw_rect(Rect2(x + 15, y - 9, 2, 9), tint if unlocked else EDGE)
			var color: Color = tint if unlocked else Color("#768c9f")
			var fill := PANEL.lerp(tint, 0.18 if known else 0.0) if unlocked else Color("#1c2d40")
			_frame(Rect2(x, y, 84, 30), GOLD if focus else tint if known else EDGE, fill)
			if focus:
				draw_rect(Rect2(x + 1, y + 1, 2, 28), GOLD)
			_icon(i, x + 4, y + 6, color)
			_text(x + 23, y + 13, NAMES[i], PALE if unlocked else MUTED)
			_text(x + 23, y + 24, "LEARNED" if known else "1 PT" if unlocked else "LOCKED", color)
			if known:
				draw_rect(Rect2(x + 73, y + 18, 6, 6), tint)
	var status := "LEARNED" if progress.skills[skill] else "ENTER TO LEARN" if progress.can_learn(skill) else "LEVEL UP FOR A POINT"
	if skill % 3 != 0 and not progress.skills[skill - 1]:
		status = "REQUIRES " + NAMES[skill - 1]
	draw_rect(Rect2(20, 184, 440, 44), PANEL)
	_text(30, 201, NAMES[skill], COLORS[skill / 3])
	_text(257, 201, hint if hint else status, GOLD)
	_text(30, 219, DETAILS[skill].to_upper())

func _stats() -> void:
	var values := [1 + hero.attack_bonus, hero.max_health, int(hero.SPEED) + hero.speed_bonus]
	draw_rect(Rect2(22, 53, 142, 131), PANEL)
	draw_circle(Vector2(93, 112), 48, Color("#304c5d"))
	draw_arc(Vector2(93, 112), 44, 0, TAU, 48, EDGE)
	ART.draw_hero(self, Vector2.DOWN, 0, 0, false, false, hero.weapon, hero.armor, hero.accessory, Vector2(93, 134), 3, hero.shield)
	_text(40, 177, "HP %d / %d" % [hero.health, hero.max_health])
	for i in range(3):
		var y := 53 + i * 46
		var cap: int = progress.STAT_CAPS[i]
		var rank: int = progress.stats[i]
		_frame(Rect2(174, y, 282, 39), GOLD if stat == i else EDGE, PANEL)
		_icon([1, 6, 3][i], 185, y + 10, COLORS[i])
		_text(214, y + 16, STATS[i], PALE)
		_text(273, y + 16, "%d / %d" % [rank, cap], MUTED)
		_text(369, y + 16, "MAX" if rank == cap else BONUSES[i], COLORS[i])
		for j in range(cap):
			draw_rect(Rect2(214 + 16 * j, y + 24, 14, 5), COLORS[i] if j < rank else EDGE)
		_text(369, y + 30, "TOTAL %d" % values[i], PALE)
	var status := "ENTER TO SPEND 1 POINT" if progress.stat_points > 0 else "LEVEL UP FOR A POINT"
	if progress.stats[stat] >= progress.STAT_CAPS[stat]:
		status = "MAXIMUM RANK"
	_text(24, 204, hint if hint else status, GOLD)
	_text(24, 221, "TOTALS INCLUDE EQUIPPED GEAR. UPGRADES ARE PERMANENT.", MUTED)

