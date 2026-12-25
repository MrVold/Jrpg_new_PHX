extends Node2D

signal exited
signal floor_changed(level: int, total: int)
signal enemy_spawned(enemy)
signal treasure_found(id: int)
const DANGER := preload("res://world/danger.gd")
const TRAP := preload("res://dungeons/spike_plate.gd")
const MOUNTAIN_NAMES := ["CLOUD PEAK", "FROST SPINE", "DAWN RIDGE", "WIND CREST"]
const ENEMY := preload("res://enemies/enemy.tscn")
const SPECIES_COUNT := preload("res://enemies/enemy.gd").SPECIES_COUNT
const FIRST_LORD := preload("res://enemies/enemy.gd").FIRST_LORD
const BOSS_COUNT := preload("res://enemies/enemy.gd").TOTAL_SPECIES - FIRST_LORD
const BOLT := preload("res://enemies/wisp_bolt.tscn")
const BRAZIER := preload("res://dungeons/brazier.gd")
const FLOORS := 3
const SIZE := Vector2(960, 640)
const FONT: Font = preload("res://art/pixel.fnt")
const PALETTES := [
	[Color("#394955"), Color("#40515b"), Color("#617078")],
	[Color("#3d465c"), Color("#474e68"), Color("#777e95")],
	[Color("#453b50"), Color("#51445e"), Color("#8d7492")],
]
const NAMES := ["MOONWELL", "SALT VAULT", "BRIAR CRYPT", "ASHEN HALL", "STAR VAULT", "SUNLESS KEEP"]
var title := "MOONWELL"
var theme_id := 0
var level := 1
var hero
var mountain := false
var zone_coord := Vector2i(4, 3)
var bonus_room := false
var claimed_ids: Dictionary = {}
var secret_door := Vector2.ZERO
var traps: Array[Vector2] = []
var main_claimed := false
var original_parent: Node
var original_position: Vector2
var entrance_id := 0
var active := false
var contents: Node2D
var up := Vector2(110, 320)
var down := Vector2(850, 320)
var pillars: Array[Vector2] = []
var partitions: Array[Rect2] = []
var prompt_state := 0
var chest := Vector2(740, 260)
var treasure_claimed := false
var markers := Node2D.new()

static func boss_species(id: int) -> int:
	return FIRST_LORD + posmod(id + 1, BOSS_COUNT)

func enter(player, id: int = 0, claimed: bool = false, start_floor := 1, saved_area: Dictionary = {}) -> void:
	hero = player
	entrance_id = id
	theme_id = posmod(id, NAMES.size())
	main_claimed = claimed
	original_parent = hero.get_parent()
	original_position = hero.global_position
	active = true
	show()
	hero.reparent(self)
	_build_floor(start_floor, false, saved_area, saved_area.get("bonus_room", false))

func _ready() -> void:
	add_child(markers)
	markers.draw.connect(_draw_markers)
	hide()

func treasure_id() -> int:
	return 1000 + entrance_id * 10 + level if bonus_room else entrance_id

