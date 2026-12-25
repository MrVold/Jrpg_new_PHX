extends Control

const FONT: Font = preload("res://art/pixel.fnt")
const CATALOG := preload("res://world/island_catalog.gd")
const COAST := preload("res://world/coast.gd")
const DANGER := preload("res://world/danger.gd")
const POI := preload("res://world/points_of_interest.gd")
const DEPTHS := preload("res://dungeons/dungeon.gd")
const MONSTER := preload("res://enemies/enemy.gd")
const LOOT := preload("res://loot/loot_catalog.gd")
const ATLAS := preload("res://world/atlas_canvas.gd")
const MAP_RECT := Rect2(12, 30, 456, 211)
const INK := Color("#202b38")
const PANEL := Color("#263b43")
const EDGE := Color("#58716c")
const GOLD := Color("#e6bc76")
const PALE := Color("#e8e4c6")
const MUTED := Color("#a5bdad")
var hero
var boss_pos := Vector2.INF
var hp := 6
var gold := 0
var villagers: Array = []
var dungeon_name := ""
var max_hp := 6
var remaining := 0
var zone_name := ""
var zone_coord := CATALOG.START
var visited: Dictionary = {}
var thumbnail: Texture2D
var flip_x := false
var flip_y := false
var structures: Array = []
var secret_pos := Vector2.INF
var clue := Vector2.INF
var prompt := ""
var dungeon_mode := false
var dungeon_level := 0
var dungeon_total := 0
var dungeon_pillars: Array = []
var dungeon_walls: Array = []
var map_pos := CATALOG.START_POSITION
var enemy_positions: Array[Vector2] = []
var map_open := false
var tip := ""
var tip_left := 0.0
var tips_paused := false:
	set(value):
		if tips_paused != value:
			tips_paused = value
			queue_redraw()
var notice := ""
var notice_left := 0.0
var map_clip: Control
var coastlines: Array[PackedVector2Array] = []
const MINIMAP := Rect2(384, 24, 82, 54)
var atlas

func _ready() -> void:
	map_clip = Control.new()
	map_clip.position = MAP_RECT.position
	map_clip.size = MAP_RECT.size
	map_clip.clip_contents = true
	map_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(map_clip)
	atlas = ATLAS.new()
	atlas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	map_clip.add_child(atlas)
	map_clip.hide()

func set_zone(title: String, coord: Vector2i, discovered: Dictionary, _layout: Dictionary, map_texture: Texture2D, mirror_x: bool = false, mirror_y: bool = false) -> void:
	zone_name = title
	zone_coord = coord
	visited = discovered
	thumbnail = map_texture
	flip_x = mirror_x
	flip_y = mirror_y
	coastlines.clear()
	for side: Vector2i in CATALOG.DIRECTIONS:
		if CATALOG.contains(coord + side):
			continue
		var line := PackedVector2Array()
		for p: Vector2 in COAST.edge_polygon(side, 5, coord):
			line.append(MINIMAP.position + p * (MINIMAP.size / CATALOG.SIZE))
		coastlines.append(line)
	queue_redraw()

func set_points(points: Array, secret: Vector2, locals: Array) -> void:
	villagers = locals
	structures = points
	secret_pos = secret
	queue_redraw()

func set_prompt(message: String) -> void:
	prompt = message
	queue_redraw()

func set_dungeon_mode(active: bool, level: int, total: int) -> void:
	dungeon_mode = active
	dungeon_level = level
	dungeon_total = total
	queue_redraw()

func set_dungeon_map(pos: Vector2, enemies: Array[Vector2], pillars: Array, walls: Array, level: int, total: int) -> void:
	map_pos = pos
	enemy_positions = enemies
	dungeon_pillars = pillars
	dungeon_walls = walls
	dungeon_level = level
	dungeon_total = total
	queue_redraw()

func update_status(current: int, maximum: int, count: int) -> void:
	hp = current
	max_hp = maximum
	remaining = count
	queue_redraw()

func set_map_position(pos: Vector2, enemies: Array[Vector2]) -> void:
	map_pos = pos
	enemy_positions = enemies
	queue_redraw()

func set_map_open(open: bool, coord: Vector2i, discovered: Dictionary, pos: Vector2, points: Dictionary, secrets: Dictionary) -> void:
	map_open = open
	map_clip.visible = open
	if open:
		atlas.set_data(coord, discovered, pos, points, secrets)
	queue_redraw()

func map_input(event: InputEvent) -> bool:
	var mouse := get_viewport().get_mouse_position() - MAP_RECT.position
	if event is InputEventMouse:
		mouse = event.position - MAP_RECT.position
		if not Rect2(Vector2.ZERO, MAP_RECT.size).has_point(mouse) and not atlas.dragging:
			return false
	var handled: bool = atlas.input_event(event, mouse)
	if handled:
		queue_redraw()
	return handled

