extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal player_defeated
signal attack_started

const ARTS := preload("res://player/class_arts.gd")
const Role := ARTS.Role
const LOADOUT := preload("res://player/loadout_art.gd")
const HOSTILE_BOLT := preload("res://enemies/wisp_bolt.gd")
const ARROW := preload("res://player/arrow.gd")
const HERO_ART := preload("res://player/hero_art.gd")
const PROGRESSION := preload("res://player/progression.gd")
const Skill := PROGRESSION.Skill
const Stat := PROGRESSION.Stat
const SPEED := 112.0
const RUN_SPEED := 170.0
const MAX_HEALTH := 6
const ATTACK_DURATION := 0.36
const ATTACK_REACH := 36.0
const CYCLONE_REACH := 54.0
const DASH_TIME := 0.16
const DASH_SPEED := 450.0
var progression := PROGRESSION.new()
var class_id := -1
var arts := ARTS.new()
var art_left: float:
	get: return progression.art_cooldown
	set(value): progression.art_cooldown = value
var dispel_left: float:
	get: return progression.dispel_cd
var cyclone_left: float:
	get: return progression.cooldowns[0]
var dash_left: float:
	get: return progression.cooldowns[1]
var phoenix_left: float:
	get: return progression.cooldowns[2]
var dash_time := 0.0
var dash_hits := {}
var echo_time := 0.0
var spin_time := 0.0
var blessing_time := 0.0
var blessing_color := Color.WHITE
var strike_applied := false
var health := MAX_HEALTH
var max_health := MAX_HEALTH
var attack_bonus := 0
var speed_bonus := 0
var weapon: Dictionary = {}
var armor: Dictionary = {}
var accessory: Dictionary = {}
var shield: Dictionary = {}
var guard := 0.0
var guard_delay := 0.0
var blocking := false
var heavy_guard := false
var buff_kind := ""
var buff_left := 0.0
var kind := "sword"
var projectile_root: Node2D:
	set(value):
		if projectile_root != value:
			arts.active = 0.0
			arts.flash = 0.0
			arts.follow_up = 0.0
			repeat_left = 0.0
		projectile_root = value
var ranged := false
var attack_duration := ATTACK_DURATION
var repeat_left := 0.0
var facing := Vector2.DOWN
var attack_left := 0.0
var invulnerable_left := 0.0
var walk_time := 0.0
var idle_time := 0.0
var moving := false
var running := false
var suppress_menu_attack := false

func _init() -> void:
	progression.changed.connect(_on_progression_changed)

func _ready() -> void:
	health_changed.emit(health, max_health)

func _on_progression_changed() -> void:
	var old_max := max_health
	set_gear(weapon, armor, accessory, shield)
	if max_health > old_max:
		heal(max_health - old_max)

func set_class(id: int) -> void:
	class_id = id
	arts = ARTS.new()
	art_left = 0.0
	blocking = false
	dash_hits.clear()
	dash_time = 0.0
	attack_left = 0.0
	spin_time = 0.0
	echo_time = 0.0
	repeat_left = 0.0
	set_gear(weapon, armor, accessory, shield)

func _has(role: int, index: int) -> bool:
	return class_id == role and progression.mastery[index]

