## Barra simple (vida, resistencia).
extends Control

const Style = preload("res://src/ui/style.gd")

var ratio := 1.0:
	set(v):
		ratio = clamp(v, 0.0, 1.0)
		queue_redraw()
var color := Color.RED

var _back := StyleBoxFlat.new()
var _fill := StyleBoxFlat.new()


func _draw() -> void:
	var round := int(minf(size.y / 2.0, 5.0))
	_back.bg_color = Color(0.02, 0.015, 0.025, 0.82)
	_back.set_corner_radius_all(round)
	_back.border_color = Color(Style.GOLD, 0.45)
	_back.set_border_width_all(1)
	draw_style_box(_back, Rect2(Vector2.ZERO, size))
	var width := (size.x - 4) * ratio
	if width < 1.0:
		return
	_fill.bg_color = color
	_fill.set_corner_radius_all(maxi(round - 2, 0))
	draw_style_box(_fill, Rect2(2, 2, width, size.y - 4))
	# Brillo arriba y sombra abajo: da volumen.
	draw_rect(Rect2(3, 2, maxf(width - 2, 0), (size.y - 4) * 0.4), Color(1, 1, 1, 0.2))
	draw_rect(Rect2(3, size.y - 2 - (size.y - 4) * 0.25, maxf(width - 2, 0), (size.y - 4) * 0.25), Color(0, 0, 0, 0.22))
