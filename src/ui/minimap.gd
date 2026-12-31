## Minimapa: salas visitadas, vecinas conocidas y la del jefe.
extends Control

var map: Dictionary
var visited := {}
var current := Vector2i.ZERO


func _draw() -> void:
	if map.is_empty():
		return
	var known := visited.duplicate()
	for c in visited:
		for d in map["rooms"][c]["doors"]:
			if not known.has(c + d):
				known[c + d] = false
	var mid := size / 2
	for c in known:
		var p: Vector2 = mid + Vector2(c - current) * 22.0
		if absf(p.x - mid.x) > mid.x - 10 or absf(p.y - mid.y) > mid.y - 10:
			continue
		var col := Color(0.7, 0.7, 0.75) if visited.has(c) else Color(0.35, 0.35, 0.4)
		if c == map["boss"]:
			col = Color(0.8, 0.15, 0.15)
		if c == current:
			col = Color(0.3, 0.6, 1.0)
		for d in map["rooms"][c]["doors"]:
			draw_line(p, p + Vector2(d) * 11.0, Color(0.6, 0.6, 0.6), 3.0)
		draw_rect(Rect2(p - Vector2(8, 8), Vector2(16, 16)), col)
