extends CharacterBody2D

signal defeated
signal damaged
signal cast_requested(origin: Vector2, direction: Vector2)

enum Species { SLIME, PROWLER, WISP, WARDEN, MOTH, BLOOM, CRAB, SHADE, EMBER_KNIGHT, REEF_TITAN, VEIL_QUEEN, SUNBREAKER, ABYSS_SENTINEL, STORM_ORACLE }
const ON_SCREEN := preload("res://effects/on_screen.gd")
const SPECIES_COUNT := 8
const BASE_HP := [3, 4, 3, 7, 3, 5, 5, 4, 20, 24, 18, 46, 54, 40]
const LEVEL_CAP := 36
const FLANK_LEVEL := 6
const LEAD_LEVEL := 12
const REPOSITION_LEVEL := 20
const TACTICS_LEVEL := 24
const FIRST_LORD := Species.SUNBREAKER
const TOTAL_SPECIES := 14
const LORD := preload("res://enemies/dungeon_lord.gd")
var lord
const BOSS_NAMES := ["EMBER KNIGHT", "REEF TITAN", "VEIL QUEEN", "SUNBREAKER", "ABYSS SENTINEL", "STORM ORACLE"]
const BOSS_TINTS := [Color("#ff915f"), Color("#62e2ce"), Color("#d7a2ff"), Color("#ffbe49"), Color("#4ebae9"), Color("#f472c0")]
const BOSS_ART := preload("res://enemies/boss_art.gd")
const CHARGE_SPEED := 250.0
const CHARGE_TIME := 0.46
const SLAM_RADIUS := 55.0
const ART := preload("res://enemies/monster_art.gd")
@export_enum("Slime", "Briar Prowler", "Gloam Wisp", "Stone Warden", "Moon Moth", "Thorn Bloom", "Tide Pincer", "Echo Shade", "Ember Knight", "Reef Titan", "Veil Queen", "Sunbreaker", "Abyss Sentinel", "Storm Oracle") var species: int = Species.SLIME
var charge_connected := false
var level := 1
var melee_damage := 1
var bolt_damage := 1
var _scaled_hp := 0
var _remaining := 1.0
var max_health := 3
var health := 3
var target: Node2D
var attack_timer := 0.0
var hurt_timer := 0.0
var number_timer := 0.0
var last_damage := 0
var knockback := Vector2.ZERO
var age := 0.0
var ai_state := "hunt"
var state_left := 0.0
var aim_dir := Vector2.DOWN
var flank_sign := 1.0
var windup_time := 0.0
var fan_angles: Array[float] = []

func _ready() -> void:
	max_health = BASE_HP[species]
	melee_damage = 2 if species >= SPECIES_COUNT else 1
	if species >= FIRST_LORD:
		lord = LORD.new()
	health = max_health
	flank_sign = 1.0 if int(position.x + position.y) % 2 == 0 else -1.0
	add_to_group("enemies")

static func hp_at(species_id: int, rank: int) -> int:
	var base: int = BASE_HP[species_id]
	var growth := base * 0.045 + (0.13 if species_id < SPECIES_COUNT else 0.0)
	return base + roundi((clampi(rank, 1, LEVEL_CAP) - 1) * growth)

func scale_to(encounter_level: int) -> void:
	var next := clampi(encounter_level, 1, LEVEL_CAP)
	if level == next or health <= 0 or is_queued_for_deletion():
		return
	# Keep the exact pre-rounding fraction across successive class changes.
	# Applied damage and restored HP invalidate the previous estimate.
	if health != _scaled_hp:
		_remaining = float(health) / max_health
	level = next
	max_health = hp_at(species, level)
	health = max_health if _remaining >= 1.0 else clampi(roundi(_remaining * max_health), 1, max_health - 1)
	# Avoid pushing a raging boss out of phase two on an odd HP total.
	if species >= SPECIES_COUNT and _remaining <= 0.5:
		health = mini(health, max_health / 2)
	_scaled_hp = health
	bolt_damage = 1 + int(level >= 14)
	melee_damage = 2 + int(level >= 12) + int(level >= 28) if species >= SPECIES_COUNT else bolt_damage
	queue_redraw()

# Aim once before the windup. A player can still dodge by changing direction.
func anticipated_offset(offset: Vector2) -> Vector2:
	if level < LEAD_LEVEL or not target is CharacterBody2D:
		return offset
	var lead := lerpf(0.10, 0.32, float(level - LEAD_LEVEL) / (LEVEL_CAP - LEAD_LEVEL))
	var predicted: Vector2 = offset + (target.velocity * lead).limit_length(minf(36.0, offset.length() * 0.5))
	return predicted if _can_see(global_position + predicted) else offset

