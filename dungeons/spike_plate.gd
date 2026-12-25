extends Node2D

const RADIUS := 26.0
const PERIOD := 3.2
var hero
var phase := 0.0
var state := 0
var hit := false

func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or not hero.is_physics_processing():
		return
	phase = fmod(phase + delta, PERIOD)
	var next := 2 if phase >= 2.7 else 1 if phase >= 1.65 else 0
	if state != next:
		state = next
		hit = false
		queue_redraw()
	if not hit and state == 2 and global_position.distance_to(hero.global_position) <= RADIUS:
		hit = true
		hero.take_damage(1)

func _draw() -> void:
	var color: Color = [Color("#8b9299"), Color("#ffcd62"), Color("#ff8164")][state]
	draw_circle(Vector2.ZERO, RADIUS, Color("#1b2438"))
	draw_arc(Vector2.ZERO, RADIUS - 1, 0, TAU, 20, color, 2)
	for x in [-12, 0, 12]:
		for y in [-12, 0, 12]:
			draw_rect(Rect2(x - 3, y - 2, 6, 4), Color("#5d5059") if state == 0 else color)
			if state == 2:
				draw_rect(Rect2(x - 2, y - 7, 4, 7), Color("#f0c4aa"))
				draw_rect(Rect2(x - 1, y - 11, 2, 7), Color("#fff9d6"))
