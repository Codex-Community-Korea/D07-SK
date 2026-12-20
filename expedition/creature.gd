extends EnemyBase

const Art = preload("res://expedition/art.gd")
var carrier := false
var awake := false
var phase := 0.0

func _physics_process(delta: float) -> void:
	if not awake:
		awake = is_instance_valid(_player) and position.distance_to(_player.position) < 365
		if not awake:
			return
	super(delta)
	phase += delta * 10
	queue_redraw()

func take_damage(amount: int = 1) -> void:
	awake = true
	super(amount)

func _draw() -> void:
	var side := -1 if cos(rotation) < 0 else 1
	draw_set_transform(Vector2.ZERO, -rotation, Vector2(1, 0.35))
	draw_circle(Vector2(0, 25), 22, Color("99040c15"))
	draw_set_transform(Vector2.ZERO, -rotation, Vector2(side, 1))
	Art.glow(self, Vector2.ZERO, 33, Art.PINK, 0.21)
	var tint := Color(2.5, 1.8, 1.8) if _hit_flash > 0 else Color.WHITE
	Art.sprite(self, 5 if carrier else 4, Vector2(0, -5 + sin(phase)*2), 66 if carrier else 54, tint)
	if current_health < max_health:
		draw_rect(Rect2(-14,-32,28,3), Color("191622"))
		draw_rect(Rect2(-14,-32,28.0*current_health/max_health,3), Art.PINK)
	draw_set_transform(Vector2.ZERO)