func show_notice(message: String) -> void:
	notice = message
	notice_left = 2.2
	queue_redraw()

func _process(delta: float) -> void:
	if tip_left > 0 and not tips_paused:
		tip_left = maxf(0, tip_left - delta)
		if tip_left == 0:
			queue_redraw()
	if notice_left > 0:
		notice_left = maxf(0, notice_left - delta)
		if notice_left == 0:
			queue_redraw()

func _box(rect: Rect2) -> void:
	draw_rect(rect, INK)
	draw_rect(rect.grow(-1), EDGE)
	draw_rect(rect.grow(-2), PANEL)
	draw_rect(Rect2(rect.position.x + 3, rect.position.y + 2, rect.size.x - 6, 1), Color("#3d5354"))

func _text(at: Vector2, value: String, tint: Color, font_size: int = 8) -> void:
	draw_string(FONT, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)

func _draw() -> void:
	_box(Rect2(7, 7, 210, 43))
	draw_rect(Rect2(10, 11, 2, 34), GOLD)
	var heading := "%s  %s%d/%d" % [dungeon_name, "F" if zone_coord in POI.MOUNTAINS else "B", dungeon_level, dungeon_total] if dungeon_mode else zone_name.to_upper()
	_text(Vector2(17, 23), heading, PALE)
	_text(Vector2(17, 42), "HP", MUTED)
	var step := mini(13, 118 / max_hp)
	for i in range(max_hp):
		var x := 34 + i * step
		draw_rect(Rect2(x, 33, step - 1, 9), INK)
		draw_rect(Rect2(x + 1, 34, step - 3, 7), Color("#e58483") if i < hp else Color("#405259"))
	_text(Vector2(207 - 6 * (str(gold).length() + 1), 41), "%dG" % gold, GOLD)
	if is_instance_valid(hero):
		var p = hero.progression
		var aqua := Color("#89ead6")
		_text(Vector2(169, 23), "LV %d" % p.level, GOLD)
		draw_rect(Rect2(15, 45, 193, 3), INK)
		draw_rect(Rect2(15, 45, floor(193.0 * p.xp / p.next_xp()), 3), aqua)
		if p.cooldowns[2] > 0:
			_box(Rect2(7, 52, 94, 16))
			_text(Vector2(14, 64), "REVIVE %dS" % ceili(p.cooldowns[2]), MUTED)
		if not hero.shield.is_empty():
			_box(Rect2(7, 211, 93, 19))
			_text(Vector2(14, 224), "GUARD %d/%d" % [int(hero.guard), hero.shield.guard], GOLD if hero.blocking else aqua)
		if hero.buff_left > 0:
			_box(Rect2(388, 211, 85, 19))
			_text(Vector2(397, 224), "%s %dS" % [hero.buff_kind.to_upper(), ceili(hero.buff_left)], aqua)
	if dungeon_mode:
		_draw_dungeon_minimap()
	else:
		_draw_minimap()
	if tip_left > 0 and not tips_paused and not map_open:
		var left := 240 - tip.length() * 3
		_box(Rect2(left - 9, 184, tip.length() * 6 + 18, 21))
		_text(Vector2(left, 198), tip, PALE)
	if not prompt.is_empty() and not dungeon_mode and not map_open:
		var w := prompt.length() * 6 + 20
		_box(Rect2(240 - w / 2.0, 210, w, 19))
		_text(Vector2(250 - w / 2.0, 223), prompt, GOLD)
	if notice_left > 0 and not map_open:
		var width := FONT.get_string_size(notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		_box(Rect2(round((480 - width) / 2) - 8, 72, width + 16, 19))
		_text(Vector2(round((480 - width) / 2), 85), notice, GOLD)
	if map_open:
		_draw_atlas_frame()

func _draw_minimap() -> void:
	_box(Rect2(377, 7, 96, 77))
	_text(Vector2(384, 19), "SECTOR %d,%d" % [zone_coord.x, zone_coord.y], GOLD)
	var area := MINIMAP
	draw_rect(area.grow(1), INK)
	if thumbnail:
		draw_set_transform(area.position + Vector2(area.size.x if flip_x else 0, area.size.y if flip_y else 0),
			0.0, Vector2(-1 if flip_x else 1, -1 if flip_y else 1))
		draw_texture_rect(thumbnail, Rect2(Vector2.ZERO, area.size), false)
		draw_set_transform(Vector2.ZERO)
	var scale := area.size / CATALOG.SIZE
	for line in coastlines:
		draw_colored_polygon(line, Color("#307f90"))
	for pos: Vector2 in enemy_positions:
		draw_rect(Rect2((area.position + pos * scale).round(), Vector2(2, 2)), Color("#ef95cf"))
	for item: Dictionary in structures:
		draw_rect(Rect2((area.position + Vector2(item.pos) * scale).round(), Vector2(2, 2)), PALE)
	if secret_pos != Vector2.INF:
		draw_rect(Rect2((area.position + secret_pos * scale).round() - Vector2.ONE, Vector2(4, 4)), Color("#e8a7ff"))
	elif clue != Vector2.INF:
		draw_arc((area.position + clue * scale).round(), 4, 0, TAU, 12, Color("#f3b4ff"), 1)

	for person: Dictionary in villagers:
		var dot := (area.position + Vector2(person.pos) * scale).round()
		draw_rect(Rect2(dot - Vector2.ONE, Vector2(3, 3)), Color("#96fff2"))
	_crown(area, scale)
	var p := (area.position + map_pos * scale).round()
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5)), INK)
	draw_rect(Rect2(p - Vector2.ONE, Vector2(3, 3)), GOLD)

