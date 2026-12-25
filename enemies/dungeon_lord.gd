extends RefCounted

const ART := preload("res://enemies/boss_art.gd")
var turn := 0
var center := Vector2.ZERO
var outer := 0.0
var inner := 0.0

func motion(n, distance: float, toward: Vector2) -> Vector2:
	var rage: bool = n.health * 2 <= n.max_health
	if n.ai_state == "recover":
		if n.state_left <= 0:
			n.ai_state = "hunt"
			n.attack_timer = 0.25
		return Vector2.ZERO
	if n.ai_state == "windup":
		if n.state_left <= 0:
			var offset: Vector2 = n.target.global_position - n.global_position - center
			if outer > 0 and offset.length() >= inner and offset.length() <= outer and n._can_see(n.target.global_position):
				n.target.take_damage(n.melee_damage, n.aim_dir)
			for angle in n.fan_angles:
				n.cast_requested.emit(n.global_position, n.aim_dir.rotated(angle))
			n.ai_state = "recover"
			n.state_left = 0.88 if rage else 1.24
			turn += 1
		return Vector2.ZERO
	if distance > 330:
		return Vector2.ZERO
	var index: int = n.species - n.FIRST_LORD
	var reach: float = [118, 148, 260][index]
	if distance > reach or not n._can_see(n.target.global_position):
		return n._steer(toward, 88 if rage else 65)
	if n.attack_timer > 0:
		return n._steer(toward if index != 2 else toward.orthogonal(), 50)
	n.ai_state = "windup"
	n.windup_time = 0.88 if rage else 1.1
	n.state_left = n.windup_time
	var predicted: Vector2 = n.anticipated_offset(toward * distance)
	n.aim_dir = predicted.normalized() if not toward.is_zero_approx() else Vector2.DOWN
	n.fan_angles.clear()
	center = Vector2.ZERO
	inner = 0
	outer = 0
	# On the hardest floors choose attacks based on the hero's position.
	# The next two turns still follow the standard rotation.
	var adapt: bool = n.level >= n.TACTICS_LEVEL and turn % 3 == 0
	match index:
		0: # Sunbreaker marks a strike, then sweeps around itself.
			var sweep := distance < 65 if adapt else turn % 2 == 1
			outer = 76 if sweep else 47
			if not sweep:
				center = predicted.round()
			if rage:
				n.fan_angles.assign([-0.65, 0.65])
		1: # Sentinel alternates an outer ring with a close blast.
			var ring := distance >= 56 if adapt else turn % 2 == 0
			outer = 163 if ring else 65
			inner = 53 if ring else 0
			if rage:
				for i in 6:
					n.fan_angles.append(i * TAU / 6.0)
		2: # Oracle alternates a fan and a targeted storm.
			var fan := distance < 155 if adapt else turn % 2 == 0
			if fan:
				n.fan_angles.assign([-0.9, -0.45, 0.0, 0.45, 0.9])
			else:
				center = predicted.round()
				outer = 52
			if rage:
				n.fan_angles.append(-0.2)
				n.fan_angles.append(0.2)
	return Vector2.ZERO

func draw(n, title: String, tint: Color) -> void:
	var preparing: bool = n.ai_state == "windup"
	var rage: bool = n.health * 2 <= n.max_health
	if preparing or (n.ai_state == "recover" and n.state_left > (0.7 if rage else 1.06)):
		var c: Color = ART.DANGER if preparing else ART.LIGHT
		if outer > 0:
			n.draw_arc(center, (outer + inner) / 2, 0, TAU, 64, Color(c, 0.23), outer - inner)
			n.draw_circle(center, outer, c, false, 2)
			if inner:
				n.draw_circle(center, inner, c, false, 2)
			if preparing:
				n.draw_circle(center, lerpf(inner, outer, 1.0 - n.state_left / n.windup_time), ART.LIGHT, false, 1)
		for angle in n.fan_angles:
			n.draw_line(Vector2.ZERO, n.aim_dir.rotated(angle) * 195, Color(c, 0.75), 1)
	var palette := [ART.INK, tint.darkened(0.74), tint.darkened(0.44), tint, tint.lightened(0.5), ART.GOLD, ART.LIGHT]
	if n.hurt_timer > 0:
		palette.fill(ART.LIGHT)
	var bob := roundi(sin(n.age * 4.0) * 2)
	var pivot := Vector2(0, -9 + bob)
	n.draw_rect(Rect2(-19, 7, 38, 6), Color("#18193399"))
	# Shared sprite primitives keep the placeholder silhouettes inexpensive.
	match n.species - n.FIRST_LORD:
		0:
			n.draw_circle(pivot, 20, ART.GOLD, false, 2)
			ART._sprite(n, ART.KNIGHT, palette, -15, bob - 24)
			n.draw_rect(Rect2(15, bob - 32, 8, 34), ART.INK)
			n.draw_rect(Rect2(17, bob - 31, 4, 31), ART.LIGHT)
			n.draw_rect(Rect2(9, bob, 20, 3), tint)
		1:
			ART._sprite(n, ART.TITAN, palette, -17, bob - 22)
			for side in [-1, 1]:
				n.draw_rect(Rect2(side * 18 - 8, bob - 16, 16, 26), ART.INK)
				n.draw_rect(Rect2(side * 18 - 6, bob - 14, 12, 22), tint)
				n.draw_rect(Rect2(side * 18 - 2, bob - 12, 4, 17), ART.LIGHT)
		2:
			for side in [-1, 1]:
				for i in 2:
					ART._sprite(n, ART.WING, palette, -29 if side < 0 else 11, bob - 26 + 14 * i, side > 0)
			ART._sprite(n, ART.QUEEN, palette, -11, bob - 24)
	for i in 5:
		n.draw_rect(Rect2(-10 + 5 * i, bob - 31 - (i % 2) * 2, 3, 4), ART.DANGER if rage else ART.GOLD)
	var label := title + (" II" if rage else " I")
	var width := maxi(106, 6 * label.length() + 6)
	n.draw_rect(Rect2(-width / 2,-54,width,16), ART.INK)
	n.draw_string(ART.FONT, Vector2(-3 * label.length(), -45), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ART.LIGHT)
	n.draw_rect(Rect2(-50,-43,100,3), Color("#5d4057"))
	n.draw_rect(Rect2(-50,-43,roundi(100.0 * n.health / n.max_health),3), ART.DANGER if rage else tint)
	if n.number_timer > 0:
		n.draw_string(ART.FONT, Vector2(-3, -55), str(n.last_damage), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ART.GOLD)
