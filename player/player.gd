extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal player_defeated
signal attack_started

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
	set_gear(weapon, armor, accessory)
	if max_health > old_max:
		heal(max_health - old_max)

func set_gear(new_weapon: Dictionary, new_armor: Dictionary, new_accessory: Dictionary) -> void:
	weapon = new_weapon
	armor = new_armor
	accessory = new_accessory
	attack_bonus = int(weapon.get("bonus", 0)) + int(progression.stats[Stat.POWER])
	speed_bonus = int(accessory.get("speed", 0)) + 6 * int(progression.stats[Stat.HASTE])
	var capacity := MAX_HEALTH + int(armor.get("hp", 0)) + int(progression.stats[Stat.VIGOR])
	if max_health != capacity:
		max_health = capacity
		health = mini(health, max_health)
		health_changed.emit(health, max_health)
	queue_redraw()

func _physics_process(delta: float) -> void:
	idle_time += delta
	for i in progression.cooldowns.size():
		progression.cooldowns[i] = maxf(0.0, progression.cooldowns[i] - delta)
	blessing_time = maxf(0.0, blessing_time - delta)
	spin_time = maxf(0.0, spin_time - delta)
	if echo_time > 0.0:
		echo_time = maxf(0.0, echo_time - delta)
		if echo_time == 0.0:
			_cyclone()
	attack_left = maxf(0.0, attack_left - delta)
	if attack_left > 0.0 and attack_left <= ATTACK_DURATION * 0.57 and not strike_applied:
		strike_applied = true
		_apply_strike()
	invulnerable_left = maxf(0.0, invulnerable_left - delta)
	# Keep the outfit readable while the character is protected.
	self_modulate.a = 0.58 if invulnerable_left > 0.0 and int(invulnerable_left * 16.0) % 2 == 0 else 1.0
	if health <= 0:
		velocity = Vector2.ZERO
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
	running = moving and Input.is_key_pressed(KEY_SHIFT)
	var speed := (RUN_SPEED if running else SPEED) + speed_bonus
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
	attack_left = ATTACK_DURATION
	strike_applied = false
	attack_started.emit()

func _apply_strike() -> void:
	var reach := ATTACK_REACH + (12.0 if progression.skills[Skill.LONG_EDGE] else 0.0)
	_hit_enemies(reach, 1 + attack_bonus, true)

func _hit_enemies(reach: float, damage: int, directional: bool, dashing := false) -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy is Node2D or enemy.is_queued_for_deletion():
			continue
		var offset: Vector2 = enemy.global_position - global_position
		if offset.length_squared() > reach * reach or not enemy.has_method("take_damage"):
			continue
		if directional and offset.length_squared() >= 1.0 and facing.dot(offset.normalized()) <= -0.15:
			continue
		if dashing and dash_hits.has(enemy.get_instance_id()):
			continue
		var ray := PhysicsRayQueryParameters2D.create(global_position, enemy.global_position, 2)
		if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		if dashing:
			dash_hits[enemy.get_instance_id()] = true
		enemy.take_damage(damage, facing if dashing else offset.normalized())

func activate_skill(key: int) -> bool:
	if health <= 0 or dash_time > 0.0 or not is_physics_processing():
		return false
	if key == KEY_F and progression.skills[Skill.CYCLONE] and cyclone_left <= 0.0:
		progression.cooldowns[0] = PROGRESSION.COOLDOWNS[0]
		_cyclone()
		if progression.skills[Skill.AFTERSHOCK]:
			echo_time = 0.4
		return true
	if key == KEY_R and progression.skills[Skill.SLIPSTREAM] and dash_left <= 0.0:
		progression.cooldowns[1] = PROGRESSION.COOLDOWNS[1]
		dash_time = DASH_TIME
		dash_hits.clear()
		attack_left = 0.0
		velocity = Vector2.ZERO
		invulnerable_left = maxf(invulnerable_left, 0.32)
		attack_started.emit()
		return true
	return false

func _cyclone() -> void:
	spin_time = 0.32
	attack_started.emit()
	_hit_enemies(CYCLONE_REACH, 3 + attack_bonus, false)
	queue_redraw()

func on_kill() -> void:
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
	if dash_time > 0.0:
		for i in range(-2, 3):
			var start := Vector2(0, -6) + facing.orthogonal() * i * 5
			var tail := start - facing * (37 - absi(i) * 9)
			draw_line(start, tail, Color("#6fe8dfaa"), 3)
			draw_line(start, tail.lerp(start, 0.4), Color("#e0fff3"), 1)
	HERO_ART.draw_hero(self, facing, walk_time, idle_time, moving, attack_left > 0.0, weapon, armor, accessory)
	if attack_left > 0.0:
		if progression.skills[Skill.LONG_EDGE]:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 1.34)
		HERO_ART.draw_swing(self, facing, 1.0 - attack_left / ATTACK_DURATION, weapon)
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
