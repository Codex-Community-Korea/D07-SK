extends RefCounted

const SHEET = preload("res://assets/field/atlas.png")
const ZONES = preload("res://assets/field/biomes.png")
const MINT = Color("65ffdb")
const GOLD = Color("ffb660")
const PINK = Color("ff5276")

# Atlas cells are centered. Footprints and labels use the same anchor as their object.
static func sprite(node: CanvasItem, id: int, center: Vector2, side: float, tint := Color.WHITE) -> void:
	var atlas := ZONES if id >= 16 else SHEET
	id %= 16
	var cell := Vector2(atlas.get_size()) / 4
	var src := Rect2(Vector2(id % 4, floori(id / 4.0)) * cell, cell).grow(-3)
	var extent := Vector2.ONE * side
	node.draw_texture_rect_region(atlas, Rect2(center - extent/2, extent), src, tint)

static func glow(node: CanvasItem, pos: Vector2, radius: float, color: Color, alpha := 0.16) -> void:
	for i in range(1, 8):
		node.draw_circle(pos, radius*i/7, Color(color, alpha*(8-i)/28))

static func shadow(node: CanvasItem, pos: Vector2, size: float) -> void:
	node.draw_set_transform(pos, 0, Vector2(1, 0.34))
	node.draw_circle(Vector2.ZERO, size, Color(0, 0.02, 0.05, 0.65))
	node.draw_set_transform(Vector2.ZERO)