func _physics_process(delta: float) -> void:
	age += delta
	attack_timer = maxf(0.0, attack_timer - delta)
	hurt_timer = maxf(0.0, hurt_timer - delta)
	number_timer = maxf(0.0, number_timer - delta)
	state_left = maxf(0.0, state_left - delta)
	if not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as Node2D
	var desired := Vector2.ZERO
	if is_instance_valid(target):
		var offset := target.global_position - global_position
		var distance := offset.length()
		var toward := offset.normalized()
		match species:
			Species.SUNBREAKER, Species.ABYSS_SENTINEL, Species.STORM_ORACLE:
				desired = lord.motion(self, distance, toward)
			Species.EMBER_KNIGHT, Species.REEF_TITAN, Species.VEIL_QUEEN:
				desired = _boss_motion(distance, toward)
			Species.SLIME:
				if ai_state == "windup":
					if state_left <= 0:
						ai_state = "lunge"
						state_left = 0.23
				elif ai_state == "lunge":
					desired = aim_dir * 100.0
					if distance < 22:
						target.call("take_damage", melee_damage, aim_dir)
					if state_left <= 0:
						ai_state = "recover"
						state_left = 0.5
						attack_timer = 1.3
				elif ai_state == "recover":
					if state_left <= 0:
						ai_state = "hunt"
				elif distance <= 27 and attack_timer <= 0:
					ai_state = "windup"
					state_left = 0.5
					aim_dir = anticipated_offset(offset).normalized()
				elif distance < 145 and distance > 15:
					desired = toward * 43.0
			Species.PROWLER:
				if ai_state == "windup":
					if state_left <= 0:
						ai_state = "lunge"
						state_left = 0.28
				elif ai_state == "lunge":
					desired = aim_dir * 135.0
					if distance < 22:
						target.call("take_damage", melee_damage, aim_dir)
					if state_left <= 0:
						ai_state = "recover"
						state_left = 0.45
						attack_timer = 0.95
				elif ai_state == "recover":
					if state_left <= 0:
						ai_state = "hunt"
				elif distance <= 30 and attack_timer <= 0:
					ai_state = "windup"
					state_left = 0.38
					aim_dir = anticipated_offset(offset).normalized()
				elif distance < 240 and distance > 18:
					var flank := target.global_position + toward.orthogonal() * flank_sign * 65.0
					var goal := flank if distance > 75 else target.global_position
					if level >= FLANK_LEVEL and distance > 75 and test_move(global_transform, global_position.direction_to(flank) * 24.0):
						goal = target.global_position - toward.orthogonal() * flank_sign * 65.0
					desired = _steer((goal - global_position).normalized(), 68.0)
			Species.WISP:
				if ai_state == "windup":
					if state_left <= 0:
						cast_requested.emit(global_position, aim_dir)
						ai_state = "hunt"
						attack_timer = 2.8
				elif distance < 220:
					if distance < 100:
						desired = _steer(-toward, 52.0)
					elif distance > 160:
						desired = _steer(toward, 52.0)
					else:
						desired = _steer(toward.orthogonal() * flank_sign, 42.0)
					if attack_timer <= 0 and _can_see(target.global_position):
						ai_state = "windup"
						state_left = 0.85
						aim_dir = anticipated_offset(offset).normalized()
						desired = Vector2.ZERO
			Species.WARDEN:
				if ai_state == "windup":
					if state_left <= 0:
						ai_state = "charge"
						state_left = 0.7
				elif ai_state == "charge":
					desired = aim_dir * 145.0
					if state_left <= 0:
						ai_state = "recover"
						state_left = 1.3
						desired = Vector2.ZERO
				elif ai_state == "recover":
					if state_left <= 0:
						ai_state = "hunt"
						attack_timer = 1.5
				elif distance < 220:
					desired = _steer(toward, 32.0) if distance > 35 else Vector2.ZERO
					if level >= FLANK_LEVEL and distance <= 35 and attack_timer > 0.4:
						desired = _steer(-toward, 35.0)
					if attack_timer <= 0 and distance >= 35 and distance < 125 and _can_see(target.global_position):
						ai_state = "windup"
						state_left = 0.9
						aim_dir = anticipated_offset(offset).normalized()
						desired = Vector2.ZERO
				_contact(distance, toward, 1.4)
			Species.MOTH:
				if ai_state == "windup":
					if state_left <= 0:
						ai_state = "lunge"
						state_left = 0.38
				elif ai_state == "lunge":
					desired = aim_dir * 155.0
					if distance < 23:
						target.call("take_damage", melee_damage, aim_dir)
					if state_left <= 0:
						ai_state = "recover"
						state_left = 0.7
				elif ai_state == "recover":
					if state_left <= 0:
						ai_state = "hunt"
						attack_timer = 1.3
				elif distance < 190:
					var orbit := toward.orthogonal() * flank_sign
					desired = _steer((orbit + toward * (0.8 if distance > 65 else -0.5)).normalized(), 72.0)
					if distance < 90 and attack_timer <= 0 and _can_see(target.global_position):
						ai_state = "windup"
						state_left = 0.65
						aim_dir = anticipated_offset(offset).normalized()
			Species.BLOOM:
				if ai_state == "windup":
					if state_left <= 0:
						for spread in [-0.38, 0.0, 0.38]:
							cast_requested.emit(global_position, aim_dir.rotated(spread))
						ai_state = "recover"
						state_left = 1.2
				elif ai_state == "recover":
					if state_left <= 0:
						ai_state = "hunt"
						attack_timer = 1.4
				elif distance < 175 and attack_timer <= 0 and _can_see(target.global_position):
					ai_state = "windup"
					state_left = 1.1
					aim_dir = anticipated_offset(offset).normalized()
			Species.CRAB:
				if ai_state == "windup":
					if state_left <= 0:
						ai_state = "lunge"
						state_left = 0.3
				elif ai_state == "lunge":
					desired = aim_dir * 120.0
					if distance < 25:
						target.call("take_damage", melee_damage, aim_dir)
					if state_left <= 0:
						ai_state = "recover"
						state_left = 0.85
				elif ai_state == "recover":
					if state_left <= 0:
						ai_state = "hunt"
						attack_timer = 1.1
				elif distance < 190:
					if distance < 55 and attack_timer <= 0:
						ai_state = "windup"
						state_left = 0.65
						aim_dir = anticipated_offset(offset).normalized()
					else:
						desired = _steer((toward * 0.6 + toward.orthogonal() * flank_sign).normalized(), 58.0)
			Species.SHADE:
				if ai_state == "windup":
					if state_left <= 0:
						var hop := aim_dir * 65.0
						if not test_move(global_transform, hop):
							global_position += hop
						ai_state = "recover"
						state_left = 1.3
				elif ai_state == "recover":
					if state_left <= 0:
						ai_state = "hunt"
						attack_timer = 1.4
				elif distance < 180:
					if distance > 30 and distance < 110 and attack_timer <= 0 and _can_see(target.global_position):
						ai_state = "windup"
						state_left = 0.75
						aim_dir = toward.orthogonal() * flank_sign * 0.7 + toward * 0.7
						aim_dir = aim_dir.normalized()
					else:
						desired = _steer(toward, 38.0)
				_contact(distance, toward, 1.5)
		# Veterans disengage between attacks instead of idling at sword range.
		if level >= REPOSITION_LEVEL and ai_state == "recover" and state_left > 0.15 and distance < 95:
			if species in [Species.PROWLER, Species.MOTH, Species.CRAB, Species.SHADE, Species.VEIL_QUEEN]:
				desired = _steer((-toward + toward.orthogonal() * flank_sign).normalized(), 44.0)
	velocity = desired + knockback
	knockback = knockback.move_toward(Vector2.ZERO, 420.0 * delta)
	move_and_slide()
	if ai_state == "charge" and get_slide_collision_count() > 0:
		ai_state = "recover"
		state_left = 1.3
	if ON_SCREEN.near_view(self):
		queue_redraw()