func set_gear(new_weapon: Dictionary, new_armor: Dictionary, new_accessory: Dictionary, new_shield: Dictionary = {}) -> void:
	if weapon != new_weapon or shield != new_shield:
		repeat_left = 0.0
		attack_left = 0.0
		blocking = false
	if shield != new_shield:
		var capacity := float(new_shield.get("guard", 0))
		guard = capacity if guard_delay <= 0.0 else minf(guard, capacity)
	shield = new_shield
	weapon = new_weapon
	armor = new_armor
	accessory = new_accessory
	attack_bonus = int(weapon.get("bonus", 0)) + int(progression.stats[Stat.POWER])
	speed_bonus = int(accessory.get("speed", 0)) + 6 * int(progression.stats[Stat.HASTE])
	speed_bonus += int(armor.get("speed", 0)) + int(weapon.get("speed", 0))
	kind = weapon.get("kind", "sword")
	ranged = kind in ["bow", "crossbow", "repeater"]
	heavy_guard = not shield.is_empty() and (armor.get("hp", 0) >= 2 or shield.get("guard", 0) >= 5)
	if class_id >= 0:
		heavy_guard = class_id == Role.BULWARK
	if _has(Role.DUELIST, 3):
		speed_bonus += 14
	if _has(Role.BULWARK, 3):
		speed_bonus += 12
	attack_duration = ATTACK_DURATION
	match kind:
		"greatsword":
			attack_duration = 0.85 if class_id == Role.SLAYER else 0.68
			speed_bonus -= 18
		"bow":
			attack_duration = 0.45
		"crossbow":
			attack_duration = 0.8075 if _has(Role.ARBALIST, 4) else 0.95
			speed_bonus -= 18
		"repeater":
			attack_duration = 0.46 if class_id == Role.RANGER else 0.62
			speed_bonus -= 6
		_:
			if not shield.is_empty():
				attack_duration = 0.50 if heavy_guard else 0.42
				speed_bonus -= 22 if heavy_guard else 8
	if buff_kind == "might":
		attack_bonus += 2
	elif buff_kind == "haste":
		speed_bonus += 30
	var capacity := MAX_HEALTH + int(armor.get("hp", 0)) + int(progression.stats[Stat.VIGOR])
	if max_health != capacity:
		max_health = capacity
		health = mini(health, max_health)
		health_changed.emit(health, max_health)
	queue_redraw()

func apply_buff(effect: String, duration: float) -> void:
	buff_left = maxf(0.0, duration)
	buff_kind = effect if buff_left > 0 else ""
	set_gear(weapon, armor, accessory, shield)

func _update_guard(delta: float) -> void:
	guard_delay = maxf(0.0, guard_delay - delta)
	var held := Input.is_physical_key_pressed(KEY_B) or Input.is_key_pressed(KEY_CTRL)
	blocking = held and guard >= 1.0 and attack_left <= 0 and dash_time <= 0 and not shield.is_empty()
	if (not blocking or _has(Role.BULWARK, 4)) and guard_delay == 0.0:
		guard = minf(shield.get("guard", 0), guard + delta * (2.5 if _has(Role.GUARD, 3) else 1.5))

func _physics_process(delta: float) -> void:
	art_left = maxf(0.0, art_left - delta)
	progression.dispel_cd = maxf(0.0, dispel_left - delta)
	if buff_left > 0.0:
		buff_left = maxf(0.0, buff_left - delta)
		if buff_left == 0.0:
			apply_buff("", 0.0)
	_update_guard(delta)
	if repeat_left > 0.0:
		repeat_left = maxf(0.0, repeat_left - delta)
		if repeat_left == 0.0:
			_fire(false, true)
	idle_time += delta
	for i in progression.cooldowns.size():
		progression.cooldowns[i] = maxf(0.0, progression.cooldowns[i] - delta)
	blessing_time = maxf(0.0, blessing_time - delta)
	spin_time = maxf(0.0, spin_time - delta)
	if echo_time > 0.0:
		echo_time = maxf(0.0, echo_time - delta)
		if echo_time == 0.0:
			_cyclone()
	var swing_pending := attack_left > 0.0
	attack_left = maxf(0.0, attack_left - delta)
	if attack_left <= attack_duration * 0.57 and not strike_applied and swing_pending:
		strike_applied = true
		_apply_strike()
	invulnerable_left = maxf(0.0, invulnerable_left - delta)
	# Keep the outfit readable while the character is protected.
	self_modulate.a = 0.58 if invulnerable_left > 0.0 and int(invulnerable_left * 16.0) % 2 == 0 else 1.0
	if health <= 0:
		arts.active = 0.0
		velocity = Vector2.ZERO
		return
	if arts.tick(self, delta):
		return
	if dash_time > 0.0:
		# Use body motion so a dash stops at walls and coastlines.
		var motion := facing * DASH_SPEED * minf(delta, dash_time)
		var collision := move_and_collide(motion)
		dash_time = 0.0 if collision else maxf(0.0, dash_time - delta)
		if progression.skills[Skill.RAZOR_WIND]:
			_hit_enemies(19.0, 1 + attack_bonus, false, true)
		queue_redraw()
		return
	var axis := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var wasd := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	)
	if wasd.length_squared() > 0.0:
		axis = wasd.normalized()
	if axis.length_squared() > 0.0 and attack_left <= 0.0:
		facing = Vector2.RIGHT if absf(axis.x) > absf(axis.y) and axis.x > 0 else Vector2.LEFT if absf(axis.x) > absf(axis.y) else Vector2.DOWN if axis.y > 0 else Vector2.UP
	moving = axis.length_squared() > 0.0 and attack_left <= 0.0
	running = moving and not blocking and Input.is_key_pressed(KEY_SHIFT)
	var speed := (RUN_SPEED if running else SPEED) + speed_bonus
	if _has(Role.RANGER, 6) and arts.active > 0 and not arts.triggered:
		speed += 18
	if blocking:
		speed *= 0.80 if _has(Role.GUARD, 5) else 0.45
	if moving:
		walk_time += delta * speed / 15.0
	velocity = axis * speed if moving else Vector2.ZERO
	move_and_slide()
	if suppress_menu_attack:
		suppress_menu_attack = Input.is_key_pressed(KEY_SPACE) or Input.is_action_pressed("ui_accept")
	elif attack_left <= 0.0 and (Input.is_physical_key_pressed(KEY_J) or Input.is_key_pressed(KEY_SPACE) or Input.is_action_just_pressed("ui_accept")):
		_start_attack()
	queue_redraw()

