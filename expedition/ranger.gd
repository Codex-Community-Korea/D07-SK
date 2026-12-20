extends Player

const Art = preload("res://expedition/art.gd")
const Regions = preload("res://expedition/regions.gd")
var ui_click := false
var boost := 0.0
var stride := 0.0
var immunity := 0.0
var recoil := 0.0
var root_time := 0.0
var biome_time := 0.0
var status_clock := 0.0

func _ready() -> void:
	super()
	$Camera2D.limit_left = int(Regions.WORLD.position.x)
	$Camera2D.limit_right = int(Regions.WORLD.end.x)
	$Camera2D.limit_top = int(Regions.WORLD.position.y)
	$Camera2D.limit_bottom = int(Regions.WORLD.end.y)
	$Camera2D.reset_smoothing()

func heal(points: int) -> void:
	current_health = mini(max_health, current_health + points)
	health_changed.emit(current_health, max_health)

func reset_run() -> void:
	position = Vector2.ZERO
	velocity = Vector2.ZERO
	is_dead = false
	heal(max_health)
	boost = 0
	immunity = 1
	stride = 0
	_dash_timer = 0
	_dash_cooldown = 0
	_fire_cooldown = 0
	recoil = 0
	root_time = 0
	biome_time = 0
	_hit_flash = 0
	$Camera2D.reset_smoothing()

func _physics_process(delta: float) -> void:
	immunity = maxf(immunity - delta, 0)
	boost = maxf(boost - delta, 0)
	status_clock += delta
	biome_time = maxf(0, biome_time-delta)
	root_time = maxf(0,root_time-delta)
	recoil = move_toward(recoil,0.0,delta*7.5)
	var zone := Regions.at(position)
	if zone == Regions.FOREST and status_clock >= 1.0:
		status_clock = 0
		take_damage(1)
	elif zone != Regions.FOREST:
		status_clock = 0
	if zone == Regions.ARCTIC and biome_time <= 0:
		biome_time = 11.0
		velocity += Vector2.RIGHT.rotated(rotation)*270
	elif zone == Regions.JUNGLE and root_time <= 0 and velocity.length() > 40 and randf() < delta*0.08:
		root_time = 1.25
		velocity = Vector2.ZERO
	if boost > 0:
		_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	if not Input.is_action_pressed("fire"):
		ui_click = false
	super(delta)
	if root_time > 0:
		velocity = Vector2.ZERO
	stride += velocity.length() * delta / 24
	queue_redraw()

func _fire_pulse() -> void:
	if not ui_click:
		recoil = minf(1.0,recoil+0.19)
		super()

func take_damage(amount: int = 1) -> void:
	if immunity <= 0 and _dash_timer <= 0:
		super(amount)
		immunity = 0.68

func _draw() -> void:
	var aim := Vector2.RIGHT.rotated(rotation)
	draw_set_transform(Vector2.ZERO, -rotation)
	var light := Art.GOLD if boost > 0 else Art.MINT
	draw_line(aim*26, aim*82, Color(light, 0.48), 1.0)
	if _fire_cooldown > FIRE_INTERVAL - 0.055:
		Art.glow(self, aim*23, 27, light, 0.54)
	draw_line(aim*(20-recoil*8), aim*(33+recoil*8), light, 3.0)
	draw_line(aim*(24-recoil*14),aim*(38+recoil*6),Color(Art.GOLD,0.45*recoil),2.0)
	if _dash_timer > 0:
		draw_line(-_dash_direction*45, Vector2.ZERO, Color(Art.MINT, 0.5), 10)
	draw_set_transform(Vector2.ZERO)
	# Keep the suit upright while the aim and projectile use the full mouse angle.
	var side := -1 if aim.x < 0 else 1
	draw_set_transform(Vector2.ZERO, -rotation, Vector2(1, 0.33))
	draw_circle(Vector2(0, 58), 18, Color("99040c15"))
	draw_arc(Vector2(0,58), 21, 0, TAU, 36, Art.MINT, 2)
	draw_set_transform(Vector2.ZERO, -rotation, Vector2(side, 1))
	var frame := int(stride) % 2 if velocity.length() > 5 else 0
	var tint := Color(2, 0.55, 0.5) if _hit_flash > 0 else Color.WHITE
	Art.sprite(self, frame, Vector2(-5,-7), 68, tint)
	draw_set_transform(Vector2.ZERO)
