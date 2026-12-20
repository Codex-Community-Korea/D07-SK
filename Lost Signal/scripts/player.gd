class_name Player
extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal died
signal arsenal_changed

@export var max_health: int = 5
@export var projectile_scene: PackedScene

const MOVE_SPEED: float = 190.0
const DASH_SPEED: float = 520.0
const DASH_DURATION: float = 0.12
const DASH_COOLDOWN: float = 1.0
const FIRE_INTERVAL: float = 0.24
const WEAPON_IDS: Array[String] = ["pulse_rifle", "scattergun", "arc_repeater"]
const UPGRADE_COSTS := [2, 4]
const WEAPON_DATA: Dictionary = {
	"pulse_rifle": {
		"name": "PULSE RIFLE",
		"cooldown": 0.24,
		"pellets": 1,
		"spread_degrees": 0.0,
		"damage": 1,
		"speed": 520.0,
		"color": Color(0.25, 1.0, 0.85, 1.0),
	},
	"scattergun": {
		"name": "SCATTERGUN",
		"cooldown": 0.72,
		"pellets": 5,
		"spread_degrees": 36.0,
		"damage": 1,
		"speed": 430.0,
		"color": Color(1.0, 0.66, 0.28, 1.0),
	},
	"arc_repeater": {
		"name": "ARC REPEATER",
		"cooldown": 0.14,
		"pellets": 1,
		"spread_degrees": 0.0,
		"damage": 1,
		"speed": 640.0,
		"color": Color(0.62, 0.63, 1.0, 1.0),
	},
}

var current_health: int
var is_dead: bool = false
var _dash_timer: float = 0.0
var _dash_cooldown: float = 0.0
var _dash_direction: Vector2 = Vector2.RIGHT
var _fire_cooldown: float = 0.0
var _hit_flash: float = 0.0
var weapon_inventory: Array[String] = ["pulse_rifle"]
var active_weapon_id: String = "pulse_rifle"
var weapon_mods: Dictionary = {}
var weapon_levels: Dictionary = {}
var parts := 0