func _start_attack() -> void:
	if blocking:
		return
	attack_left = attack_duration
	strike_applied = false
	attack_started.emit()

func _apply_strike() -> void:
	if ranged:
		_fire()
		if kind == "repeater":
			repeat_left = 0.07 if _has(Role.RANGER, 3) else 0.14
		return
	var damage := 1 + attack_bonus
	if _has(Role.DUELIST, 5):
		arts.swings = (arts.swings + 1) % 3
		if arts.swings == 0:
			damage += 3
	if _has(Role.SLAYER, 5) and health * 2 <= max_health:
		damage += 3
	var reach := _melee_reach()
	var directional := true
	if arts.follow_up > 0:
		arts.follow_up = 0
		match class_id:
			Role.DUELIST:
				_hit_enemies(reach, damage, true)
			Role.GUARD:
				reach += 18
				if progression.mastery[8]:
					damage += 3
					directional = false
			Role.SLAYER:
				directional = false
	_hit_enemies(reach, damage, directional)

func _melee_reach() -> float:
	var extra := 9.0 if _has(Role.DUELIST, 4) else 12.0 if _has(Role.SLAYER, 4) else 0.0
	return ATTACK_REACH + extra + (16.0 if kind == "greatsword" else 0.0) + (12.0 if progression.skills[Skill.LONG_EDGE] else 0.0)

func _fire(fan := false, second := false, special := false) -> void:
	var reach := 220.0 + (90.0 if progression.skills[Skill.LONG_EDGE] else 0.0)
	var siege := special and class_id == Role.ARBALIST
	var empowered := not fan and not special and arts.follow_up > 0
	if empowered:
		if class_id == Role.ARCHER and progression.mastery[7]:
			fan = true
		if class_id == Role.ARBALIST:
			reach += 100
		if class_id != Role.RANGER or second:
			arts.follow_up = 0
	if siege:
		reach += 120 if _has(Role.ARBALIST, 0) else 0
	if _has(Role.ARCHER, 3):
		reach += 70
	var aim := facing
	var nearest := reach
	var field: Node = projectile_root if is_instance_valid(projectile_root) else null
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.is_queued_for_deletion():
			continue
		if not field:
			field = enemy.get_parent()
		var offset: Vector2 = enemy.global_position - global_position
		if offset.length() >= nearest or facing.dot(offset.normalized()) < 0.707:
			continue
		var sight := PhysicsRayQueryParameters2D.create(global_position, enemy.global_position, 2)
		if get_world_2d().direct_space_state.intersect_ray(sight).is_empty():
			nearest = offset.length()
			aim = offset.normalized()
	if not field:
		return
	var angles := [-0.32, 0.0, 0.32] if fan else [0.0]
	if special and _has(Role.ARCHER, 1):
		angles = [-0.64, -0.32, 0.0, 0.32, 0.64]
	for angle in angles:
		var shot := ARROW.new()
		shot.position = field.to_local(global_position) if field is Node2D else global_position
		shot.direction = aim.rotated(angle)
		shot.distance = reach
		shot.tint = weapon.get("color", Color.WHITE)
		shot.damage = 1 + attack_bonus
		if class_id == Role.RANGER:
			# Shared power scaling keeps two shots from doubling each upgrade.
			shot.damage = 1 + (floori(attack_bonus * 0.75) if second else ceili(attack_bonus * 0.75))
			if second and _has(Role.RANGER, 4):
				shot.damage += 1
		if _has(Role.ARCHER, 4):
			shot.hits += 1
		shot.long_shot = _has(Role.ARCHER, 5)
		if kind == "crossbow":
			shot.hits = 2
			shot.speed = 550.0 if _has(Role.ARBALIST, 3) else 430.0
			shot.escalating = _has(Role.ARBALIST, 5)
			if siege:
				shot.hits = 7 if _has(Role.ARBALIST, 1) else 4
				shot.damage += 10 if _has(Role.ARBALIST, 2) else 5
				shot.scale = Vector2(1.6, 1.6)
				shot.tint = Color("#ffd978")
		if empowered:
			match class_id:
				Role.ARCHER:
					shot.speed += 150
					if angle == 0.0 and progression.mastery[8]:
						shot.damage += 3
				Role.RANGER:
					shot.hits += 1
				Role.ARBALIST:
					if progression.mastery[8]:
						shot.damage += 3
		field.add_child(shot)

