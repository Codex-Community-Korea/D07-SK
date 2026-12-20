extends Node2D

const Art = preload("res://expedition/art.gd")
const Regions = preload("res://expedition/regions.gd")
const GROUND = preload("res://assets/field/ground.png")
const TERRAIN = preload("res://expedition/terrain.gdshader")
const GROVES = [
	[-185, 125, 8, 164], [298,-92,9,160], [-382,-93,10,116], [393,244,8,194],
	[-395,345,9,180], [158,-380,8,170], [-1060,-840,17,170], [824,642,9,150],
	[-2650,620,11,217], [1460,-1730,15,148], [-2460,-1820,15,122], [-230,-123,11,140],
	[-1050,80,21,178], [-1190,-150,22,142], [-972,272,23,156], [-1340,300,21,150],
	[246,-792,26,193], [-240,-885,25,148], [445,-1050,27,180],
	[-1830,-1300,18,145], [-1970,-1440,19,188], [-1470,-1130,17,196]
]
var groves: Array[Array] = []
var clearings: Array[Vector2] = []
var ground_specks := PackedVector2Array()

func _ready() -> void:
	var floor_sprite := Sprite2D.new()
	floor_sprite.texture = GROUND
	floor_sprite.position = Regions.CENTER
	floor_sprite.scale = Regions.WORLD.size / GROUND.get_size()
	floor_sprite.material = ShaderMaterial.new()
	floor_sprite.material.shader = TERRAIN
	floor_sprite.z_index = -1
	add_child(floor_sprite)
	for side in [-1,1]:
		_wall(Regions.CENTER + Vector2(side*(Regions.SPAN.x+15),0), Vector2(30, Regions.WORLD.size.y))
		_wall(Regions.CENTER + Vector2(0,side*(Regions.SPAN.y+15)), Vector2(Regions.WORLD.size.x,30))
	for spec in GROVES:
		_plant(Vector2(spec[0],spec[1]),spec[2],spec[3])
	var speck_rng := RandomNumberGenerator.new()
	speck_rng.seed = 1429
	for i in 520:
		ground_specks.append(Vector2(speck_rng.randf_range(-630,2420),speck_rng.randf_range(-470,1550)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7721
	for i in 790:
		var p := Regions.CENTER + Vector2(rng.randf_range(-2980,2980), rng.randf_range(-1930,1930))
		if p.length() < 460 or clearings.any(func(v): return p.distance_to(v) < 166):
			continue
		# Leave walkable routes across the first three biome boundaries.
		if (absf(p.y) < 122 and p.x > -1040 and p.x < 50) or (p.y > -915 and p.y < 0 and (absf(p.x+825) < 125 or absf(p.x) < 115)):
			continue
		if groves.any(func(g): return p.distance_to(g[0]) < 204):
			continue
		var choices: Array = Regions.DECOR[Regions.at(p)]
		_plant(p, choices[rng.randi_range(0,2)], rng.randi_range(108,198))
	groves.sort_custom(func(a,b): return a[0].y < b[0].y)

func _wall(p: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	var hit := CollisionShape2D.new()
	hit.shape = RectangleShape2D.new()
	hit.shape.size = size
	body.position = p
	body.add_child(hit)
	add_child(body)

func _plant(p: Vector2, id: int, size: int) -> void:
	groves.append([p,id,size])
	_wall(p, Vector2(size*0.61,size*0.34))

func _draw() -> void:
	for p in ground_specks:
		draw_circle(p,1.1,Color(Art.MINT,0.52))
	for g in groves:
		var p: Vector2 = g[0]
		var size: float = g[2]
		var color := Color("bc47ff") if g[1] == 9 else Art.MINT
		Art.shadow(self,p,size*0.51)
		if g[1] in [8,9,10,17,27]:
			Art.glow(self,p - Vector2(0,size*0.25),size*0.76,color,0.19)
		Art.sprite(self,g[1],p-Vector2(0,size*0.23),size)
	draw_rect(Regions.WORLD,Color("408e92"),false,6)

func blocked(p: Vector2) -> bool:
	for g in groves:
		if p.distance_to(g[0]) < g[2]*0.42:
			return true
	return false
