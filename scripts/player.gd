class_name Player
extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal died

@export var max_health: int = 5
@export var projectile_scene: PackedScene

const MOVE_SPEED: float = 190.0
const DASH_SPEED: float = 520.0
const DASH_DURATION: float = 0.12
const DASH_COOLDOWN: float = 1.0
const FIRE_INTERVAL: float = 0.24

var current_health: int
var is_dead: bool = false
var _dash_timer: float = 0.0
var _dash_cooldown: float = 0.0
var _dash_direction: Vector2 = Vector2.RIGHT
var _fire_cooldown: float = 0.0
var _hit_flash: float = 0.0


func _ready() -> void:
	add_to_group("player")
	current_health = max_health
	health_changed.emit(current_health, max_health)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	var aim_input := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if not aim_input.is_zero_approx():
		rotation = aim_input.angle()

	_dash_timer = maxf(0.0, _dash_timer - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	_hit_flash = maxf(0.0, _hit_flash - delta)
	if _hit_flash > 0.0:
		queue_redraw()

	var move_input: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if move_input.length_squared() > 0.0:
		_dash_direction = move_input.normalized()

	if Input.is_action_just_pressed("dash") and _dash_cooldown <= 0.0 and move_input.length_squared() > 0.0:
		_dash_timer = DASH_DURATION
		_dash_cooldown = DASH_COOLDOWN
		_dash_direction = move_input.normalized()

	if _dash_timer > 0.0:
		velocity = _dash_direction * DASH_SPEED
	else:
		velocity = move_input * MOVE_SPEED
	move_and_slide()

	if _fire_cooldown <= 0.0 and (Input.is_action_just_pressed("fire") or Input.is_action_pressed("fire")):
		_fire_pulse()
		_fire_cooldown = FIRE_INTERVAL


func take_damage(amount: int = 1) -> void:
	if is_dead:
		return
	current_health = maxi(0, current_health - amount)
	_hit_flash = 0.12
	queue_redraw()
	health_changed.emit(current_health, max_health)
	if current_health == 0:
		is_dead = true
		velocity = Vector2.ZERO
		died.emit()


func _fire_pulse() -> void:
	if projectile_scene == null:
		return
	var direction: Vector2 = Vector2.RIGHT.rotated(rotation)
	var projectile: PulseProjectile = projectile_scene.instantiate() as PulseProjectile
	projectile.position = global_position + direction * 20.0
	projectile.setup(direction)
	get_tree().current_scene.add_child(projectile)


func _draw() -> void:
	var body_color: Color = Color(1.0, 0.54, 0.2, 1.0) if _hit_flash > 0.0 else Color(0.2, 0.9, 0.8, 1.0)
	draw_circle(Vector2.ZERO, 12.0, Color(0.035, 0.09, 0.12, 1.0))
	draw_circle(Vector2.ZERO, 9.0, body_color)
	draw_line(Vector2(4.0, 0.0), Vector2(21.0, 0.0), Color(0.8, 0.96, 0.94, 1.0), 4.0, true)