func _ready() -> void:
	add_to_group("player")
	current_health = max_health
	health_changed.emit(current_health, max_health)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	rotation = aim_origin().direction_to(get_global_mouse_position()).angle()
	_dash_timer = maxf(0.0, _dash_timer - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	if Input.is_action_just_pressed("weapon_slot_1"):
		select_weapon(0)
	if Input.is_action_just_pressed("weapon_slot_2"):
		select_weapon(1)
	if Input.is_action_just_pressed("weapon_slot_3"):
		select_weapon(2)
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

	if Input.is_action_pressed("fire") and _fire_cooldown <= 0.0:
		_fire_pulse()
		_fire_cooldown = get_weapon_cooldown(active_weapon_id)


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


func unlock_weapon(weapon_id: String) -> bool:
	if not WEAPON_DATA.has(weapon_id) or weapon_inventory.has(weapon_id):
		return false
	weapon_inventory.append(weapon_id)
	arsenal_changed.emit()
	return true


func select_weapon(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= WEAPON_IDS.size():
		return
	var weapon_id: String = WEAPON_IDS[slot_index]
	if not weapon_inventory.has(weapon_id) or active_weapon_id == weapon_id:
		return
	active_weapon_id = weapon_id
	_fire_cooldown = 0.0
	arsenal_changed.emit()


func reset_arsenal() -> void:
	weapon_inventory = ["pulse_rifle"]
	active_weapon_id = "pulse_rifle"
	weapon_mods.clear()
	weapon_levels.clear()
	parts = 0
	_fire_cooldown = 0.0
	arsenal_changed.emit()


func weapon_level(weapon_id: String) -> int:
	return int(weapon_levels.get(weapon_id, 1))


func upgrade_cost(weapon_id: String) -> int:
	var index: int = weapon_level(weapon_id) - 1
	return UPGRADE_COSTS[index] if index < UPGRADE_COSTS.size() else 0


func upgrade_effect(weapon_id: String) -> String:
	if weapon_level(weapon_id) == 1:
		return "연사 속도 +25%"
	match weapon_id:
		"pulse_rifle":
			return "위력 +1"
		"scattergun":
			return "한 번에 7발"
		"arc_repeater":
			return "적 1회 관통"
	return ""


func upgrade_weapon(weapon_id: String) -> bool:
	var cost: int = upgrade_cost(weapon_id)
	if not owns_weapon(weapon_id) or cost == 0 or parts < cost:
		return false
	parts -= cost
	weapon_levels[weapon_id] = weapon_level(weapon_id) + 1
	arsenal_changed.emit()
	queue_redraw()
	return true


func apply_weapon_mod(weapon_id: String, mod_id: String) -> void:
	if not owns_weapon(weapon_id) or mod_id not in ["overclock", "stabilizer"]:
		return
	weapon_mods[weapon_id] = mod_id
	arsenal_changed.emit()
	queue_redraw()


func get_weapon_slot_count() -> int:
	return WEAPON_IDS.size()


func get_weapon_id_for_slot(slot_index: int) -> String:
	if slot_index < 0 or slot_index >= WEAPON_IDS.size():
		return ""
	return WEAPON_IDS[slot_index]


func owns_weapon(weapon_id: String) -> bool:
	return weapon_inventory.has(weapon_id)


func get_weapon_name(weapon_id: String) -> String:
	var weapon: Dictionary = WEAPON_DATA.get(weapon_id, {})
	return str(weapon.get("name", "UNKNOWN"))


func get_weapon_cooldown(weapon_id: String) -> float:
	var weapon: Dictionary = WEAPON_DATA.get(weapon_id, {})
	var cooldown := float(weapon.get("cooldown", FIRE_INTERVAL))
	if weapon_level(weapon_id) >= 2:
		cooldown *= 0.8
	match str(weapon_mods.get(weapon_id, "")):
		"overclock":
			cooldown *= 1.38
		"stabilizer":
			cooldown *= 0.84
	return cooldown


func get_weapon_mod_name(weapon_id: String) -> String:
	match str(weapon_mods.get(weapon_id, "")):
		"overclock":
			return "OVR"
		"stabilizer":
			return "STB"
	return ""


func get_weapon_color(weapon_id: String) -> Color:
	var weapon: Dictionary = WEAPON_DATA.get(weapon_id, {})
	var color: Color = weapon.get("color", Color.WHITE)
	return color


func aim_origin() -> Vector2:
	return global_position


func muzzle_position() -> Vector2:
	return aim_origin() + Vector2.RIGHT.rotated(rotation) * 20.0


func _fire_pulse() -> void:
	if projectile_scene == null:
		return
	var weapon: Dictionary = WEAPON_DATA[active_weapon_id]
	var pellet_count: int = int(weapon["pellets"])
	var spread_degrees: float = float(weapon["spread_degrees"])
	var projectile_speed: float = float(weapon["speed"])
	var projectile_damage: int = int(weapon["damage"])
	var final_tier: bool = weapon_level(active_weapon_id) >= 3
	if final_tier and active_weapon_id == "pulse_rifle":
		projectile_damage += 1
	if final_tier and active_weapon_id == "scattergun":
		pellet_count += 2
	match str(weapon_mods.get(active_weapon_id, "")):
		"overclock":
			projectile_damage += 1
			projectile_speed *= 1.08
		"stabilizer":
			spread_degrees *= 0.45
			projectile_speed *= 1.2
	var spread_step: float = deg_to_rad(spread_degrees) / float(maxi(1, pellet_count - 1))
	# Spawn the entire spread at the same muzzle, stopping at close cover.
	var muzzle := muzzle_position()
	var query := PhysicsRayQueryParameters2D.create(global_position, muzzle, collision_mask, [get_rid()])
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		muzzle = hit.position
	for pellet_index: int in range(pellet_count):
		var spread_offset: float = (float(pellet_index) - (float(pellet_count) - 1.0) * 0.5) * spread_step
		var direction: Vector2 = Vector2.RIGHT.rotated(rotation + spread_offset)
		var projectile: PulseProjectile = projectile_scene.instantiate() as PulseProjectile
		projectile.setup(direction, projectile_damage, projectile_speed, weapon["color"])
		if final_tier and active_weapon_id == "arc_repeater":
			projectile.pierces = 1
		projectile.position = muzzle
		get_tree().current_scene.add_child(projectile)


func _draw() -> void:
	var body_color: Color = Color(1.0, 0.54, 0.2, 1.0) if _hit_flash > 0.0 else Color(0.2, 0.9, 0.8, 1.0)
	draw_circle(Vector2.ZERO, 12.0, Color(0.035, 0.09, 0.12, 1.0))
	draw_circle(Vector2.ZERO, 9.0, body_color)
	draw_line(Vector2(4.0, 0.0), Vector2(21.0, 0.0), Color(0.8, 0.96, 0.94, 1.0), 4.0, true)
