extends CharacterBody2D

signal eliminated(bot)

@export var speed := 125.0
@export var max_health := 80.0

var bot_name := "Rival"
var health := max_health
var fire_cooldown := 0.0
var rethink_cooldown := 0.0
var move_target := Vector2.ZERO
var is_alive := true


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 17
	shape.shape = circle
	add_child(shape)

	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([
		Vector2(0, -18), Vector2(15, -8), Vector2(15, 12),
		Vector2(0, 18), Vector2(-15, 12), Vector2(-15, -8)
	])
	body.color = Color("#ad5a57")
	add_child(body)

	move_target = Vector2(
		randi_range(-650, 650),
		randi_range(-350, 350)
	)


func _physics_process(delta: float) -> void:
	if not is_alive:
		return

	fire_cooldown -= delta
	rethink_cooldown -= delta
	if rethink_cooldown <= 0:
		rethink_cooldown = randf_range(1.0, 2.5)
		_choose_target()

	var zone_distance := position.length()
	var direction: Vector2
	if zone_distance > get_parent().storm_radius - 40:
		direction = (-position).normalized()
	elif move_target.distance_to(position) < 60:
		move_target = Vector2(randi_range(-650, 650), randi_range(-350, 350))
		direction = (move_target - position).normalized()
	else:
		direction = (move_target - position).normalized()

	velocity = direction * speed
	move_and_slide()
	position.x = clamp(position.x, -780, 780)
	position.y = clamp(position.y, -430, 430)


func _choose_target() -> void:
	var nearest: CharacterBody2D = null
	var nearest_distance := 380.0
	for fighter in get_tree().get_nodes_in_group("fighters"):
		if fighter == self or not is_instance_valid(fighter):
			continue
		if "is_alive" in fighter and not fighter.is_alive:
			continue
		var distance := position.distance_to(fighter.position)
		if distance < nearest_distance:
			nearest = fighter
			nearest_distance = distance

	if nearest:
		look_at(nearest.position)
		move_target = nearest.position
		if nearest_distance < 260 and fire_cooldown <= 0:
			fire_cooldown = randf_range(0.35, 0.75)
			get_parent().spawn_projectile(self, (nearest.position - position).normalized())


func take_damage(amount: float) -> void:
	if not is_alive:
		return
	health -= amount
	if health <= 0:
		is_alive = false
		hide()
		set_physics_process(false)
		eliminated.emit(self)
