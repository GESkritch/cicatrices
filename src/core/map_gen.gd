## Genera la fortaleza a partir de la semilla. Lógica pura (sin 3D), fácil de probar.
## Primero traza el camino entrada -> jefe y luego añade ramas: el camino existe siempre.
extends RefCounted

const SeedUtil = preload("res://src/core/seed_util.gd")
const Levels = preload("res://src/core/levels.gd")

const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const MIDDLE := ["patio", "columnas", "cuartel", "almacen", "armeria", "fuente", "pinchos", "capilla", "murallas"]
const SECRET_CHANCE := 0.4
const NAMES := {
	"entrada": "Portón de entrada", "trono": "Sala del comandante", "patio": "Patio de armas",
	"columnas": "Galería de columnas", "cuartel": "Cuartel", "almacen": "Almacén", "armeria": "Armería",
	"fuente": "Fuente curativa", "pinchos": "Pasillo de pinchos", "capilla": "Capilla en ruinas",
	"murallas": "Murallas rotas",
}


## Devuelve {rooms: {celda: {type, doors, index, main}}, start, boss, path}
static func generate(seed_text: String, level := 1) -> Dictionary:
	var r := SeedUtil.rng(seed_text, "mapa")
	var path: Array = []
	var sizes := Levels.path_rooms(level)
	var length := r.randi_range(sizes[0], sizes[1])
	while path.size() < length:
		path = [Vector2i.ZERO]
		while path.size() < length:
			var here: Vector2i = path[-1]
			var options: Array = []
			for d in [Vector2i(0, -1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
				if not path.has(here + d):
					options.append(here + d)
			if options.is_empty():
				break
			path.append(SeedUtil.pick(r, options))

	var rooms := {}
	for i in path.size():
		rooms[path[i]] = {"type": "", "doors": [], "main": true}
		if i > 0:
			_connect(rooms, path[i - 1], path[i])

	var branches := Levels.branches(level)
	var extra := r.randi_range(branches[0], branches[1])
	var tries := 0
	while extra > 0 and tries < 200:
		tries += 1
		var from: Vector2i = SeedUtil.pick(r, rooms.keys())
		var to: Vector2i = from + SeedUtil.pick(r, DIRS)
		if from == path[-1] or rooms.has(to):
			continue
		rooms[to] = {"type": "", "doors": [], "main": false}
		_connect(rooms, from, to)
		extra -= 1

	var bag: Array = []
	var index := 0
	for cell in rooms:
		if bag.is_empty():
			bag = MIDDLE.duplicate()
		var type: String = bag.pop_at(r.randi_range(0, bag.size() - 1))
		if cell == path[0]:
			type = "entrada"
		elif cell == path[-1]:
			type = "trono"
		rooms[cell]["type"] = type
		rooms[cell]["index"] = index
		index += 1
	var map := {"rooms": rooms, "start": path[0], "boss": path[-1], "path": path}
	_add_secret(map, SeedUtil.rng(seed_text, "secreto"))
	return map


## A veces, una sala oculta tras una pared agrietada. No es una pieza más del mapa: va aparte, en
## `map["secret"]`, para que ni los enemigos ni el reparto normal de cosas la usen.
static func _add_secret(map: Dictionary, r: RandomNumberGenerator) -> void:
	if r.randf() >= SECRET_CHANCE:
		return
	var rooms: Dictionary = map["rooms"]
	var options: Array = []
	for from in rooms:
		if from == map["start"] or from == map["boss"]:
			continue
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:  # al sur la pared es baja
			var cell: Vector2i = from + d
			if not rooms.has(cell) and DIRS.all(func(n): return cell + n == from or not rooms.has(cell + n)):
				options.append({"from": from, "dir": d, "cell": cell})
	if not options.is_empty():
		map["secret"] = SeedUtil.pick(r, options)


static func secret_wall(map: Dictionary, cell: Vector2i, d: Vector2i) -> bool:
	var secret: Dictionary = map.get("secret", {})
	return not secret.is_empty() and secret["from"] == cell and secret["dir"] == d


static func _connect(rooms: Dictionary, a: Vector2i, b: Vector2i) -> void:
	rooms[a]["doors"].append(b - a)
	rooms[b]["doors"].append(a - b)


## Comprueba recorriendo las puertas que se puede llegar de `from` a `to`.
static func reachable(map: Dictionary, from: Vector2i, to: Vector2i) -> bool:
	var seen := {from: true}
	var queue: Array = [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == to:
			return true
		for d in map["rooms"][c]["doors"]:
			var n: Vector2i = c + d
			if map["rooms"].has(n) and not seen.has(n):
				seen[n] = true
				queue.append(n)
	return false
