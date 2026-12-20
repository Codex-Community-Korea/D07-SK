extends Node2D

const Regions = preload("res://expedition/regions.gd")
const Art = preload("res://expedition/art.gd")

const HIT := 0
const DEATH := 1
const PALE := Color("e7fff4")
const PALETTES := [
	Color("83ddff"),
	Color("a6ef79"),
	Color("ffb966"),
	Color("f46bcb"),
]

var kind := HIT
var region := Regions.FOREST
var carrier := false
var _age := 0.0
var _duration := 0.24
var _particles: Array[Dictionary] = []


func setup(effect_kind: int, effect_region: int, is_carrier: bool) -> void:
	kind = effect_kind
	region = effect_region
	carrier = is_carrier
	_duration = 0.9 if kind == DEATH else 0.24


func _ready() -> void:
	add_to_group("field_effects")
	z_index = 12
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var count := 30 if kind == DEATH else 7
	for i in count:
		var angle := TAU * float(i) / count + rng.randf_range(-0.18, 0.18)
		_particles.append({
			"direction": Vector2.from_angle(angle),
			"speed": rng.randf_range(70, 155) if kind == DEATH else rng.randf_range(30, 70),
			"lift": rng.randf_range(8, 34) if kind == DEATH else rng.randf_range(3, 10),
			"size": rng.randf_range(2.5, 6) if kind == DEATH else rng.randf_range(1.5, 3),
			"spin": rng.randf_range(-7, 7),
			"phase": rng.randf_range(0, TAU),
		})
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_age / _duration, 0, 1)
	var fade := 1.0 - smoothstep(0.48, 1.0, t)
	var tint: Color = Color("a8ff6a") if carrier else PALETTES[region]
	var burst := 1.0 - pow(1.0 - t, 3.0)
	var radius := lerpf(5.0, 68.0 if kind == DEATH else 20.0, burst)

	# Flatten the expanding ring onto the ground.
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.48))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(tint, fade * 0.85), 3, true)
	if kind == DEATH:
		for i in 6:
			var a := TAU * i / 6.0 + t * 0.22
			draw_arc(Vector2.ZERO, radius * 0.78, a, a + 0.48, 9, Color(PALE, fade * 0.46), 1.5, true)
	draw_set_transform(Vector2.ZERO)

	if kind == DEATH and t < 0.38:
		var ghost := 1.0 - smoothstep(0.0, 0.38, t)
		var sprite_id: int = Regions.BEASTS[region] if region != Regions.FOREST or carrier else 4
		var side := 72.0 if sprite_id >= 16 else (66.0 if carrier else 54.0)
		Art.sprite(self, sprite_id, Vector2(0, -5 - t * 18), side * (1 - t * 0.35), Color(1.5, 1.3, 1.5, ghost * 0.8))

	# A brief light at the center and rotating fragments above it.
	var flash := maxf(0, 1.0 - t * 4.0)
	if flash > 0:
		for i in range(4, 0, -1):
			draw_circle(Vector2.ZERO, float(i) * (3.5 if kind == DEATH else 2.0), Color(tint, flash * 0.13))
		draw_circle(Vector2.ZERO, 4 if kind == DEATH else 2, Color(PALE, flash))
	for particle: Dictionary in _particles:
		var direction: Vector2 = particle.direction
		var speed: float = particle.speed
		var lift: float = particle.lift
		var size: float = particle.size * (1.0 - t * 0.55)
		var point := direction * speed * _age * (1.0 - t * 0.28)
		point.y = point.y * 0.65 - lift * 4.0 * t * (1.0 - t)
		var tail := point - direction * size * 2.6
		draw_line(tail, point, Color(tint, fade * 0.55), maxf(1, size * 0.55), true)
		draw_set_transform(point, float(particle.phase) + float(particle.spin) * _age)
		draw_colored_polygon(PackedVector2Array([
			Vector2(size * 1.6, 0), Vector2(0, -size),
			Vector2(-size, 0), Vector2(0, size * 0.7)
		]), Color(tint, fade))
		draw_line(Vector2(0, -size), Vector2(size * 0.9, -size * 0.2), Color(PALE, fade), 1, true)
		draw_set_transform(Vector2.ZERO)
