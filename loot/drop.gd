extends Node2D

signal collected(item_id: String, quantity: int)
const CATALOG := preload("res://loot/loot_catalog.gd")
const ICON := preload("res://loot/item_icon.gd")
var item_id := "moss_shard"
var quantity := 1
var age := 0.0
var target: Node2D
var taken := false

func configure(id: String, amount: int = 1) -> void:
	if CATALOG.has_item(id):
		item_id = id
	quantity = maxi(1, amount)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if taken:
		return
	age += delta
	if not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(target) and age > 0.4:
		var offset := target.global_position - global_position
		if offset.length() < 65:
			global_position = global_position.move_toward(target.global_position, delta * 135)
		if offset.length() < 12 and not taken:
			taken = true
			collected.emit(item_id, quantity)
			var tween := create_tween().set_parallel(true)
			tween.tween_property(self, "position:y", position.y - 20, 0.45)
			tween.tween_property(self, "modulate:a", 0.0, 0.45)
			tween.finished.connect(queue_free)
	queue_redraw()

func _draw() -> void:
	var data := CATALOG.item(item_id)
	if data.is_empty():
		return
	var tint: Color = data.color
	if taken:
		draw_string(preload("res://art/pixel.fnt"), Vector2(-32, -15), "+" + str(data.name).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 64, 8, tint)
		return
	var bob := int(round(sin(age * 5.0) * 2.0))
	draw_rect(Rect2(-7, 5, 14, 3), Color("#202b3860"))
	draw_rect(Rect2(-5, 3 + bob, 10, 2), tint.darkened(0.4))
	ICON.draw_icon(self, Vector2(-8, -12 + bob), tint, data.icon)
	if data.rarity in ["Rare", "Epic", "Legendary"]:
		draw_rect(Rect2(-8, 3, 2, 2), tint)
		draw_rect(Rect2(7, 3, 2, 2), tint)
	if int(age * 5.0) % 4 == 0:
		draw_rect(Rect2(7, -9 + bob, 2, 2), tint.lightened(0.5))
