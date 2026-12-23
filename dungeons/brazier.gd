extends Node2D

const FIRE := [Color("#64dae2"), Color("#70e3bd"), Color("#e6a3fe"), Color("#ff9062"), Color("#7dbdf6"), Color("#ffc260")]
var tint: Color
var time := 0.0

func _process(delta: float) -> void:
	var tick := int(time * 10)
	time += delta
	if tick != int(time * 10):
		queue_redraw()

func _draw() -> void:
	var phase := int(time * 10) % 4
	var sway: int = [-1, 0, 1, 0][phase]
	for i in range(5, 0, -1):
		draw_circle(Vector2(0, -15), 6 * i + sway, Color(tint, 0.046))
	draw_rect(Rect2(-8, -5, 16, 8), Color("#1d2332"))
	draw_rect(Rect2(-6, -4, 12, 4), Color("#697080"))
	draw_rect(Rect2(-4, -10, 8, 8), Color("#353448"))
	draw_rect(Rect2(-2, -8, 4, 5), Color("#a07651"))
	draw_rect(Rect2(-8, -13, 16, 5), Color("#251f35"))
	draw_rect(Rect2(-7, -12, 14, 2), Color("#deb676"))
	draw_rect(Rect2(-5, -17, 10, 4), tint.darkened(0.1))
	draw_rect(Rect2(-3, -21, 7, 6), tint)
	draw_rect(Rect2(-2 + sway, -24 - phase, 4, 6 + phase), tint)
	draw_rect(Rect2(sway * 2, -26 - phase, 2, 4), tint)
	draw_rect(Rect2(-2, -18, 5, 5), Color("#ffffd7"))
	draw_rect(Rect2(-1, -21, 2, 4), Color("#ffffd7"))
	draw_rect(Rect2(4 - phase, -27 - phase * 2, 1, 2), tint)

