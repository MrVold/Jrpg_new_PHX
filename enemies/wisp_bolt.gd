extends Area2D

var direction := Vector2.DOWN
var damage := 1
var lifetime := 2.8
var spent := false
var age := 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	age += delta
	lifetime -= delta
	if lifetime <= 0:
		queue_free()
		return
	position += direction * 105.0 * delta
	queue_redraw()

func _on_body_entered(body: Node2D) -> void:
	if spent:
		return
	spent = true
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.call("take_damage", damage, direction)
	queue_free()

func _draw() -> void:
	draw_rect(Rect2(-5, -3, 10, 6), Color("#37566d"))
	draw_rect(Rect2(-3, -5, 6, 10), Color("#37566d"))
	draw_rect(Rect2(-3, -3, 6, 6), Color("#77d7d0"))
	draw_rect(Rect2(-1, -2, 3, 3), Color("#e2ffe2"))