func _hit_enemies(reach: float, damage: int, directional: bool, dashing := false, center := Vector2.INF) -> int:
	var kills := 0
	if center == Vector2.INF:
		center = global_position
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy is Node2D or enemy.is_queued_for_deletion():
			continue
		var offset: Vector2 = enemy.global_position - center
		if offset.length_squared() > reach * reach or not enemy.has_method("take_damage"):
			continue
		if directional and offset.length_squared() >= 1.0 and facing.dot(offset.normalized()) <= -0.15:
			continue
		if dashing and dash_hits.has(enemy.get_instance_id()):
			continue
		var ray := PhysicsRayQueryParameters2D.create(center, enemy.global_position, 2)
		if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		if dashing:
			dash_hits[enemy.get_instance_id()] = true
		enemy.take_damage(damage, facing if dashing else offset.normalized())
		if enemy.is_queued_for_deletion():
			kills += 1
	return kills

func _dispel() -> bool:
	var cleared := false
	for bolt in get_tree().get_nodes_in_group("bolts"):
		if bolt is HOSTILE_BOLT and not bolt.spent and global_position.distance_to(bolt.global_position) <= 92:
			bolt.spent = true
			bolt.queue_free()
			cleared = true
	if not cleared:
		return false
	progression.dispel_cd = PROGRESSION.DISPEL_CD
	blessing_time = 0.3
	blessing_color = Color("#89bfff")
	if progression.skills[Skill.SHATTER]:
		_hit_enemies(92, 4, false)
	if progression.skills[Skill.RECLAIM]:
		art_left = maxf(0.0, art_left - 2.0)
	return true

func activate_skill(key: int) -> bool:
	if health <= 0 or dash_time > 0.0 or not is_physics_processing():
		return false
	if arts.active > 0.0 and class_id != Role.RANGER:
		return false
	if key == KEY_G and progression.skills[Skill.DISPEL] and dispel_left <= 0.0:
		return _dispel()
	if key == KEY_V and class_id >= 0 and art_left <= 0.0:
		arts.cast(self)
		return true
	if key == KEY_F and progression.skills[Skill.CYCLONE] and cyclone_left <= 0.0:
		progression.cooldowns[0] = PROGRESSION.COOLDOWNS[0]
		_cyclone()
		if progression.skills[Skill.AFTERSHOCK]:
			echo_time = 0.4
		return true
	if key == KEY_R and progression.skills[Skill.SLIPSTREAM] and dash_left <= 0.0:
		progression.cooldowns[1] = PROGRESSION.COOLDOWNS[1]
		dash_time = DASH_TIME
		repeat_left = 0.0
		blocking = false
		dash_hits.clear()
		attack_left = 0.0
		velocity = Vector2.ZERO
		invulnerable_left = maxf(invulnerable_left, 0.32)
		attack_started.emit()
		return true
	return false

func _cyclone() -> void:
	spin_time = 0.32
	if ranged:
		_fire(true)
	elif not shield.is_empty():
		guard = minf(shield.guard, guard + (2.0 if heavy_guard else 1.0))
	attack_started.emit()
	_hit_enemies(CYCLONE_REACH, 3 + attack_bonus, false)
	queue_redraw()

