extends Area2D

@export var speed := 520.0
@export var damage := 20.0

var direction := Vector2.RIGHT
var owner_actor: CharacterBody2D
var lifetime := 1.8


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5
	shape.shape = circle
	add_child(shape)

	var visual := Polygon2D.new()
	visual.polygon = PackedVector2Array([
		Vector2(-5, -3), Vector2(8, 0), Vector2(-5, 3)
	])
	visual.color = Color("#ffe39a")
	add_child(visual)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body == owner_actor:
		return
	if body.has_method("take_damage"):
		body.take_damage(damage)
	queue_free()


func _on_area_entered(area: Node) -> void:
	if area.has_method("take_damage"):
		area.take_damage(damage)