func _build_floor(number: int, from_below: bool = false, saved_area: Dictionary = {}, hidden := false) -> void:
	var returning := bonus_room and not hidden
	bonus_room = hidden
	level = number
	title = MOUNTAIN_NAMES[entrance_id % MOUNTAIN_NAMES.size()] if mountain else NAMES[theme_id]
	if bonus_room:
		title = "HIDDEN VAULT"
	treasure_claimed = claimed_ids.has(treasure_id()) or (main_claimed and not bonus_room)
	secret_door = Vector2(480, 55 if (entrance_id + level) % 2 else 585)
	if is_instance_valid(contents):
		_suspend_contents()
		contents.queue_free()
		remove_child(contents)
	contents = Node2D.new()
	add_child(contents)
	contents.y_sort_enabled = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 7341 + entrance_id * 37 + number * 191
	for r in [Rect2(-20,-20,1000,30), Rect2(-20,630,1000,30), Rect2(-20,0,30,640), Rect2(950,0,30,640)]:
		_wall(r)
	for point in [up, down]:
		for side in [-1, 1]:
			var brazier = BRAZIER.new()
			brazier.position = point + Vector2(32 * side, -18)
			brazier.tint = BRAZIER.FIRE[theme_id]
			brazier.time = float(point.x * side + 1000) * 0.02
			contents.add_child(brazier)
	partitions.clear()
	pillars.clear()
	traps.clear()
	if bonus_room:
		# Two paths skirt the central block and meet in a trapped corridor.
		_add_partition(Rect2(286, 177, 52, 286))
		_add_partition(Rect2(621, 10, 25, 238))
		_add_partition(Rect2(621, 392, 25, 238))
		_plate(Vector2(312, 120), 0.0)
		_plate(Vector2(312, 520), 1.4)
		_plate(Vector2(620, 320), 0.4)
		_plate(Vector2(696, 320), 1.6)
	elif mountain:
		# Paths wind around alternating ridges. Keep the middle wall clear
		# at north and south so the secret is reachable on all three climbs.
		for i in 2:
			var ridge_top := (i + entrance_id + level) % 2 == 0
			_add_partition(Rect2(304 + i * 320, 10 if ridge_top else 202, 44, 428))
			_plate(Vector2(326 + i * 320, 510 if ridge_top else 130), i * 1.2)
		for point in [Vector2(427, 158), Vector2(533, 480), Vector2(701, 432)]:
			pillars.append(point)
			_wall(Rect2(point - Vector2(15, 15), Vector2(30, 30)))
	else:
		_chambers(rng, number)
		_plate(Vector2(480, 160 if secret_door.y < 320 else 480), 0.0)
	var spawn_x := [220, 280, 450, 510, 555, 760, 815]
	var inhabitants: Array = saved_area.get("mobs", [])
	var count := 2 + number if bonus_room else 4 + number
	var vault_spawns := [Vector2(410, 140), Vector2(410, 502), Vector2(530, 319), Vector2(767, 392), Vector2(760, 160)]
	for i in range(count if saved_area.is_empty() else inhabitants.size()):
		var mob = ENEMY.instantiate()
		if saved_area.is_empty():
			mob.species = (i + number + entrance_id) % SPECIES_COUNT
			if not bonus_room and number == FLOORS and i == spawn_x.size() - 1:
				mob.species = boss_species(entrance_id)
			mob.position = Vector2(spawn_x[i], 285 if i % 2 == 0 else 355)
			if bonus_room:
				mob.position = vault_spawns[i]
				mob.species = (i + level + entrance_id + 4) % SPECIES_COUNT
		else:
			mob.species = inhabitants[i][0]
			mob.position = inhabitants[i][1]
		contents.add_child(mob)
		var rank := DANGER.level_for(zone_coord, mob.species, i, number, mountain, bonus_room)
		if not saved_area.is_empty() and inhabitants[i].size() >= 4:
			rank = inhabitants[i][3]
		mob.scale_to(rank)
		if not saved_area.is_empty():
			mob.health = mini(mob.max_health, inhabitants[i][2])
		enemy_spawned.emit(mob)
		mob.cast_requested.connect(_cast.bind(mob))
	hero.attack_left = 0.0
	hero.velocity = Vector2.ZERO
	hero.position = down - Vector2(35, 0) if from_below else up + Vector2(35, 0)
	if returning:
		hero.position = secret_door + Vector2(0, 52 if secret_door.y < 320 else -52)
	hero.invulnerable_left = 2.0
	var camera = hero.get_node("Camera2D")
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 960
	camera.limit_bottom = 640
	camera.reset_smoothing()
	floor_changed.emit(level, FLOORS)
	queue_redraw()
	markers.queue_redraw()

func _plate(point: Vector2, offset: float) -> void:
	traps.append(point)
	var plate = TRAP.new()
	plate.hero = hero
	plate.position = point
	plate.phase = offset
	contents.add_child(plate)

func _add_partition(r: Rect2) -> void:
	partitions.append(r)
	_wall(r)

