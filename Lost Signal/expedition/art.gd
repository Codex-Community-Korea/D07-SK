extends RefCounted

const SHEET = preload("res://assets/field/atlas.png")
const ZONES = preload("res://assets/field/biomes.png")
const SUIT = preload("res://assets/field/ranger_suit.png")
const WEAPONS := {
	"pulse_rifle": preload("res://assets/field/pulse_rifle.png"),
	"scattergun": preload("res://assets/field/scattergun.png"),
	"arc_repeater": preload("res://assets/field/arc_repeater.png")
}
const GRIP := Vector2(0,-17)
const MUZZLE_LENGTH := 32.4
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

static func weapon(node: CanvasItem, id: String, center: Vector2, width: float) -> void:
	var size := Vector2(width,width*0.4)
	node.draw_texture_rect(WEAPONS[id],Rect2(center-size*0.5,size),false)

# The sprite sheet holds only the suit. Flip the stock with the barrel, not the helmet.
static func operative(node: CanvasItem, at: Vector2, frame: int, weapon_id: String, scale: float = 1.0, angle: float = 0.0, tint := Color.WHITE) -> void:
	var side: float = -1.0 if cos(angle) < 0.0 else 1.0
	var cell: float = SUIT.get_height()
	node.draw_set_transform(at,-angle,Vector2(side,1)*scale)
	node.draw_texture_rect_region(SUIT,Rect2(-39,-41,68,68),Rect2(frame*cell,0,cell,cell),tint)
	# Each 80 x 32 texture has its grip at (24, 13), muzzle at (78, 13).
	node.draw_set_transform(at+GRIP.rotated(-angle)*scale,0,Vector2(1,side)*scale)
	weapon(node,weapon_id,Vector2(9.6,1.8),48.0)
	node.draw_set_transform(Vector2.ZERO)

static func glow(node: CanvasItem, pos: Vector2, radius: float, color: Color, alpha := 0.16) -> void:
	for i in range(1, 8):
		node.draw_circle(pos, radius*i/7, Color(color, alpha*(8-i)/28))

static func shadow(node: CanvasItem, pos: Vector2, size: float) -> void:
	node.draw_set_transform(pos, 0, Vector2(1, 0.34))
	node.draw_circle(Vector2.ZERO, size, Color(0, 0.02, 0.05, 0.65))
	node.draw_set_transform(Vector2.ZERO)
