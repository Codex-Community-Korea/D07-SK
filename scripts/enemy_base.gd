class_name EnemyBase
extends CharacterBody2D

signal died(position: Vector2)

@export var max_health: int = 2
@export var move_speed: float = 88.0
@export var contact_damage: int = 1

var current_health: int
var _player: Node2D
var _contact_cooldown: float = 0.0
var _knockback_velocity: Vector2 = Vector2.ZERO
var _hit_flash: float = 0.0


func _ready() -> void:
	current_health = max_health
	add_to_group("enemies")
	_player = get_tree().get_first_node_in_group("player") as Node2D
	queue_redraw()


func _physics_process(delta: float) -> void:
	_contact_cooldown = maxf(0.0, _contact_cooldown - delta)
	_hit_flash = maxf(0.0, _hit_flash - delta)
	if _hit_flash > 0.0:
		queue_redraw()
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(_player):
		var direction: Vector2 = global_position.direction_to(_player.global_position)
		velocity = direction * move_speed + _knockback_velocity
		look_at(_player.global_position)
		_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, 700.0 * delta)
		move_and_slide()
		_check_player_contact()


func take_damage(amount: int = 1) -> void:
	if current_health <= 0:
		return
	current_health = maxi(0, current_health - amount)
	_hit_flash = 0.1
	queue_redraw()
	if current_health == 0:
		died.emit(global_position)
		queue_free()


func apply_knockback(direction: Vector2, strength: float) -> void:
	_knockback_velocity += direction.normalized() * strength


func _check_player_contact() -> void:
	if _contact_cooldown > 0.0:
		return
	for collision_index: int in range(get_slide_collision_count()):
		var collider: Node = get_slide_collision(collision_index).get_collider() as Node
		if collider == null:
			continue
		if collider.has_method("take_damage") and collider.is_in_group("player"):
			collider.take_damage(contact_damage)
			_contact_cooldown = 0.8
			return


func _draw() -> void:
	var body_color: Color = Color(1.0, 0.45, 0.3, 1.0) if _hit_flash > 0.0 else Color(0.68, 0.3, 0.82, 1.0)
	draw_circle(Vector2.ZERO, 13.0, Color(0.05, 0.025, 0.09, 1.0))
	draw_circle(Vector2.ZERO, 9.0, body_color)
	draw_circle(Vector2(6.0, -2.0), 2.0, Color(1.0, 0.9, 0.5, 1.0))