func _chambers(rng: RandomNumberGenerator, number: int) -> void:
	# Staggered doorways connect three chambers on each floor.
	var openings: Array = [[220, 410], [405, 225], [250, 385]][number - 1]
	for i in range(2):
		var x := (340.0 if i == 0 else 610.0) + rng.randi_range(-16, 16)
		var gap: float = openings[i] + rng.randi_range(-54, 54)
		if entrance_id % 2:
			gap = SIZE.y - gap
		for r: Rect2 in [Rect2(x, 10, 22, gap - 58), Rect2(x, gap + 52, 22, 578 - gap)]:
			partitions.append(r)
			_wall(r)
	for x in range(220, 780, 110):
		for side in [-1, 1]:
			var y: int = 320 + int(side) * rng.randi_range(95, 205)
			var p := Vector2(x, y)
			var blocked := false
			for wall: Rect2 in partitions:
				if wall.grow(28).has_point(p):
					blocked = true
			if blocked or p.distance_to(chest) < 55:
				continue
			pillars.append(p)
			_wall(Rect2(p - Vector2(15, 15), Vector2(30, 30)))

func _cast(origin: Vector2, direction: Vector2, caster) -> void:
	var bolt = BOLT.instantiate()
	bolt.position = to_local(origin) + direction * 12
	bolt.direction = direction
	bolt.damage = caster.bolt_damage
	contents.add_child(bolt)
	bolt.add_to_group("bolts")