func _boss_motion(distance: float, toward: Vector2) -> Vector2:
	var enraged := health * 2 <= max_health
	match ai_state:
		"windup":
			if state_left <= 0.0:
				match species:
					Species.EMBER_KNIGHT:
						charge_connected = false
						ai_state = "charge"
						state_left = CHARGE_TIME
					Species.REEF_TITAN:
						ai_state = "slam"
						state_left = 0.24
						if distance <= SLAM_RADIUS and _can_see(target.global_position):
							target.call("take_damage", melee_damage, toward)
					Species.VEIL_QUEEN:
						for angle in fan_angles:
							cast_requested.emit(global_position, aim_dir.rotated(angle))
						ai_state = "recover"
						state_left = 1.0
						flank_sign *= -1.0
			return Vector2.ZERO
		"charge":
			if not charge_connected and distance <= 23.0 and _can_see(target.global_position):
				charge_connected = true
				target.call("take_damage", melee_damage, aim_dir)
			if state_left > 0.0:
				return aim_dir * CHARGE_SPEED
			ai_state = "recover"
			state_left = 1.3
			return Vector2.ZERO
		"slam":
			if state_left <= 0.0:
				ai_state = "recover"
				state_left = 1.1
			return Vector2.ZERO
		"recover":
			if state_left <= 0.0:
				ai_state = "hunt"
				attack_timer = 0.18 if enraged else 0.55
			return Vector2.ZERO
	if distance > (265.0 if level >= REPOSITION_LEVEL else 205.0):
		return Vector2.ZERO
	var reach := 122.0
	var delay := 0.84
	if species == Species.REEF_TITAN:
		reach = 43.0
		delay = 1.0
	elif species == Species.VEIL_QUEEN:
		reach = 180.0
		delay = 0.92
	if distance <= reach and attack_timer <= 0.0 and _can_see(target.global_position):
		ai_state = "windup"
		aim_dir = anticipated_offset(toward * distance).normalized() if not toward.is_zero_approx() else Vector2.DOWN
		windup_time = delay * (0.78 if enraged else 1.0)
		state_left = windup_time
		if species == Species.VEIL_QUEEN:
			fan_angles.assign([-0.64, -0.32, 0.0, 0.32, 0.64] if enraged else [-0.38, 0.0, 0.38])
		return Vector2.ZERO
	if species == Species.VEIL_QUEEN and distance < 125.0:
		var orbit := toward.orthogonal() * flank_sign - toward * (0.7 if distance < 64.0 else 0.0)
		return _steer(orbit.normalized(), 57.0)
	return _steer(toward, 69.0 if enraged else 54.0) if distance > 26.0 else Vector2.ZERO

