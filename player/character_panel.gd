extends Control

signal closed

const FONT := preload("res://art/pixel.fnt")
const ART := preload("res://player/loadout_art.gd")
const INK := Color("#142236")
const PANEL := Color("#233849")
const EDGE := Color("#486573")
const PALE := Color("#fff1cc")
const MUTED := Color("#afc7c6")
const GOLD := Color("#ffd079")
const AQUA := Color("#82efd5")
const COLORS := [Color("#ff9a79"), Color("#78e2cf"), Color("#d0abff"), GOLD]
const BRANCHES := ["ARMS", "WIND", "SPIRIT", "ALCHEMY"]
const NAMES := ["CYCLONE", "LONG EDGE", "AFTERSHOCK", "SLIPSTREAM", "RAZOR WIND", "TAILWIND", "SIPHON", "VEIL", "PHOENIX", "REMEDY", "INFUSION", "ELIXIR"]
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
]

var hero
var progress
var tree_open := false
var skill := 0
var stat := 0
var hint := ""

func open(player, skills: bool) -> void:
	hero = player
	progress = hero.progression
	tree_open = skills
	hint = ""
	show()
	queue_redraw()

func handle_key(key: Key) -> void:
	hint = ""
	if key == KEY_ESCAPE or key == (KEY_K if tree_open else KEY_C):
		closed.emit()
		return
	if key in [KEY_C, KEY_K, KEY_TAB]:
		tree_open = not tree_open
	elif key in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if tree_open:
			if progress.learn(skill):
				hint = "LEARNED " + NAMES[skill]
		elif progress.spend_stat(stat):
			hint = STATS[stat] + " INCREASED"
	elif tree_open:
		var col := skill / 3
		var row := skill % 3
		if key in [KEY_LEFT, KEY_A]: col -= 1
		if key in [KEY_RIGHT, KEY_D]: col += 1
		if key in [KEY_UP, KEY_W]: row -= 1
		if key in [KEY_DOWN, KEY_S]: row += 1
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
	_text(24, 36, "SKILL TREE" if tree_open else "CHARACTER", GOLD, 16)
	_text(202, 33, "LV %d" % progress.level)
	_text(266, 33, "%d / %d XP" % [progress.xp, progress.next_xp()], AQUA)
	var points: int = progress.skill_points if tree_open else progress.stat_points
	_text(398, 33, "%d PT" % points if points == 1 else "%d PTS" % points, GOLD)
	if tree_open:
		_tree()
	else:
		_stats()
	draw_rect(Rect2(20, 235, 440, 1), EDGE)
	_text(23, 251, "WASD SELECT", MUTED)
	_text(123, 251, "ENTER LEARN" if tree_open else "ENTER RAISE", GOLD)
	_text(255, 251, "TAB CHARACTER" if tree_open else "TAB SKILL TREE", MUTED)
	_text(397, 251, "ESC BACK", MUTED)

func _tree() -> void:
	for branch in BRANCHES.size():
		var x := 20 + branch * 112
		var tint: Color = COLORS[branch]
		draw_rect(Rect2(x + 2, 56, 22, 1), tint.darkened(0.45))
		draw_rect(Rect2(x + 81, 56, 22, 1), tint.darkened(0.45))
		_text(x + 52 - BRANCHES[branch].length() * 3, 60, BRANCHES[branch], tint)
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
			_frame(Rect2(x, y, 104, 30), GOLD if focus else tint if known else EDGE, fill)
			if focus:
				draw_rect(Rect2(x + 1, y + 1, 2, 28), GOLD)
			_icon(i, x + 7, y + 6, color)
			_text(x + 32, y + 13, NAMES[i], PALE if unlocked else MUTED)
			_text(x + 32, y + 24, "LEARNED" if known else "1 PT" if unlocked else "LOCKED", color)
			if known:
				draw_rect(Rect2(x + 93, y + 18, 6, 6), tint)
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

