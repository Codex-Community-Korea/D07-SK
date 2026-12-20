extends RefCounted

const Art = preload("res://expedition/art.gd")
enum Kind { PART, REPAIR, SHIELD, BOOST }
const COLORS := [Art.GOLD,Art.MINT,Color("80ceff"),Color("d2a0ff")]
const LABELS := ["부품 +1","생명력 +1","보호막 +1","연사 강화"]
const LIFETIME := 14.0

var drops: Array[Dictionary] = []
var supplies: Array[int] = []
var next_part := true
var notice := ""
var notice_time := 0.0
var notice_color := Art.GOLD

# Alternating parts and a shuffled supply bag prevents long dry spells.
func drop(at: Vector2) -> void:
	var kind: int = Kind.PART
	if not next_part:
		if supplies.is_empty():
			supplies = [Kind.REPAIR,Kind.SHIELD,Kind.BOOST]
			supplies.shuffle()
		kind = supplies.pop_back()
	next_part = not next_part
	drops.append({"pos":at,"kind":kind,"age":0.0})

func _grant(player, kind: int) -> void:
	if kind == Kind.REPAIR and player.current_health >= player.max_health:
		kind = Kind.SHIELD
	if (kind == Kind.SHIELD and player.shields >= 2) or (kind == Kind.BOOST and player.boost >= 11.0):
		kind = Kind.PART
	match kind:
		Kind.PART:
			player.parts += 1
		Kind.REPAIR:
			player.heal(1)
		Kind.SHIELD:
			player.shields += 1
		Kind.BOOST:
			player.boost = minf(12.0,player.boost+6.0)
	notice = LABELS[kind]
	notice_color = COLORS[kind]
	notice_time = 1.6

func tick(delta: float, player) -> void:
	notice_time = maxf(0.0,notice_time-delta)
	for i in range(drops.size()-1,-1,-1):
		var item: Dictionary = drops[i]
		item.age += delta
		if item.age < 0.22:
			continue
		var position: Vector2 = item.pos
		if position.distance_to(player.position) < 106.0:
			item.pos = position.move_toward(player.position,delta*430.0)
			if item.pos.distance_to(player.position) < 22.0:
				_grant(player,item.kind)
				drops.remove_at(i)
				continue
		if item.age >= LIFETIME:
			if item.kind == Kind.PART:
				_grant(player,Kind.PART)
			drops.remove_at(i)

# The final enemy can die on the frame before the map closes.
func recover_parts(player) -> void:
	for item in drops:
		if item.kind == Kind.PART:
			player.parts += 1
	clear()

func clear() -> void:
	drops.clear()
	notice_time = 0.0

func draw(node: CanvasItem) -> void:
	for item in drops:
		var age: float = item.age
		var color: Color = COLORS[item.kind]
		var pos: Vector2 = item.pos
		var lift: float = 7.0+sin(age*4.5)*2.0+sin(minf(age/0.38,1.0)*PI)*15.0
		Art.shadow(node,pos,10)
		pos.y -= lift
		Art.glow(node,pos,23,color,0.52)
		draw_icon(node,pos,item.kind)

static func draw_icon(node: CanvasItem, pos: Vector2, kind: int) -> void:
	var color: Color = COLORS[kind]
	node.draw_set_transform(pos)
	node.draw_circle(Vector2.ZERO,10,Color("0c1726"))
	node.draw_arc(Vector2.ZERO,10,0,TAU,28,Color(color,0.76),1.2,true)
	match kind:
		Kind.PART:
			node.draw_colored_polygon(PackedVector2Array([Vector2(0,-7),Vector2(5,0),Vector2(0,7),Vector2(-5,0)]),color)
			node.draw_line(Vector2(0,-4),Vector2(0,4),Color("915022"),1.6)
		Kind.REPAIR:
			node.draw_rect(Rect2(-6,-2,12,4),color)
			node.draw_rect(Rect2(-2,-6,4,12),color)
		Kind.SHIELD:
			node.draw_colored_polygon(PackedVector2Array([Vector2(-5,-4),Vector2(0,-6),Vector2(5,-4),Vector2(4,3),Vector2(0,7),Vector2(-4,3)]),color)
		Kind.BOOST:
			for x in [-4,1]:
				node.draw_polyline(PackedVector2Array([Vector2(x,-5),Vector2(x+4,0),Vector2(x,5)]),color,2,true)
	node.draw_set_transform(Vector2.ZERO)
