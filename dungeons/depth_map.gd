extends Control

const FONT := preload("res://art/pixel.fnt")
const FRAME := Rect2(17, 36, 288, 192)
const GOLD := Color("#f0c77b")
const INK := Color("#192736")
const EDGE := Color("#63828a")
const PALE := Color("#e6e8d1")
const AQUA := Color("#81e2d0")
const ROSE := Color("#fc8e99")
var floor_map
var hero := Vector2.ZERO
var enemies: Array[Vector2] = []

func inspect(dungeon, pos: Vector2, mobs: Array) -> void:
	floor_map = dungeon
	hero = pos
	enemies.clear()
	for enemy in mobs:
		if not enemy.is_queued_for_deletion():
			enemies.append(enemy.position)
	queue_redraw()

func _label(pos: Vector2, label: String, color := PALE, size := 8) -> void:
	draw_string(FONT, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _stairs(p: Vector2) -> void:
	draw_rect(Rect2(p - Vector2(6, 6), Vector2(13, 13)), INK)
	for i in range(4):
		draw_rect(Rect2(p.x - 4, p.y - 4 + 3 * i, 3 + i * 2, 2), AQUA)

func _pin(p: Vector2, tint: Color) -> void:
	draw_circle(p, 4.5, INK)
	draw_circle(p, 3, tint)
	draw_rect(Rect2(p - Vector2(1, 2), Vector2(2, 2)), tint.lightened(0.55))

func _draw() -> void:
	if not is_instance_valid(floor_map):
		return
	var level: int = floor_map.level
	var unit: Vector2 = FRAME.size / floor_map.SIZE
	var origin := FRAME.position
	draw_rect(Rect2(0, 0, 480, 270), INK)
	_label(Vector2(15, 23), floor_map.title, GOLD, 16)
	var prefix := "F" if floor_map.mountain else "B"
	var region := "ASCENT" if floor_map.mountain else "UNDERGROUND"
	_label(Vector2(329, 21), "%s / %s%d" % [region, prefix, level], AQUA)
	draw_rect(FRAME.grow(3), EDGE)
	draw_rect(FRAME.grow(2), INK)
	draw_rect(FRAME, Color("#3d5364"))
	for y in range(8):
		for x in range(12):
			draw_rect(Rect2(origin + Vector2(x, y) * 24, Vector2(24, 24)), Color("#435d6b"), false)
	for wall: Rect2 in floor_map.partitions:
		var r := Rect2((origin + wall.position * unit).round(), (wall.size * unit).round())
		draw_rect(r.grow(1), INK)
		draw_rect(r, EDGE)
		draw_rect(Rect2(r.position, Vector2(2, r.size.y)), Color("#a3b6ad"))
	for p: Vector2 in floor_map.pillars:
		var spot := (origin + p * unit).round()
		draw_rect(Rect2(spot - Vector2(5, 5), Vector2(10, 10)), INK)
		draw_rect(Rect2(spot - Vector2(4, 4), Vector2(8, 7)), Color("#799198"))
		draw_rect(Rect2(spot - Vector2(3, 3), Vector2(6, 2)), Color("#b2bfae"))
	for plate: Vector2 in floor_map.traps:
		var dot := (origin + plate * unit).round()
		draw_circle(dot, 7, INK)
		_label(dot + Vector2(-3, 4), "!", GOLD)
	for p: Vector2 in enemies:
		_pin((origin + p * unit).round(), ROSE)
	for p: Vector2 in [floor_map.up, floor_map.down]:
		_stairs((origin + p * unit).round())
	if (level == floor_map.FLOORS or floor_map.bonus_room) and not floor_map.treasure_claimed:
		var chest := (origin + Vector2(floor_map.chest) * unit).round()
		draw_rect(Rect2(chest - Vector2(6, 4), Vector2(12, 9)), INK)
		draw_rect(Rect2(chest - Vector2(5, 3), Vector2(10, 6)), Color("#dc8455"))
		draw_rect(Rect2(chest - Vector2(1, 2), Vector2(2, 4)), GOLD)
	_pin((origin + hero * unit).round(), GOLD)
	for i in range(3):
		var x := 328 + 45 * i
		draw_rect(Rect2(x, 38, 40, 23), GOLD if level == i + 1 else EDGE)
		draw_rect(Rect2(x + 1, 39, 38, 21), Color("#273f4b"))
		_label(Vector2(x + 14, 53), prefix + str(i + 1), GOLD if level == i + 1 else PALE)
	_pin(Vector2(334, 81), GOLD)
	_label(Vector2(348, 85), "YOU")
	_pin(Vector2(334, 101), ROSE)
	_label(Vector2(348, 105), "MONSTERS")
	_stairs(Vector2(334, 122))
	_label(Vector2(348, 126), "STAIRS")
	draw_rect(Rect2(328, 141, 130, 1), EDGE)
	if floor_map.bonus_room:
		_label(Vector2(328, 160), "BOTH STAIRS RETURN", AQUA)
		_label(Vector2(328, 178), "TO " + prefix + str(level), AQUA)
	else:
		_label(Vector2(328, 160), "WEST / " + ("SURFACE" if level == 1 else prefix + str(level - 1)), AQUA)
		_label(Vector2(328, 178), "EAST / " + ("SURFACE" if level == floor_map.FLOORS else prefix + str(level + 1)), AQUA)
	var cache := "VAULT CACHE" if floor_map.bonus_room else "CACHE ON " + prefix + "3"
	_label(Vector2(328, 199), "CACHE CLAIMED" if floor_map.treasure_claimed else cache, GOLD)
	_label(Vector2(328, 216), "! SPIKES AFTER GOLD", GOLD)
	var side := "NORTH" if floor_map.secret_door.y < 320 else "SOUTH"
	var clue := "E AT THE THREE VIOLET RUNES ON THE " + side + " WALL"
	_label(Vector2(16, 252), "WATCH THE PLATES. CROSS WHEN GREY." if floor_map.bonus_room else clue)
	_label(Vector2(416, 252), "M CLOSE", GOLD)

