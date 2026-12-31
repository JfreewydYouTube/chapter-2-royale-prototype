extends CharacterBody2D

signal eliminated(player)

@export var speed := 220.0
@export var max_health := 100.0
@export var max_shield := 50.0
@export var max_ammo := 30

var health := max_health
var shield := 0.0
var ammo := max_ammo
var fire_cooldown := 0.0
var is_alive := true


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 18
	shape.shape = circle
	add_child(shape)

	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([
		Vector2(0, -20), Vector2(16, -10), Vector2(16, 14),
		Vector2(0, 20), Vector2(-16, 14), Vector2(-16, -10)
	])
	body.color = Color("#315b7d")
	add_child(body)


func _physics_process(delta: float) -> void:
	if not is_alive:
		return

	var direction := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	velocity = direction.normalized() * speed
	move_and_slide()
	position.x = clamp(position.x, -780, 780)
	position.y = clamp(position.y, -430, 430)

	look_at(get_global_mouse_position())
	fire_cooldown -= delta
	if Input.is_action_pressed("fire") and fire_cooldown <= 0:
		shoot()

	if Input.is_action_just_pressed("pickup"):
		pickup_nearby_loot()

	get_parent()._update_status()


func shoot() -> void:
	if ammo <= 0:
		ammo = max_ammo
		return

	ammo -= 1
	fire_cooldown = 0.18
	get_parent().spawn_projectile(self, (get_global_mouse_position() - global_position).normalized())


func pickup_nearby_loot() -> void:
	for loot in get_tree().get_nodes_in_group("loot"):
		if is_instance_valid(loot) and loot.global_position.distance_to(global_position) < 55:
			if loot.kind == "medkit":
				health = min(max_health, health + 35)
			elif loot.kind == "shield":
				shield = min(max_shield, shield + 25)
			elif loot.kind == "ammo":
				ammo = min(max_ammo * 2, ammo + 15)
			loot.queue_free()
			return


func take_damage(amount: float) -> void:
	if not is_alive:
		return

	if shield > 0:
		var absorbed: float = minf(shield, amount)
		shield -= absorbed
		amount -= absorbed
	health -= amount

	if health <= 0:
		is_alive = false
		hide()
		set_physics_process(false)
		eliminated.emit(self)