func _contact(distance: float, toward: Vector2, cooldown: float) -> void:
	if distance <= 20 and attack_timer <= 0 and target.has_method("take_damage"):
		target.call("take_damage", melee_damage, toward)
		attack_timer = cooldown

func _can_see(point: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(global_position, point, 2)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func _steer(direction: Vector2, speed: float) -> Vector2:
	if direction.is_zero_approx():
		return Vector2.ZERO
	var separation := Vector2.ZERO
	for other in get_tree().get_nodes_in_group("enemies"):
		if other == self or not is_instance_valid(other):
			continue
		var diff: Vector2 = global_position - other.global_position
		if diff.length_squared() < 32.0 * 32.0 and diff.length_squared() > 0.1:
			separation += diff.normalized() * (1.0 - diff.length() / 32.0)
	var heading := (direction + separation * 1.4).normalized()
	if not test_move(global_transform, heading * 12.0):
		return heading * speed
	for angle in [0.65, -0.65, 1.25, -1.25, 1.8, -1.8]:
		var alternative := heading.rotated(angle * flank_sign)
		if not test_move(global_transform, alternative * 12.0):
			return alternative * speed
	return Vector2.ZERO

func take_damage(amount: int, direction: Vector2 = Vector2.ZERO) -> void:
	if health <= 0:
		return
	health -= amount
	last_damage = amount
	number_timer = 0.55
	damaged.emit()
	hurt_timer = 0.16
	knockback = direction.normalized() * (65.0 if species == Species.WARDEN else 105.0)
	if level >= FLANK_LEVEL and species in [Species.PROWLER, Species.MOTH, Species.WISP, Species.CRAB, Species.SHADE]:
		flank_sign *= -1.0
	if species >= SPECIES_COUNT:
		# Do not displace a boss after it has marked an attack on the ground.
		knockback = Vector2.ZERO
	if health <= 0:
		defeated.emit()
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	if species >= SPECIES_COUNT:
		var index := species - SPECIES_COUNT
		var title := "L%d %s" % [level, BOSS_NAMES[index]]
		if lord:
			lord.draw(self, title, BOSS_TINTS[index])
			return
		BOSS_ART.draw_boss(self, index, title, BOSS_TINTS[index])
		return
	ART.draw_species(self, species, age, ai_state, aim_dir, hurt_timer > 0)
	if ai_state == "windup":
		var pulse := int(age * 12.0) % 2
		var mark := Vector2(0, -25 - pulse * 2)
		draw_rect(Rect2(mark.x - 2, mark.y, 4, 6), Color("#ffcf77"))
		draw_rect(Rect2(mark.x - 2, mark.y + 7, 4, 2), Color("#ffcf77"))
	elif ai_state == "lunge" or ai_state == "charge":
		for i in range(1, 5):
			var trail := (-aim_dir * float(i * 5) + Vector2(0, 3)).round()
			draw_rect(Rect2(trail, Vector2(3, 2)), Color("#ffcf7780"))
	elif ai_state == "recover":
		draw_rect(Rect2(-4, 11, 8, 2), Color("#8ba5b480"))
	if health < max_health or ai_state == "windup":
		var label := "L%d" % level
		var left := -14 - label.length() * 6
		draw_rect(Rect2(left - 1, -24, label.length() * 6 + 1, 10), Color("#181933e8"))
		draw_string(BOSS_ART.FONT, Vector2(left, -15), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, BOSS_ART.LIGHT)
		draw_rect(Rect2(-12, -20, 24, 3), Color("#242746"))
		draw_rect(Rect2(-11, -19, 22.0 * float(health) / max_health, 1), Color("#ff819b"))
	if number_timer > 0:
		var rise := int((0.55 - number_timer) * 18)
		draw_string(preload("res://art/pixel.fnt"), Vector2(-3, -23 - rise), str(last_damage), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#fff0b4"))
