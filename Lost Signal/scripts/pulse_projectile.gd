class_name PulseProjectile
extends Area2D

var direction: Vector2 = Vector2.RIGHT
var speed: float = 520.0
var lifetime: float = 1.2
var damage: int = 1
var pierces := 0
var projectile_color: Color = Color(0.25, 1.0, 0.85, 1.0)


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	rotation = direction.angle()


func setup(
	fire_direction: Vector2,
	damage_amount: int = 1,
	projectile_speed: float = 520.0,
	color: Color = Color(0.25, 1.0, 0.85, 1.0)
) -> void:
	direction = fire_direction.normalized()
	damage = damage_amount
	speed = projectile_speed
	projectile_color = color
	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion():
		return
	if body.has_method("take_damage"):
		body.take_damage(damage)
		if pierces > 0 and body.is_in_group("enemies"):
			pierces -= 1
			return
	queue_free()


func _draw() -> void:
	if pierces > 0:
		draw_line(Vector2(-16,0),Vector2.ZERO,projectile_color,3.0,true)
	draw_circle(Vector2.ZERO, 4.0, projectile_color)
