## Barra simple (vida, resistencia).
extends Control

var ratio := 1.0:
	set(v):
		ratio = clamp(v, 0.0, 1.0)
		queue_redraw()
var color := Color.RED


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(Vector2(2, 2), Vector2((size.x - 4) * ratio, size.y - 4)), color)