func on_kill() -> void:
	if _has(Role.SLAYER, 3):
		art_left = maxf(0.0, art_left - 1.0)
	if _has(Role.RANGER, 5):
		art_left = maxf(0.0, art_left - 1.5)
	if progression.skills[Skill.TAILWIND]:
		progression.cooldowns[1] = 0.0
	if progression.skills[Skill.SIPHON]:
		progression.siphon_kills = (progression.siphon_kills + 1) % 3
		if progression.siphon_kills == 0 and health < max_health:
			heal(1)
			blessing_time = 0.6
			blessing_color = Color("#84f3b1")

func heal(amount: int) -> void:
	if health <= 0 or amount <= 0:
		return
	health = mini(max_health, health + amount)
	health_changed.emit(health, max_health)

func take_damage(amount: int, _direction: Vector2 = Vector2.ZERO) -> void:
	if invulnerable_left > 0.0 or health <= 0:
		return
	if arts.intercept(self, amount):
		return
	if blocking and not shield.is_empty() and guard >= 1.0 and amount > 0:
		if _has(Role.GUARD, 4):
			art_left = maxf(0.0, art_left - 1.0)
		if _has(Role.BULWARK, 5):
			_hit_enemies(46.0, 2, false)
		guard = maxf(0.0, guard - maxi(1, amount - int(heavy_guard)))
		blocking = guard >= 1.0
		guard_delay = 1.0 if blocking else 2.0
		invulnerable_left = 0.32
		if not blocking and _has(Role.BULWARK, 7):
			invulnerable_left += 0.6
			if progression.mastery[8]:
				art_left = maxf(0.0, art_left - 3.0)
		blessing_time = 0.32
		blessing_color = Color("#98e8ea") if blocking else Color("#ff8c76")
		return
	health = maxi(0, health - amount)
	invulnerable_left = 1.3 if progression.skills[Skill.VEIL] else 0.8
	if health == 0 and progression.skills[Skill.PHOENIX] and phoenix_left <= 0.0:
		health = ceili(max_health * 0.5)
		progression.cooldowns[2] = PROGRESSION.COOLDOWNS[2]
		blessing_time = 0.6
		blessing_color = Color("#ffb35a")
	health_changed.emit(health, max_health)
	if health == 0:
		player_defeated.emit()

func _draw() -> void:
	arts.draw(self)
	if dash_time > 0.0:
		for i in range(-2, 3):
			var start := Vector2(0, -6) + facing.orthogonal() * i * 5
			var tail := start - facing * (37 - absi(i) * 9)
			draw_line(start, tail, Color("#6fe8dfaa"), 3)
			draw_line(start, tail.lerp(start, 0.4), Color("#e0fff3"), 1)
	LOADOUT.draw_hero(self, facing, walk_time, idle_time, moving, attack_left > 0.0, weapon, armor, accessory, Vector2.ZERO, 1, shield, blocking)
	if attack_left > 0.0 and not ranged:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * (_melee_reach() / ATTACK_REACH))
		HERO_ART.draw_swing(self, facing, 1.0 - attack_left / attack_duration, weapon)
		draw_set_transform(Vector2.ZERO)
	if spin_time > 0.0:
		_draw_cyclone()
	if blessing_time > 0.0:
		for i in 8:
			var phase := i * TAU / 8.0 + blessing_time * 4.0
			var p := Vector2(cos(phase) * 16, sin(phase) * 6 - 31 + 60 * blessing_time).round()
			draw_rect(Rect2(p - Vector2(2, 0), Vector2(5, 1)), blessing_color)
			draw_rect(Rect2(p - Vector2(0, 2), Vector2(1, 5)), blessing_color)

func _draw_cyclone() -> void:
	var phase := 1.0 - spin_time / 0.32
	var sweep := phase * TAU
	var tint: Color = weapon.get("color", Color("#7edfe8"))
	for i in 3:
		var angle := sweep + TAU * i / 3.0
		for j in 35:
			var fade := j / 35.0
			var radius := CYCLONE_REACH - fade * 18.0 - phase * 7.0
			var point := (Vector2.RIGHT.rotated(angle - fade * 1.9) * radius).round()
			var color := tint.lerp(Color.WHITE, 1.0 - fade)
			color.a = minf(1.0, spin_time * 10.0)
			draw_rect(Rect2(point, Vector2.ONE * (4 if j < 20 else 2)), color)
