extends Node2D

const Art = preload("res://expedition/art.gd")
const SOIL = preload("res://assets/field/soil.png")
const EDGE = Vector2(1728,1152)
const GROVES = [
	[-185, 125, 8, 164], [298,-92,9,160], [-382,-93,10,116], [393,244,8,194],
	[-395,345,9,180], [158,-380,8,170], [-639,-684,10,165], [824,642,9,150],
	[-1215,690,11,198], [1184,430,15,126], [12,-960,15,125], [-230,-123,11,140]
]
var groves: Array[Array] = []
var clearings: Array[Vector2] = []

func _ready() -> void:
	for side in [-1,1]:
		_wall(Vector2(side*(EDGE.x+15),0), Vector2(30, EDGE.y*2))
		_wall(Vector2(0,side*(EDGE.y+15)), Vector2(EDGE.x*2,30))
	for spec in GROVES:
		_plant(Vector2(spec[0],spec[1]),spec[2],spec[3])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7721
	for i in 220:
		var p := Vector2(rng.randf_range(-1640,1640), rng.randf_range(-1030,1080))
		if p.length() < 460 or clearings.any(func(v): return p.distance_to(v) < 166):
			continue
		if groves.any(func(g): return p.distance_to(g[0]) < 204):
			continue
		_plant(p, rng.randi_range(8,10), rng.randi_range(105,208))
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
	# Offset the mirrored tile seams from the landing zone.
	var seam := Vector2(740, 492)
	for x in [-1,1]:
		for y in [-1,1]:
			draw_set_transform(seam, 0, Vector2(x,y))
			var span := EDGE - Vector2(x,y)*seam
			draw_texture_rect_region(SOIL, Rect2(Vector2.ZERO,span),
				Rect2(Vector2.ZERO,span/1.62),Color(0.8,0.87,0.96))
	draw_set_transform(Vector2.ZERO)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1429
	for i in 520:
		var p := Vector2(rng.randf_range(-1710,1710), rng.randf_range(-1140,1140))
		draw_circle(p, rng.randf_range(0.6,1.8), Color(Art.MINT,0.52))
	for g in groves:
		var p: Vector2 = g[0]
		var size: float = g[2]
		var color := Color("bc47ff") if g[1] == 9 else Art.MINT
		Art.shadow(self,p,size*0.51)
		Art.glow(self,p - Vector2(0,size*0.25),size*0.76,color,0.19)
		Art.sprite(self,g[1],p-Vector2(0,size*0.23),size)
	draw_rect(Rect2(-EDGE,EDGE*2),Color("408e92"),false,6)

func blocked(p: Vector2) -> bool:
	for g in groves:
		if p.distance_to(g[0]) < g[2]*0.42:
			return true
	return false
