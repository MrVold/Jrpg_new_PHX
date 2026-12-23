extends RefCounted

const ART := preload("res://player/hero_art.gd")
const INK := Color("#28263b")
const GOLD := Color("#f9d489")

# Equipment preview and field sprites share this replaceable overlay.
static func draw_hero(n: CanvasItem, facing: Vector2, phase: float, idle: float, moving: bool,
		attacking: bool, weapon := {}, armor := {}, accessory := {}, origin := Vector2.ZERO,
		pixel_size := 1, shield := {}, blocking := false) -> void:
	var kind: String = weapon.get("kind", "sword")
	var ranged := kind in ["bow", "crossbow", "repeater"]
	if kind == "greatsword" and not attacking:
		n.draw_set_transform(origin + Vector2(0, -6) * pixel_size, -PI / 4.0, Vector2.ONE * pixel_size)
		n.draw_rect(Rect2(-24, -4, 37, 9), INK)
		n.draw_rect(Rect2(-23, -3, 35, 7), weapon.get("color", GOLD))
		n.draw_rect(Rect2(-23, 2, 35, 2), Color("#fff9d6"))
		n.draw_rect(Rect2(10, -8, 5, 17), INK)
		n.draw_rect(Rect2(11, -7, 3, 15), GOLD)
		n.draw_rect(Rect2(15, -2, 9, 5), INK)
		n.draw_rect(Rect2(21, -2, 3, 5), GOLD)
		n.draw_set_transform(Vector2.ZERO)
	ART.draw_hero(n, facing, phase, idle, moving, attacking, {} if ranged or kind == "greatsword" else weapon, armor, accessory, origin, pixel_size)
	if ranged:
		n.draw_set_transform(origin + (Vector2(0, -3) + facing * 13 + facing.orthogonal() * (0 if attacking else 8)) * pixel_size, facing.angle(), Vector2.ONE * pixel_size)
		var tint: Color = weapon.get("color", GOLD)
		var span := 12 if kind == "bow" else 9
		var pull := -7 if attacking else -2
		for side in [-1, 1]:
			var tip := Vector2(-4, side * span)
			n.draw_line(tip, Vector2(pull, 0), Color("#e6e9db"), 1)
			n.draw_line(tip, Vector2(3, 0), INK, 5)
			n.draw_line(tip, Vector2(3, 0), tint, 2)
		if kind != "bow":
			n.draw_rect(Rect2(-10, -3, 16, 7), INK)
			n.draw_rect(Rect2(-9, -2, 14, 5), tint.darkened(0.35))
			if kind == "repeater":
				n.draw_rect(Rect2(-6, -4, 4, 9), GOLD)
		n.draw_rect(Rect2(pull, 0, 10 - pull, 1), GOLD)
		n.draw_rect(Rect2(7, -1, 3, 3), Color.WHITE)
	elif not shield.is_empty():
		var tint: Color = shield.get("color", GOLD)
		var center := facing * 10 + Vector2(0, -3) if blocking else Vector2(9 if facing.x <= 0 else -9, -2)
		n.draw_set_transform(origin + center * pixel_size, 0, Vector2.ONE * pixel_size)
		var w := 8 if shield.get("guard", 0) >= 5 else 6
		for row in range(-8, 9):
			var half := w - maxi(0, row - 2)
			n.draw_rect(Rect2(-half - 1, row, 2 * half + 3, 1), INK)
			n.draw_rect(Rect2(-half, row, 2 * half + 1, 1), GOLD if row == -8 or blocking else tint)
		n.draw_rect(Rect2(-2, -6, 5, 11), tint.darkened(0.42))
		n.draw_rect(Rect2(-4, -2, 9, 3), GOLD)
		n.draw_rect(Rect2(-1, -5, 3, 9), GOLD)
		if blocking:
			n.draw_arc(Vector2.ZERO, 12, 0, TAU, 16, Color("#96fff2"), 2)
	n.draw_set_transform(Vector2.ZERO)
