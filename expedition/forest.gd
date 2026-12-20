extends Node2D

const Art = preload("res://expedition/art.gd")
const Regions = preload("res://expedition/regions.gd")
const Scenery = preload("res://expedition/scenery.gd")
const GROUND = preload("res://assets/field/ground.png")
const TERRAIN = preload("res://expedition/terrain.gdshader")
const CELLS := [Vector2(1,0),Vector2(1,1),Vector2(0,1),Vector2(0,0)]
const TINTS := [Vector3(0.75,0.87,0.98),Vector3(0.48,0.78,0.72),Vector3(0.84,0.83,0.77),Vector3(0.54,0.66,0.69)]
# x, y, local decor slot, sprite size. Keep approaches to objectives and spawn lanes clear.
const STAGE_GROVES := [
	[[-365,-235,0,156],[-400,180,2,146],[436,-255,1,158],[390,245,0,174],[-155,315,2,138],[-170,-65,1,135],[132,166,0,162]],
	[[-414,-245,0,172],[-375,215,1,150],[142,-255,2,155],[427,264,1,158],[-121,90,0,150],[168,-35,1,142],[-80,-278,2,132]],
	[[-444,-218,1,164],[-210,-100,2,137],[-114,212,0,156],[170,62,1,135],[360,-159,2,155],[310,320,0,108]],
	[[-408,28,2,148],[-201,-270,0,160],[-179,122,1,160],[82,-124,0,179],[46,242,2,125],[400,65,1,158]],
	[[-465,-68,2,124],[-210,-74,0,175],[-153,125,1,189],[-290,285,2,124],[228,-269,0,170],[260,-50,1,174],[271,308,2,117]],
	[[-430,150,0,168],[-140,258,1,147],[-225,-46,2,136],[71,-214,1,150],[168,24,0,163],[380,219,2,160],[422,-39,1,125]],
	[[-387,24,1,127],[-221,-245,2,146],[-175,166,0,135],[0,-135,1,168],[190,-195,2,129],[296,280,0,138],[430,-18,2,108]],
	[[-409,-225,0,171],[-277,9,2,134],[-111,246,1,158],[91,-88,0,139],[303,245,2,160],[450,46,1,143]]
]
var groves: Array[Array] = []
var stage_index := -1
var biome := Regions.FOREST
var terrain := ShaderMaterial.new()
var obstacles := Node2D.new()
var trail_start := Vector2.ZERO
var trail_end := Vector2.ZERO
var target_id := 0

func _ready() -> void:
	var floor_sprite := Sprite2D.new()
	floor_sprite.texture = GROUND
	floor_sprite.position = Regions.CENTER
	floor_sprite.scale = Regions.WORLD.size / GROUND.get_size()
	terrain.shader = TERRAIN
	floor_sprite.material = terrain
	floor_sprite.z_index = -1
	add_child(floor_sprite)
	add_child(obstacles)
	for side in [-1,1]:
		_wall(Regions.CENTER + Vector2(side*(Regions.SPAN.x+15),0), Vector2(30, Regions.WORLD.size.y))
		_wall(Regions.CENTER + Vector2(0,side*(Regions.SPAN.y+15)), Vector2(Regions.WORLD.size.x,30))

func configure_stage(index: int, region: int) -> void:
	if index == stage_index:
		return
	stage_index = index
	biome = region
	terrain.set_shader_parameter("terrain_cell",CELLS[biome])
	terrain.set_shader_parameter("terrain_tint",TINTS[biome])
	for child in obstacles.get_children():
		child.queue_free()
	groves.clear()
	for spec in STAGE_GROVES[index]:
		_plant(Vector2(spec[0],spec[1]),Regions.DECOR[biome][spec[2]],spec[3])
	groves.sort_custom(func(a,b): return a[0].y < b[0].y)
	queue_redraw()

func trace(start: Vector2, target: Vector2, id: int) -> void:
	trail_start = start
	trail_end = target
	target_id = id
	queue_redraw()

func _wall(p: Vector2, size: Vector2, prop := false) -> void:
	var body := StaticBody2D.new()
	var hit := CollisionShape2D.new()
	hit.shape = RectangleShape2D.new()
	hit.shape.size = size
	body.position = p
	body.add_child(hit)
	if prop:
		obstacles.add_child(body)
	else:
		add_child(body)

func _plant(p: Vector2, id: int, size: int) -> void:
	groves.append([p,id,size])
	_wall(p, Vector2(size*0.61,size*0.34),true)

func _draw() -> void:
	if stage_index < 0:
		return
	Scenery.draw_ground(self,biome,trail_start,trail_end,target_id)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1429 + stage_index
	for i in 180:
		var p := Vector2(rng.randf_range(Regions.WORLD.position.x,Regions.WORLD.end.x), rng.randf_range(Regions.WORLD.position.y,Regions.WORLD.end.y))
		draw_circle(p, rng.randf_range(0.6,1.8), Color(Regions.COLORS[biome],0.42))
	for g in groves:
		var p: Vector2 = g[0]
		var size: float = g[2]
		var color: Color = Color("bc47ff") if g[1] == 9 else Regions.COLORS[biome]
		Art.shadow(self,p,size*0.51)
		if g[1] in [8,9,10,17,27]:
			Art.glow(self,p - Vector2(0,size*0.25),size*0.76,color,0.19)
		Art.sprite(self,g[1],p-Vector2(0,size*0.23),size)
	draw_rect(Regions.WORLD,Color(Regions.COLORS[biome],0.68),false,6)

func blocked(p: Vector2) -> bool:
	for g in groves:
		if p.distance_to(g[0]) < g[2]*0.42:
			return true
	return false
