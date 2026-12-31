extends Node2D

const WORLD_SIZE := Vector2(1600, 900)
const PlayerScript := preload("res://scripts/player.gd")
const BotScript := preload("res://scripts/bot.gd")
const ProjectileScript := preload("res://scripts/projectile.gd")
const LootScript := preload("res://scripts/loot.gd")

var storm_radius := 720.0
var storm_target_radius := 720.0
var storm_phase := 0
var match_finished := false
var survivors := 16
var player: CharacterBody2D
var ui: CanvasLayer
var status_label: Label
var health_label: Label


func _ready() -> void:
	_create_world()
	_create_ui()
	_spawn_match()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("restart") and match_finished:
		get_tree().reload_current_scene()
		return

	_update_storm(delta)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-WORLD_SIZE * 0.5, WORLD_SIZE), Color("#8ca66a"))
	for x in range(-800, 801, 100):
		draw_line(Vector2(x, -450), Vector2(x, 450), Color("#98ad76", 0.28), 1.0)
	for y in range(-400, 401, 100):
		draw_line(Vector2(-800, y), Vector2(800, y), Color("#98ad76", 0.28), 1.0)

	draw_circle(Vector2.ZERO, storm_radius, Color(0.15, 0.38, 0.72, 0.10))
	draw_arc(Vector2.ZERO, storm_radius, 0.0, TAU, 128, Color("#79c7ff", 0.9), 5.0)


func _create_world() -> void:
	position = Vector2.ZERO

	for i in range(14):
		var building := StaticBody2D.new()
		building.position = Vector2(
			randi_range(-620, 620),
			randi_range(-330, 330)
		)
		if building.position.length() < 150:
			building.position += Vector2(180, 180)

		var body_shape := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(randi_range(70, 130), randi_range(50, 100))
		body_shape.shape = shape
		building.add_child(body_shape)

		var visual := Polygon2D.new()
		var half := shape.size * 0.5
		visual.polygon = PackedVector2Array([
			Vector2(-half.x, -half.y),
			Vector2(half.x, -half.y),
			Vector2(half.x, half.y),
			Vector2(-half.x, half.y)
		])
		visual.color = Color("#c2b89a")
		building.add_child(visual)
		add_child(building)


func _create_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)

	status_label = Label.new()
	status_label.position = Vector2(20, 18)
	status_label.size = Vector2(600, 40)
	status_label.add_theme_font_size_override("font_size", 20)
	ui.add_child(status_label)

	health_label = Label.new()
	health_label.position = Vector2(20, 684)
	health_label.size = Vector2(500, 30)
	health_label.add_theme_font_size_override("font_size", 20)
	ui.add_child(health_label)


func _spawn_match() -> void:
	var spawn_points := [
		Vector2(0, 0),
		Vector2(-520, -280), Vector2(520, -280),
		Vector2(-520, 280), Vector2(520, 280),
		Vector2(-300, -330), Vector2(300, -330),
		Vector2(-300, 330), Vector2(300, 330),
		Vector2(-650, 0), Vector2(650, 0),
		Vector2(0, -350), Vector2(0, 350),
		Vector2(-180, -180), Vector2(180, -180),
		Vector2(-180, 180), Vector2(180, 180)
	]

	player = CharacterBody2D.new()
	player.set_script(PlayerScript)
	player.position = spawn_points[0]
	player.add_to_group("fighters")
	player.add_to_group("player")
	add_child(player)
	player.eliminated.connect(_on_player_eliminated)

	for i in range(1, 16):
		var bot := CharacterBody2D.new()
		bot.set_script(BotScript)
		bot.position = spawn_points[i]
		bot.bot_name = "Rival %02d" % i
		bot.add_to_group("fighters")
		add_child(bot)
		bot.eliminated.connect(_on_bot_eliminated)

	for i in range(24):
		_spawn_loot(
			Vector2(randi_range(-720, 720), randi_range(-390, 390)),
			"medkit" if i % 5 == 0 else ("shield" if i % 3 == 0 else "ammo")
		)


func _spawn_loot(pos: Vector2, kind: String) -> void:
	var loot := Area2D.new()
	loot.set_script(LootScript)
	loot.position = pos
	loot.kind = kind
	add_child(loot)


func spawn_projectile(from: CharacterBody2D, direction: Vector2) -> void:
	var projectile := Area2D.new()
	projectile.set_script(ProjectileScript)
	projectile.position = from.position + direction * 24
	projectile.direction = direction
	projectile.owner_actor = from
	add_child(projectile)


func _update_storm(delta: float) -> void:
	if match_finished:
		return

	var storm_steps := [720.0, 560.0, 420.0, 300.0, 180.0]
	storm_phase = min(storm_phase, storm_steps.size() - 1)
	var target_index: int = mini(storm_phase + 1, storm_steps.size() - 1)
	if storm_radius > storm_steps[target_index]:
		storm_radius = max(storm_steps[target_index], storm_radius - delta * 3.0)
	else:
		storm_phase += 1

	for actor in get_tree().get_nodes_in_group("fighters"):
		if is_instance_valid(actor) and actor.position.length() > storm_radius:
			actor.take_damage(delta * 7.0)


func _on_bot_eliminated(_bot: CharacterBody2D) -> void:
	survivors -= 1
	_update_status()
	if survivors == 1 and is_instance_valid(player) and not match_finished:
		_finish_match(true)


func _on_player_eliminated(_player: CharacterBody2D) -> void:
	_finish_match(false)


func _finish_match(victory: bool) -> void:
	match_finished = true
	status_label.text = "VICTORY - Press R to restart" if victory else "ELIMINATED - Press R to restart"


func _update_status() -> void:
	status_label.text = "Survivors: %d | Storm: %.0fm" % [survivors, storm_radius]
	if is_instance_valid(player):
		health_label.text = "Health: %d | Shield: %d | Ammo: %d" % [
			int(player.health),
			int(player.shield),
			player.ammo
		]
