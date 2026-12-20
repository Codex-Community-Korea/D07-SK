extends RefCounted

const Regions = preload("res://expedition/regions.gd")
const Art = preload("res://expedition/art.gd")

# Only redraw the terrain and trail when the next waypoint changes.
static func draw_ground(canvas: CanvasItem, region: int, start: Vector2, target: Vector2, id: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4268 + region
	var area := Regions.WORLD.grow(-35)
	for i in 132:
		var p := Vector2(rng.randf_range(area.position.x,area.end.x),rng.randf_range(area.position.y,area.end.y))
		var size := rng.randf_range(0.65,1.45)
		match region:
			Regions.ARCTIC:
				_ice_marks(canvas,p,size)
			Regions.JUNGLE:
				_leaf_marks(canvas,p,size)
			Regions.DESERT:
				_sand_marks(canvas,p,size)
			Regions.FOREST:
				_spore_marks(canvas,p,size)
	if id == 14 and region == Regions.FOREST:
		_flight_site(canvas,target)
	elif id == 14:
		_medical_site(canvas,target)
	elif id == 7:
		_relay_site(canvas,target)
	elif id == 30:
		_flight_site(canvas,target)
	elif id == 29:
		_landing(canvas,target)
	elif id == 6 and target == Regions.SURVEY_SITE:
		_landing(canvas,Regions.LANDING)
	_trace(canvas,start,target)

static func _ice_marks(canvas: CanvasItem, p: Vector2, s: float) -> void:
	var tint := Color("b4e7f1",0.37)
	var joint := p+Vector2(7,-3)*s
	canvas.draw_line(p,joint,tint,1.4,true)
	canvas.draw_line(joint,p+Vector2(15,3)*s,tint,1.4,true)
	canvas.draw_line(joint,p+Vector2(9,-10)*s,tint,1.2,true)

static func _leaf_marks(canvas: CanvasItem, p: Vector2, s: float) -> void:
	var tint := Color("83b95a",0.36)
	for i in 3:
		var end := p+Vector2(-9+i*8,-8-absi(i-1)*3)*s
		canvas.draw_line(p,end,tint,2.5,true)
		canvas.draw_circle(end,2.2*s,Color("76a652",0.34))

static func _sand_marks(canvas: CanvasItem, p: Vector2, s: float) -> void:
	for i in 3:
		var center := p+Vector2(0,i*5)*s
		canvas.draw_arc(center,(12-i*2)*s,3.65,5.65,14,Color("f5bf77",0.32),1.5,true)

static func _trace(canvas: CanvasItem, start: Vector2, target: Vector2) -> void:
	var bend := (start + target) * 0.5 + Vector2(35 if target.x >= start.x else -35, 22)
	var points := PackedVector2Array()
	for i in 41:
		var t := float(i) / 40.0
		points.append(start*(1-t)*(1-t) + bend*2*t*(1-t) + target*t*t)
	for i in range(1, points.size()):
		canvas.draw_line(points[i-1],points[i],Color("08121b",0.5),5.0,true)
		canvas.draw_line(points[i-1],points[i],Color(Art.MINT,0.4),1.5,true)
		if i % 4 == 0:
			var direction := (points[i] - points[i-1]).normalized()
			canvas.draw_line(points[i]-direction*9,points[i]+direction*4,Color(Art.GOLD,0.7),3.0,true)
	canvas.draw_arc(target,20,0,TAU,40,Color(Art.GOLD,0.34),2.0,true)

static func _spore_marks(canvas: CanvasItem, p: Vector2, s: float) -> void:
	for i in 4:
		var dot := p+Vector2.from_angle(i*2.4)*(3+i*2)*s
		canvas.draw_circle(dot,(2.4-i*0.35)*s,Color("63dcca",0.38))
	canvas.draw_arc(p,12*s,0.1,2.2,14,Color("a25cce",0.34),1.5,true)

static func _oval(canvas: CanvasItem, p: Vector2, radius: Vector2, tint: Color) -> void:
	var outline := PackedVector2Array()
	for i in 40:
		var a := TAU*i/40.0
		outline.append(p+Vector2(cos(a),sin(a))*radius)
	canvas.draw_colored_polygon(outline,tint)

static func _ring(canvas: CanvasItem, p: Vector2, radius: Vector2, tint: Color, width: float) -> void:
	var outline := PackedVector2Array()
	for i in 49:
		var a := TAU*i/48.0
		outline.append(p+Vector2(cos(a),sin(a))*radius)
	canvas.draw_polyline(outline,tint,width,true)

static func _landing(canvas: CanvasItem, p: Vector2) -> void:
	# Burned soil, landing struts and scattered fragments around the shuttle.
	_oval(canvas,p,Vector2(132,83),Color("101821",0.34))
	_oval(canvas,p,Vector2(92,54),Color("17141f",0.28))
	_ring(canvas,p,Vector2(119,72),Color("80705c",0.5),2)
	for i in 85:
		var a := i*2.39996
		var d := sqrt((i+0.5)/85.0)
		var grit := p+Vector2(cos(a)*123,sin(a)*76)*d
		var tint := Color("8a786a",0.42) if i % 3 == 0 else Color("242131",0.59)
		canvas.draw_line(grit,grit+Vector2(3+i%5,-1-i%3),tint,1.5,true)
	for i in 14:
		var a := TAU*i/14.0
		var start := p+Vector2(cos(a)*95,sin(a)*59)
		var end := p+Vector2(cos(a+0.035)*145,sin(a+0.035)*91)
		canvas.draw_line(start,end,Color("342536",0.8),3,true)
		if i % 2 == 0:
			canvas.draw_line(start,end,Color("bd8560",0.46),1,true)
	for i in 8:
		var a := i*2.4
		var shard := p+Vector2(cos(a)*116,sin(a)*70)
		canvas.draw_line(shard,shard+Vector2(10,-4),Color("9ba6a0",0.68),3,true)

static func _flight_site(canvas: CanvasItem, p: Vector2) -> void:
	_oval(canvas,p,Vector2(125,76),Color("653a2c",0.21))
	for i in 6:
		var a := i*TAU/6.0
		var line := PackedVector2Array()
		for j in 8:
			var angle := a+j*0.055
			line.append(p+Vector2(cos(angle)*112,sin(angle)*67))
		canvas.draw_polyline(line,Color("f2b569",0.48),2,true)
	for i in 5:
		var v := p+Vector2(-95-i*10,14+i*4)
		canvas.draw_line(v,v+Vector2(27,-13),Color("5b4032",0.64),4,true)
	for i in 7:
		var a := i*2.4
		var v := p+Vector2(cos(a)*95,sin(a)*55)
		canvas.draw_line(v,v+Vector2(10,3),Color("caa280",0.72),3,true)

static func _medical_site(canvas: CanvasItem, p: Vector2) -> void:
	_oval(canvas,p,Vector2(105,69),Color("172b1f",0.29))
	for i in 7:
		var a := i*TAU/7.0+sin(i*2.1)*0.14
		var root := PackedVector2Array()
		for j in 7:
			var t := j/6.0
			var angle := a+sin(t*PI)*0.34
			var reach := 0.40+t*(0.78+sin(i*2.3)*0.12)
			root.append(p+Vector2(cos(angle)*112,sin(angle)*71)*reach)
		canvas.draw_polyline(root,Color("34472b",0.62),4,true)
		canvas.draw_line(root[3],root[3]+Vector2.from_angle(a+0.9)*16,Color("73834a",0.53),2,true)
		canvas.draw_circle(root[6],2.5,Color("91ad55",0.48))

static func _relay_site(canvas: CanvasItem, p: Vector2) -> void:
	_oval(canvas,p,Vector2(139,89),Color("304e65",0.62))
	_ring(canvas,p,Vector2(128,80),Color("b8e8f5",0.63),3)
	_ring(canvas,p,Vector2(96,58),Color("87b9d3",0.48),1.5)
	for i in 12:
		var a := i*TAU/12.0
		var inner := p+Vector2(cos(a)*101,sin(a)*62)
		var outer := p+Vector2(cos(a)*120,sin(a)*75)
		canvas.draw_line(inner,outer,Color("d0eefa",0.65),2,true)
		if i % 2 == 0:
			canvas.draw_line(outer,outer+Vector2(13,8),Color("c3e3ee",0.48),1.5,true)
