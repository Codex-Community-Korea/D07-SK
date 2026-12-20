class_name PulseProjectile
extends Area2D

var direction: Vector2 = Vector2.RIGHT
var speed: float = 520.0
var lifetime: float = 1.2


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	rotation = direction.angle()


func setup(fire_direction: Vector2) -> void:
	direction = fire_direction.normalized()


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(1)
	queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 4.0, Color(0.25, 1.0, 0.85, 1.0))
