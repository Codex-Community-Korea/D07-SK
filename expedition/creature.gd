extends EnemyBase

signal impact_requested(position: Vector2, region: int, carrier: bool)

const Art = preload("res://expedition/art.gd")
const Regions = preload("res://expedition/regions.gd")
const STRIKE_RADIUS := 53.0

var carrier := false
var awake := false
var phase := 0.0
var region: int
var turf: Rect2
var home: Vector2
var mark: Vector2
var windup := 0.0
var rush := 0.0
var cooldown := 0.0
var impact := 0.0
var charge_dir := Vector2.ZERO

func _ready() -> void:
	home = position
	region = Regions.at(home)
	turf = Regions.bounds(region).grow(-30)
	position = position.clamp(turf.position,turf.end)
	home = position
	phase = fposmod(home.x + home.y,TAU)
	match region:
		Regions.ARCTIC:
			move_speed = 75
			max_health = 3
		Regions.DESERT:
			move_speed = 62
			max_health = 3
		Regions.JUNGLE:
			move_speed = 125
	super()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player) or current_health <= 0:
		return
	phase += delta
	var distance := position.distance_to(_player.position)
	var same := Regions.at(_player.position) == region
	awake = same and distance < (625 if awake else 378)
	_hit_flash = maxf(0, _hit_flash - delta)
	_contact_cooldown = maxf(0, _contact_cooldown - delta)
	cooldown = maxf(0,cooldown-delta)
	impact = maxf(0,impact-delta)
	var motion: Vector2
	if awake:
		motion = _hunt(delta,distance)
	else:
		# Never chase a target in another region, even during a charged attack.
		windup = 0
		rush = 0
		impact = 0
		var patrol := home + Vector2.from_angle(phase * 0.52) * 58
		motion = (patrol-position).limit_length(36)
	velocity = motion + _knockback_velocity
	_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, 700.0 * delta)
	if motion.length_squared() > 1:
		rotation = motion.angle()
	move_and_slide()
	# Clamp the actual position after slide and external impulse, not just the target.
	position = position.clamp(turf.position, turf.end)
	if same:
		_check_player_contact()
	if distance < 760:
		queue_redraw()

func _hunt(delta: float, distance: float) -> Vector2:
	var direction := position.direction_to(_player.position)
	match region:
		Regions.ARCTIC:
			if windup > 0:
				windup = maxf(0,windup-delta)
				if windup == 0:
					rush = 0.47
				return Vector2.ZERO
			if rush > 0:
				rush -= delta
				return charge_dir * 510
			if cooldown <= 0 and distance > 75 and distance < 252:
				charge_dir = direction
				windup = 0.65
				cooldown = 3.35
		Regions.DESERT:
			if windup > 0:
				windup = maxf(0,windup-delta)
				if windup == 0:
					impact = 0.25
					if _player.position.distance_to(mark) < STRIKE_RADIUS:
						_player.take_damage()
				return Vector2.ZERO
			if distance < 260 and cooldown <= 0:
				mark = _player.position
				windup = 0.95
				cooldown = 2.65
			if distance < 200:
				return Vector2.ZERO
		Regions.JUNGLE:
			# Circle the player under leaf cover, then close in when exposed.
			if distance > 105 and fmod(phase, 3.4) < 2.1:
				return direction.rotated(1.10 if home.x > 0 else -1.10) * move_speed
			return direction * move_speed * 1.38
	return direction * move_speed

func take_damage(amount: int = 1) -> void:
	if current_health <= 0:
		return
	awake = true
	super(amount)
	if current_health > 0:
		impact_requested.emit(global_position, region, carrier)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, -rotation)
	if region == Regions.ARCTIC and windup > 0:
		var tip := (position + charge_dir*240).clamp(turf.position,turf.end) - position
		draw_line(Vector2.ZERO, tip, Color(Art.PINK, 0.35), 20)
		draw_line(Vector2.ZERO, tip*(1-windup/0.65), Art.PINK, 3)
	if region == Regions.DESERT and (windup > 0 or impact > 0):
		var v := mark - position
		draw_circle(v,STRIKE_RADIUS, Color(Art.PINK,0.22))
		draw_arc(v,STRIKE_RADIUS,0,TAU,48,Art.PINK,2)
		draw_circle(v,STRIKE_RADIUS*(1-windup/0.95),Color(Art.PINK,0.60))
		if impact > 0:
			for i in 7:
				var p := v+Vector2.from_angle(i*2.4)*30
				draw_line(p,p-Vector2(0,120*impact),Art.GOLD,4)
	var side := -1 if cos(rotation) < 0 else 1
	draw_set_transform(Vector2.ZERO, -rotation, Vector2(1, 0.35))
	draw_circle(Vector2(0, 25), 22, Color("99040c15"))
	draw_set_transform(Vector2.ZERO, -rotation, Vector2(side, 1))
	var concealed := region == Regions.JUNGLE and not awake
	if not concealed:
		Art.glow(self, Vector2.ZERO, 33, Art.PINK, 0.21)
	var tint := Color(2.5, 1.8, 1.8) if _hit_flash > 0 else Color(1,1,1,0.5 if concealed else 1.0)
	var id: int = Regions.BEASTS[region] if region != Regions.FOREST or carrier else 4
	Art.sprite(self, id, Vector2(0, -5 + sin(phase*10)*2), 72 if id >= 16 else (66 if carrier else 54), tint)
	if current_health < max_health:
		draw_rect(Rect2(-14,-38,28,3), Color("191622"))
		draw_rect(Rect2(-14,-38,28.0*current_health/max_health,3), Art.PINK)
	draw_set_transform(Vector2.ZERO)
