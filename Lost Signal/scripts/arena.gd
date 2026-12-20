extends Node2D

const GRID_COLOR: Color = Color(0.09, 0.16, 0.18, 0.48)


func _draw() -> void:
	draw_rect(Rect2(-740.0, -540.0, 1480.0, 1080.0), Color(0.018, 0.04, 0.052, 1.0))
	for x: int in range(-704, 705, 64):
		draw_line(Vector2(x, -520.0), Vector2(x, 520.0), GRID_COLOR, 1.0)
	for y: int in range(-520, 521, 64):
		draw_line(Vector2(-720.0, y), Vector2(720.0, y), GRID_COLOR, 1.0)
	draw_rect(Rect2(-245.0, 63.0, 130.0, 54.0), Color(0.08, 0.19, 0.17, 1.0))
	draw_rect(Rect2(228.0, -170.0, 64.0, 110.0), Color(0.1, 0.14, 0.21, 1.0))
	draw_rect(Rect2(-740.0, -540.0, 1480.0, 1080.0), Color(0.15, 0.62, 0.5, 0.8), false, 3.0)