func _wall(r: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = r.get_center()
	body.collision_layer = 2
	body.collision_mask = 0
	contents.add_child(body)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	col.shape = shape
	body.add_child(col)

func _unhandled_key_input(event: InputEvent) -> void:
	if not active or not hero.is_physics_processing() or not event is InputEventKey or not event.pressed or event.echo or event.physical_keycode != KEY_E:
		return
	if not bonus_room and hero.position.distance_to(secret_door) < 44:
		get_viewport().set_input_as_handled()
		_build_floor(level, false, {}, true)
		return
	if bonus_room and (hero.position.distance_to(up) < 45 or hero.position.distance_to(down) < 45):
		get_viewport().set_input_as_handled()
		_build_floor(level)
		return
	if (level == FLOORS or bonus_room) and not treasure_claimed and hero.position.distance_to(chest) < 42:
		get_viewport().set_input_as_handled()
		treasure_claimed = true
		if not bonus_room:
			main_claimed = true
		treasure_found.emit(treasure_id())
		markers.queue_redraw()
		return
	if hero.global_position.distance_to(to_global(up)) < 45:
		get_viewport().set_input_as_handled()
		if level > 1:
			_build_floor(level - 1, true)
		else:
			_leave()
	elif hero.global_position.distance_to(to_global(down)) < 45:
		get_viewport().set_input_as_handled()
		if level < FLOORS:
			_build_floor(level + 1)
		else:
			_leave()

func _leave() -> void:
	active = false
	_suspend_contents()
	hero.attack_left = 0.0
	hero.reparent(original_parent)
	hero.global_position = original_position
	var camera = hero.get_node("Camera2D")
	camera.limit_right = 2560
	camera.limit_bottom = 1664
	camera.reset_smoothing()
	hide()
	if is_instance_valid(contents):
		contents.queue_free()
	exited.emit()

func _suspend_contents() -> void:
	if not is_instance_valid(contents):
		return
	contents.process_mode = Node.PROCESS_MODE_DISABLED
	for group in ["enemies", "bolts", "drops"]:
		for node in get_tree().get_nodes_in_group(group):
			if contents.is_ancestor_of(node):
				node.remove_from_group(group)

func _draw() -> void:
	var palette: Array = PALETTES[(level - 1 + entrance_id + int(bonus_room)) % 3]
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("#27333f"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 + level * 197 + entrance_id * 31
	for y in range(0, 640, 16):
		var offset := 8 if int(y / 16) % 2 else 0
		for x in range(-offset, 960, 16):
			var shade: Color = palette[0] if rng.randf() < 0.65 else palette[1]
			draw_rect(Rect2(x + 1, y + 1, 15, 15), shade)
			if rng.randf() < 0.35:
				draw_rect(Rect2(x + 3, y + 2, 8, 1), palette[2])
			if rng.randf() < 0.13:
				draw_rect(Rect2(x + 9, y + 8, 1, 5), palette[0].darkened(0.23))
				draw_rect(Rect2(x + 7, y + 11, 3, 1), palette[0].darkened(0.23))
			if rng.randf() < 0.09:
				var accent: Color = [Color("#63896d"), Color("#709ba9"), Color("#a27d9f")][level - 1]
				draw_rect(Rect2(x + 2, y + 12, 4, 2), accent)
				draw_rect(Rect2(x + 4, y + 10, 2, 3), accent)
	# Inlaid central walkway and repeating luminous floor runes.
	var rune: Color = BRAZIER.FIRE[theme_id]
	var carpet: Color = [Color("#254660"), Color("#24535a"), Color("#59395e"), Color("#653b40"), Color("#303f66"), Color("#583241")][theme_id]
	for center: Vector2 in [up, Vector2(480, 320), down]:
		for y in range(-48, 49, 2):
			var span := 77 - maxi(0, absi(y) - 25)
			draw_rect(Rect2(center + Vector2(-span, y), Vector2(span * 2, 2)), carpet)
			for side in [-1, 1]:
				draw_rect(Rect2(center + Vector2(side * (span - 4), y), Vector2(2, 2)), Color("#b89260"))
		for y in [-45, 45]:
			draw_rect(Rect2(center + Vector2(-54, y), Vector2(108, 2)), Color("#b89260"))
		for radius: int in [29, 34, 39]:
			for i in range(80):
				var angle := TAU * float(i) / 80.0
				var at := (Vector2(cos(angle), sin(angle) * 0.65) * radius).round()
				draw_rect(Rect2(center + at, Vector2(2, 2)), rune.darkened(0.32))
		for x in [-49, 49]:
			draw_rect(Rect2(center + Vector2(x - 5, -1), Vector2(11, 3)), Color("#deb278"))
			draw_rect(Rect2(center + Vector2(x - 1, -6), Vector2(3, 13)), Color("#deb278"))
	for x in range(130, 840, 32):
		draw_rect(Rect2(x, 289, 18, 2), palette[2])
		draw_rect(Rect2(x, 349, 18, 2), palette[2])
	for x in range(190, 820, 96):
		draw_rect(Rect2(x - 5, 317, 10, 2), palette[2])
		draw_rect(Rect2(x - 3, 315, 6, 6), rune)
		draw_rect(Rect2(x - 1, 317, 2, 2), Color("#30384b"))
	# Masonry along the perimeter.
	for x in range(0, 960, 24):
		for y in [0, 614]:
			draw_rect(Rect2(x, y, 23, 24), Color("#27333f"))
			draw_rect(Rect2(x + 1, y + 2, 21, 17), palette[2])
			draw_rect(Rect2(x + 2, y + 3, 18, 2), palette[1])
	for y in range(24, 616, 24):
		for x in [0, 934]:
			draw_rect(Rect2(x, y, 26, 23), Color("#27333f"))
			draw_rect(Rect2(x + 2, y + 1, 21, 19), palette[2])
	for wall: Rect2 in partitions:
		draw_rect(wall.grow(2), Color("#27333f"))
		draw_rect(wall, palette[2])
		for y in range(int(wall.position.y) + 2, int(wall.end.y) - 4, 12):
			draw_rect(Rect2(wall.position.x + 2, y, 18, 9), palette[1])
			draw_rect(Rect2(wall.position.x + 3, y, 16, 2), palette[2].lightened(0.12))
			draw_rect(Rect2(wall.position.x + 10, y + 3, 1, 6), palette[0])
		draw_rect(Rect2(wall.position.x + 2, wall.end.y - 5, 18, 3), Color("#b09a70"))
	for p: Vector2 in pillars:
		draw_rect(Rect2(p - Vector2(19, 20), Vector2(38, 40)), Color("#202b38"))
		draw_rect(Rect2(p - Vector2(16, 18), Vector2(32, 32)), Color("#69777c"))
		draw_rect(Rect2(p - Vector2(13, 16), Vector2(25, 4)), Color("#9ba49a"))
		draw_rect(Rect2(p - Vector2(12, 10), Vector2(24, 21)), Color("#414a5e"))
		draw_rect(Rect2(p - Vector2(10, 10), Vector2(20, 17)), Color("#555e70"))
		draw_rect(Rect2(p - Vector2(3, 8), Vector2(6, 9)), rune)
		draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 3)), rune)
		draw_rect(Rect2(p - Vector2(1, 5), Vector2(2, 3)), Color("#414a5e"))
	for stair in [up, down]:
		draw_rect(Rect2(stair - Vector2(25, 26), Vector2(50, 52)), Color("#192734"))
		draw_rect(Rect2(stair - Vector2(24, 25), Vector2(48, 50)), palette[2])
		draw_rect(Rect2(stair - Vector2(19, 21), Vector2(38, 42)), Color("#182432"))
		for j in range(6):
			var index: int = j if (stair == down) != mountain else 5 - j
			draw_rect(Rect2(stair.x - 16, stair.y - 18 + j * 6, 32, 4), Color("#d6bf8c").darkened((5 - index) * 0.13))
		for sign_x in [-1, 1]:
			for sign_y in [-1, 1]:
				var pin := Vector2(stair) + Vector2(22 * sign_x, 22 * sign_y)
				draw_rect(Rect2(pin - Vector2(3, 3), Vector2(6, 6)), Color("#293346"))
				draw_rect(Rect2(pin - Vector2(2, 2), Vector2(4, 4)), Color("#81e2d0"))