func _draw_dungeon_minimap() -> void:
	_box(Rect2(377, 7, 96, 77))
	_text(Vector2(384, 19), "TRAIL MAP" if zone_coord in POI.MOUNTAINS else "DEPTH MAP", GOLD)
	var area := MINIMAP
	draw_rect(area, Color("#40515b"))
	var scale := area.size / Vector2(960, 640)
	draw_rect(Rect2(384, 47, 82, 6), Color("#69777c"))
	for wall: Rect2 in dungeon_walls:
		draw_rect(Rect2(area.position + wall.position * scale, wall.size * scale), Color("#83959b"))
	for p: Vector2 in dungeon_pillars:
		draw_rect(Rect2((area.position + p * scale).round(), Vector2(3, 3)), INK)
	for p: Vector2 in [Vector2(110, 320), Vector2(850, 320)]:
		draw_rect(Rect2((area.position + p * scale).round(), Vector2(3, 3)), PALE)
	for p: Vector2 in enemy_positions:
		draw_rect(Rect2((area.position + p * scale).round(), Vector2(2, 2)), Color("#ef95cf"))
	_crown(area, scale)
	draw_circle(area.position + map_pos * scale, 2.5, GOLD)

func _crown(area: Rect2, unit: Vector2) -> void:
	if boss_pos == Vector2.INF:
		return
	var spot := (area.position + boss_pos * unit).round()
	draw_rect(Rect2(spot - Vector2(4, 3), Vector2(9, 7)), INK)
	draw_rect(Rect2(spot - Vector2(3, 0), Vector2(7, 3)), GOLD)
	for x in [-3, 0, 3]:
		draw_rect(Rect2(spot + Vector2(x, -2), Vector2(1, 3)), Color("#ffed9b"))

func _draw_atlas_frame() -> void:
	draw_rect(Rect2(0, 0, 480, 270), INK)
	_text(Vector2(13, 21), "ISLAND ATLAS", GOLD, 16)
	_text(Vector2(330, 19), "%d / %d EXPLORED" % [visited.size(), CATALOG.sector_count()], MUTED)
	draw_rect(Rect2(11, 29, 458, 213), EDGE, false)
	if is_instance_valid(atlas):
		var data := CATALOG.sector(atlas.selected)
		if not data.is_empty():
			var status := "CURRENT" if atlas.selected == zone_coord else "VISITED" if visited.has(atlas.selected) else "UNEXPLORED"
			_text(Vector2(13, 253), "%s / %s" % [str(data.name).to_upper(), status], GOLD)
			var rank := DANGER.base_level(atlas.selected)
			_text(Vector2(234, 253), "LV %d-%d" % [maxi(1,rank-1), rank+1], MUTED)
			if atlas.selected != zone_coord and atlas.selected in CATALOG.MARKETS and visited.has(atlas.selected):
				_text(Vector2(336, 253), "T TRAVEL TO MARKET", GOLD)
			elif atlas.selected in CATALOG.MARKETS:
				_text(Vector2(351, 253), "MARKET / FORGE", GOLD)
	if is_instance_valid(atlas) and atlas.secrets.has(atlas.selected) and hero.class_id >= 0:
		var species := DEPTHS.boss_species(CATALOG.location_id(atlas.selected))
		var boss: String = MONSTER.BOSS_NAMES[species - MONSTER.SPECIES_COUNT]
		var item := LOOT.item(LOOT.class_reward(hero.class_id, species))
		_text(Vector2(13, 265), "%s / %s / %s" % ["SUMMIT" if atlas.selected in POI.MOUNTAINS else "B3", boss, item.name.to_upper()], Color("#c4abff"))
		_text(Vector2(411, 265), "M CLOSE", PALE)
	else:
		_text(Vector2(13, 265), "DRAG PAN   WHEEL / + - ZOOM   HOME RESET   M CLOSE", PALE)
	draw_rect(Rect2(170, 12, 6, 6), Color("#ff925c"))
	_text(Vector2(181, 19), "MARKET", PALE)
	draw_rect(Rect2(232, 12, 6, 6), Color("#d69bea"))
	_text(Vector2(243, 19), "STAIRS", PALE)
