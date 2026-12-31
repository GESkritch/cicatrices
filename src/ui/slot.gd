## Una casilla de la barra: arma, habilidad o frasco, con su tecla y su recarga.
extends Control

const Icons = preload("res://src/ui/icons.gd")
const Style = preload("res://src/ui/style.gd")

var icon := ""
var key := ""
var corner := ""  # coste o cantidad
var tint := Color(0.86, 0.8, 0.68)
var charge := 0.0  # parte de la recarga que falta, de 0 a 1
var wait := 0.0  # segundos que faltan
var active := false  # arma en la mano o habilidad en curso
var usable := true
var urgent := false  # late: úsalo ahora
var seen := ""


## Solo se vuelve a dibujar cuando algo cambia.
func refresh() -> void:
	var now := "%s|%s|%s|%.2f|%d|%s|%s|%s|%s" % [icon, key, corner, charge, ceili(wait), active, usable, urgent,
		Time.get_ticks_msec() / 90 if urgent else 0]
	if now != seen:
		seen = now
		queue_redraw()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, Color(0.05, 0.045, 0.05, 0.86))
	if active:
		draw_rect(box.grow(-2), Color(Style.GOLD, 0.2))
	var color := tint if usable else Color(0.42, 0.4, 0.4)
	if urgent:
		color = Color(1.0, 0.35, 0.2).lerp(Color(1.0, 0.85, 0.4), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012))
	if icon != "":
		Icons.draw(self, icon, box.grow(-size.x * 0.2), color)
	if charge > 0.0:
		var center := size / 2.0
		var points := PackedVector2Array([center])
		var steps := 20
		for i in steps + 1:
			var a := -PI / 2 + TAU * (1.0 - charge) + TAU * charge * i / steps
			# El abanico llega hasta el borde cuadrado de la casilla.
			var dir := Vector2(cos(a), sin(a))
			points.append(center + dir * (size.x / 2.0 - 1.0) / maxf(absf(dir.x), absf(dir.y)))
		if charge > 0.02:
			draw_colored_polygon(points, Color(0, 0, 0, 0.66))
	var edge := Style.GOLD if active or urgent else Color(Style.GOLD, 0.34)
	draw_rect(box, edge, false, 2.5 if active or urgent else 1.0)
	var font := get_theme_default_font()
	if wait > 0.0:
		draw_string_outline(font, Vector2(0, size.y / 2 + 7), str(ceili(wait)), HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, 6, Color.BLACK)
		draw_string(font, Vector2(0, size.y / 2 + 7), str(ceili(wait)), HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color.WHITE)
	if key != "":
		draw_rect(Rect2(-3, -7, 17, 15), Color(0.02, 0.02, 0.02, 0.95))
		draw_rect(Rect2(-3, -7, 17, 15), Color(Style.GOLD, 0.6), false, 1.0)
		draw_string(font, Vector2(-3, 5), key, HORIZONTAL_ALIGNMENT_CENTER, 17, 12, Color(1.0, 0.92, 0.7))
	if corner != "":
		draw_string_outline(font, Vector2(0, size.y - 3), corner, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 3, 12, 5, Color.BLACK)
		draw_string(font, Vector2(0, size.y - 3), corner, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 3, 12, Color(1.0, 0.72, 0.4))