# Doors, chests and prompts sit on their own canvas item, so walking up to one
# does not rebuild the several thousand floor tiles below it.
func _draw_markers() -> void:
	if not is_instance_valid(hero):
		return
	var rune: Color = BRAZIER.FIRE[theme_id]
	if not bonus_room:
		var close: bool = hero.position.distance_to(secret_door) < 44
		markers.draw_rect(Rect2(secret_door - Vector2(16, 16), Vector2(32, 32)), Color("#242339"))
		for i in 3:
			markers.draw_rect(Rect2(secret_door + Vector2(-9 + i * 7, -6), Vector2(4, 12)), Color("#dbabff"))
		if close:
			var label := secret_door + Vector2(-49, 39 if secret_door.y < 320 else -23)
			markers.draw_rect(Rect2(label - Vector2(6, 11), Vector2(112, 16)), Color("#202b38"))
			markers.draw_string(FONT, label, "E HIDDEN PASSAGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#efceff"))
	if level == FLOORS or bonus_room:
		var base := chest - Vector2(17, 13)
		markers.draw_rect(Rect2(base, Vector2(34, 24)), Color("#25283a"))
		markers.draw_rect(Rect2(base + Vector2(2, 9), Vector2(30, 13)), Color("#805641"))
		markers.draw_rect(Rect2(base + Vector2(2, 3), Vector2(30, 8)), Color("#b68552") if not treasure_claimed else Color("#554b4a"))
		for x in [5, 25]:
			markers.draw_rect(Rect2(base + Vector2(x, 3), Vector2(3, 19)), Color("#e3b878"))
		markers.draw_rect(Rect2(base + Vector2(14, 9), Vector2(6, 6)), Color("#efcb78"))
		if not treasure_claimed and hero.position.distance_to(chest) < 42:
			markers.draw_string(FONT, chest - Vector2(23, 23), "E LOOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, rune)
	if active and is_instance_valid(hero):
		for stair in [up, down]:
			if hero.position.distance_to(stair) < 45:
				var label := "E UP" if (stair == up) != mountain else "E DOWN"
				if (stair == up and level == 1) or (stair == down and level == FLOORS):
					label = "E EXIT"
				if bonus_room:
					label = "E RETURN"
				markers.draw_rect(Rect2(stair - Vector2(29, 42), Vector2(58, 15)), Color("#202b38"))
				markers.draw_string(FONT, stair - Vector2(23, 31), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#e6bc76"))

func _process(_delta: float) -> void:
	if not active or not is_instance_valid(hero):
		return
	var next := 0
	if not bonus_room and hero.position.distance_to(secret_door) < 44:
		next = 4
	elif (level == FLOORS or bonus_room) and not treasure_claimed and hero.position.distance_to(chest) < 42:
		next = 3
	elif hero.position.distance_to(up) < 45:
		next = 1
	elif hero.position.distance_to(down) < 45:
		next = 2
	if next != prompt_state:
		prompt_state = next
		markers.queue_redraw()
