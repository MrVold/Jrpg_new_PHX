extends Node2D

var long_shot := false
var escalating := false
var traveled := 0.0
var direction := Vector2.RIGHT
var distance := 0.0
var damage := 1
var hits := 1
var speed := 330.0
var tint := Color.WHITE
var pierced: Array[RID] = []

func _ready() -> void:
	add_to_group("bolts")
	rotation = direction.angle()

func _physics_process(delta: float) -> void:
	var travel := minf(speed * delta, distance)
	var end := global_position + direction * travel
	var space := get_world_2d().direct_space_state
	# Sweep each step so even a fast bolt stops on a narrow wall.
	while hits > 0:
		var ray := PhysicsRayQueryParameters2D.create(global_position, end, 2 | 4, pierced)
		ray.hit_from_inside = true
		var result := space.intersect_ray(ray)
		if result.is_empty():
			break
		var body = result.collider
		if not body.is_in_group("enemies"):
			queue_free()
			return
		pierced.append(result.rid)
		if not body.is_queued_for_deletion():
			var far := traveled + global_position.distance_to(result.position) >= 120.0
			body.take_damage(damage + (2 if long_shot and far else 0), direction)
			if escalating:
				damage += 2
			hits -= 1
	global_position = end
	traveled += travel
	distance -= travel
	if distance <= 0.0 or hits <= 0:
		queue_free()

func _draw() -> void:
	draw_rect(Rect2(-13, -2, 14, 4), Color("#28263b"))
	draw_rect(Rect2(-12, -1, 13, 2), tint)
	draw_rect(Rect2(-3, -2, 3, 4), Color("#fff9d6"))
	draw_rect(Rect2(-13, -3, 3, 6), tint)
