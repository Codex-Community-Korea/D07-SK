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

@onready var operative: Sprite2D = $Operative
@onready var muzzle: Marker2D = $Muzzle
@onready var flash: Polygon2D = $Muzzle/Flash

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
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_dash_timer = maxf(0.0, _dash_timer - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta)
		if _hit_flash == 0.0:
			operative.self_modulate = Color.WHITE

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

	var aim := get_global_mouse_position() - global_position
	if not aim.is_zero_approx():
		rotation = aim.angle()

	if _fire_cooldown <= 0.0 and (Input.is_action_just_pressed("fire") or Input.is_action_pressed("fire")):
		_fire_pulse()
		_fire_cooldown = FIRE_INTERVAL


func take_damage(amount: int = 1) -> void:
	if is_dead:
		return
	current_health = maxi(0, current_health - amount)
	_hit_flash = 0.12
	operative.self_modulate = Color(1.0, 0.38, 0.24)
	health_changed.emit(current_health, max_health)
	if current_health == 0:
		is_dead = true
		velocity = Vector2.ZERO
		died.emit()


func _fire_pulse() -> void:
	if projectile_scene == null:
		return
	var projectile: PulseProjectile = projectile_scene.instantiate() as PulseProjectile
	# The rifle extends past our collision circle. Stop at a point-blank target or wall.
	var ray := PhysicsRayQueryParameters2D.create(global_position, muzzle.global_position, projectile.collision_mask)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	var origin: Vector2 = hit.get("position", muzzle.global_position)
	projectile.setup(global_position.direction_to(muzzle.global_position))
	projectile.position = get_tree().current_scene.to_local(origin)
	get_tree().current_scene.add_child(projectile)

	flash.global_position = origin
	flash.modulate.a = 1.0
	create_tween().tween_property(flash, "modulate:a", 0.0, 0.07)
