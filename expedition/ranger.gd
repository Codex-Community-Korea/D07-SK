extends Player

const Art = preload("res://expedition/art.gd")
const Regions = preload("res://expedition/regions.gd")
var ui_click := false
var boost := 0.0
var shields := 0
var stride := 0.0
var immunity := 0.0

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
	shields = 0
	immunity = 1
	stride = 0
	_dash_timer = 0
	_dash_cooldown = 0
	_fire_cooldown = 0
	_hit_flash = 0
	$Camera2D.reset_smoothing()

func _physics_process(delta: float) -> void:
	immunity = maxf(immunity - delta, 0)
	boost = maxf(boost - delta, 0)
	if boost > 0:
		_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	if not Input.is_action_pressed("fire"):
		ui_click = false
	super(delta)
	stride += velocity.length() * delta / 24
	queue_redraw()

func aim_origin() -> Vector2:
	return global_position + Art.GRIP

func muzzle_position() -> Vector2:
	return aim_origin() + Vector2.RIGHT.rotated(rotation)*Art.MUZZLE_LENGTH

func _fire_pulse() -> void:
	if not ui_click:
		super()

func take_damage(amount: int = 1) -> void:
	if immunity > 0 or _dash_timer > 0 or is_dead or amount <= 0:
		return
	immunity = 0.68
	if shields > 0:
		shields -= 1
		return
	super(amount)

func _draw() -> void:
	var aim := Vector2.RIGHT.rotated(rotation)
	var light: Color = Art.GOLD if boost > 0 else get_weapon_color(active_weapon_id)
	var frame: int = int(stride) % 2 if velocity.length() > 5 else 0
	var tint := Color(2,0.55,0.5) if _hit_flash > 0 else Color.WHITE
	draw_set_transform(Vector2.ZERO,-rotation)
	if _dash_timer > 0:
		draw_line(-_dash_direction*45,Vector2.ZERO,Color(Art.MINT,0.5),10)
	draw_set_transform(Vector2.ZERO,-rotation,Vector2(1,0.33))
	draw_circle(Vector2(0,58),18,Color("99040c15"))
	draw_arc(Vector2(0,58),21,0,TAU,36,Art.MINT,2)
	Art.operative(self,Vector2.ZERO,frame,active_weapon_id,1.0,rotation,tint)
	draw_set_transform(Vector2.ZERO,-rotation)
	if shields > 0:
		draw_arc(Vector2(0,-8),31,0,TAU,48,Color("8be7ff70"),1.4,true)
	var muzzle := Art.GRIP+aim*Art.MUZZLE_LENGTH
	draw_line(muzzle,muzzle+aim*46,Color(light,0.48),1.0)
	if _fire_cooldown > get_weapon_cooldown(active_weapon_id)-0.055:
		Art.glow(self,muzzle,24,light,0.54)
		draw_line(muzzle,muzzle+aim*11,light,3.0)
	draw_set_transform(Vector2.ZERO)
