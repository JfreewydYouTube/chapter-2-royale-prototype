extends Area2D

var kind := "ammo"


func _ready() -> void:
	add_to_group("loot")

	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 14
	shape.shape = circle
	add_child(shape)

	var visual := Polygon2D.new()
	visual.polygon = PackedVector2Array([
		Vector2(-12, -12), Vector2(12, -12),
		Vector2(12, 12), Vector2(-12, 12)
	])
	visual.color = _color_for_kind()
	add_child(visual)


func _color_for_kind() -> Color:
	match kind:
		"medkit":
			return Color("#f0ece2")
		"shield":
			return Color("#71b7da")
		_:
			return Color("#e3b85c")
