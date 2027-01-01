## Minimapa: salas visitadas, vecinas conocidas, la del jefe, los cofres y tus compañeros.
extends Control

var map: Dictionary
var visited := {}
var current := Vector2i.ZERO
var chests: Array = []:
	set(v):
		if v != chests:
			chests = v
			queue_redraw()
var allies: Array = []  # posiciones de los compañeros
var secret = null:  # sala oculta, una vez descubierta
	set(v):
		secret = v
		queue_redraw()
var lair = null:  # guarida de la bestia legendaria, mientras viva
	set(v):
		if v != lair:
			lair = v
			queue_redraw()


func _draw() -> void:
	if map.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.025, 0.55))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.83, 0.64, 0.3, 0.35), false, 1.0)
	var known := visited.duplicate()
	for c in visited:
		for d in map["rooms"][c]["doors"]:
			var ahead: Vector2i = c + d - current
			if not known.has(c + d) and absi(ahead.x) + absi(ahead.y) <= 2:
				known[c + d] = false
	var mid := size / 2
	for c in known:
		var p: Vector2 = mid + Vector2(c - current) * 22.0
		if absf(p.x - mid.x) > mid.x - 10 or absf(p.y - mid.y) > mid.y - 10:
			continue
		var col := Color(0.7, 0.7, 0.75) if visited.has(c) else Color(0.35, 0.35, 0.4)
		# La del jefe solo se reconoce cuando la tienes al lado.
		if c == map["boss"] and (visited.has(c) or absi(c.x - current.x) + absi(c.y - current.y) <= 1):
			col = Color(0.8, 0.15, 0.15)
		if c == current:
			col = Color(0.3, 0.6, 1.0)
		for d in map["rooms"][c]["doors"]:
			draw_line(p, p + Vector2(d) * 11.0, Color(0.6, 0.6, 0.6), 3.0)
		draw_rect(Rect2(p - Vector2(8, 8), Vector2(16, 16)), col)
		if c in chests and visited.has(c):
			draw_rect(Rect2(p - Vector2(4, 3), Vector2(8, 6)), Color(1.0, 0.78, 0.2))
		if lair != null and c == lair:
			draw_circle(p, 5.0, Color(1.0, 0.35, 0.1))
	if secret != null:
		var spot: Vector2 = mid + Vector2(secret - current) * 22.0
		if absf(spot.x - mid.x) <= mid.x - 10 and absf(spot.y - mid.y) <= mid.y - 10:
			draw_rect(Rect2(spot - Vector2(7, 7), Vector2(14, 14)), Color(0.7, 0.45, 1.0))
	for pos in allies:
		var at: Vector2 = mid + (Vector2(pos.x, pos.z) / 20.0 - Vector2(current)) * 22.0
		draw_circle(at.clamp(Vector2(4, 4), size - Vector2(4, 4)), 3.5, Color(0.45, 1.0, 0.55))
