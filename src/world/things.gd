## Cosas que vale la pena ir a mirar: cofres, jarrones y pergaminos.
## Salen de la semilla, así que son las mismas en todos los PC.
extends Node3D

const Body = preload("res://src/actors/body.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const MapGen = preload("res://src/core/map_gen.gd")

const REACH := 2.4
const SIZE := 20.0

var list := {}  # id -> {"tipo", "pos", "cell", "abierto", "node", "body"}


func build(map: Dictionary, seed_text: String, fortress = null, level := 1) -> void:
	for cell in map["rooms"]:
		var info: Dictionary = map["rooms"][cell]
		if info["type"] in ["entrada", "trono"]:
			continue
		var r := SeedUtil.rng(seed_text, "cosas %d" % info["index"])
		var center := Vector3(cell.x * SIZE, 0, cell.y * SIZE)
		var free: Array = MapGen.DIRS.filter(func(d): return not info["doors"].has(d) and not MapGen.secret_wall(map, cell, d))
		var dead_end: bool = info["doors"].size() == 1 and not info["main"]
		# Los callejones sin salida siempre premian con un cofre.
		if not free.is_empty() and (dead_end or r.randf() < 0.15):
			var d: Vector2i = free[r.randi_range(0, free.size() - 1)]
			if dead_end and -info["doors"][0] in free:
				d = -info["doors"][0]
			_chest("cofre_%d" % info["index"], cell, center + Vector3(d.x, 0, d.y) * 7.9, atan2(float(-d.x), float(-d.y)))
		for i in r.randi_range(1, 3):
			var d: Vector2i = MapGen.DIRS[r.randi_range(0, 3)]
			var side := -1.0 if r.randf() < 0.5 else 1.0
			var pos := center + Vector3(d.x, 0, d.y) * 8.7 + Vector3(absf(d.y), 0, absf(d.x)) * side * r.randf_range(3.9, 5.0)
			var crowded: bool = list.values().any(func(other): return other["pos"].distance_to(pos) < 0.9) \
				or (fortress != null and not fortress.free_at(pos, 0.31))
			if not (info["type"] == "armeria" and d.y == -1) and not crowded:
				_jar("jarro_%d_%d" % [info["index"], i], cell, pos)
	var rooms: Array = map["rooms"].keys().filter(func(c): return not map["rooms"][c]["type"] in ["entrada", "trono", "armeria"] \
		and not list.has("cofre_%d" % map["rooms"][c]["index"]))
	var rr := SeedUtil.rng(seed_text, "pergaminos")
	var notes := 0
	while notes < 2 and not rooms.is_empty():
		var cell: Vector2i = rooms.pop_at(rr.randi_range(0, rooms.size() - 1))
		var free: Array = MapGen.DIRS.filter(func(d): return not map["rooms"][cell]["doors"].has(d) and not MapGen.secret_wall(map, cell, d))
		if free.is_empty():
			continue
		var d: Vector2i = free[rr.randi_range(0, free.size() - 1)]
		var pos := Vector3(cell.x * SIZE, 0, cell.y * SIZE) + Vector3(d.x, 0, d.y) * 8.3 + Vector3(absf(d.y), 0, absf(d.x)) * 1.6
		_note("nota_%d" % notes, cell, pos, atan2(float(-d.x), float(-d.y)))
		notes += 1
	if map.has("secret"):
		_seals(map, seed_text, fortress, 3 if level >= 10 else 2)


## Las runas que sellan la sala oculta, cada una en una sala distinta y pegada a una pared.
func _seals(map: Dictionary, seed_text: String, fortress, amount: int) -> void:
	var r := SeedUtil.rng(seed_text, "runas")
	var rooms: Array = map["rooms"].keys().filter(func(c): return not map["rooms"][c]["type"] in ["entrada", "trono"] \
		and c != map["secret"]["from"])
	var placed := 0
	while placed < amount and not rooms.is_empty():
		var cell: Vector2i = rooms.pop_at(r.randi_range(0, rooms.size() - 1))
		var spots: Array = []
		for d in MapGen.DIRS:
			if map["rooms"][cell]["doors"].has(d) or MapGen.secret_wall(map, cell, d):
				continue
			for side in [-2.6, 2.6, -6.2, 6.2]:
				var pos: Vector3 = Vector3(cell.x * SIZE, 0, cell.y * SIZE) + Vector3(d.x, 0, d.y) * 8.5 + Vector3(absf(d.y), 0, absf(d.x)) * side
				if list.values().any(func(other): return other["pos"].distance_to(pos) < 1.2):
					continue
				if fortress == null or fortress.free_at(pos, 0.31):
					spots.append([pos, atan2(float(-d.x), float(-d.y))])
		if spots.is_empty():
			continue
		var spot: Array = spots[r.randi_range(0, spots.size() - 1)]
		_seal("runa_%d" % placed, cell, spot[0], spot[1])
		placed += 1


func _seal(id: String, cell: Vector2i, pos: Vector3, yaw: float) -> void:
	var node := _register(id, "runa", cell, pos, yaw, Vector3(0.6, 0.9, 0.4))
	var stone := Body.material(Color(0.2, 0.18, 0.22))
	var glow := Body.material(Color(0.7, 0.3, 1.0), 2.2)
	Body.box(node, Vector3(0.55, 0.75, 0.22), Vector3(0, 0.38, 0), stone)
	Body.box(node, Vector3(0.07, 0.42, 0.04), Vector3(0, 0.42, 0.12), glow)
	Body.box(node, Vector3(0.24, 0.07, 0.04), Vector3(0.05, 0.5, 0.12), glow, Vector3(0, 0, -30))
	Body.box(node, Vector3(0.24, 0.07, 0.04), Vector3(-0.05, 0.32, 0.12), glow, Vector3(0, 0, -30))
	_light(node, Color(0.65, 0.3, 1.0), 0.7, 0.9, 2.2)


## Cuántas runas siguen enteras.
func seals_left() -> int:
	return list.values().filter(func(t): return t["tipo"] == "runa" and not t["abierto"]).size()


## Lo que hay en la sala oculta: un cofre y varios jarrones. Se coloca al derribar la pared.
func add_secret(map: Dictionary) -> void:
	var cell: Vector2i = map["secret"]["cell"]
	var away: Vector2i = map["secret"]["dir"]
	var center := Vector3(cell.x * SIZE, 0, cell.y * SIZE)
	var back := Vector3(away.x, 0, away.y)
	var side := Vector3(absf(away.y), 0, absf(away.x))
	_chest("cofre_secreto", cell, center + back * 3.0, atan2(float(-away.x), float(-away.y)))
	var spots := [side * 3.0 + back * 3.0, side * -3.0 + back * 3.0, side * 5.0, side * -5.0, back * 6.5,
		side * 6.5 + back * 5.0, side * -6.5 + back * 5.0, side * 2.0 + back * 6.5, side * -2.0 + back * 6.5]
	for i in spots.size():
		_jar("jarro_secreto_%d" % i, cell, center + spots[i])


func _register(id: String, kind: String, cell: Vector2i, pos: Vector3, yaw: float, collision: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = pos + Vector3(0, 0.05, 0)
	node.rotation.y = yaw
	add_child(node)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = collision
	shape.shape = box
	body.position.y = collision.y / 2.0
	body.add_child(shape)
	node.add_child(body)
	list[id] = {"tipo": kind, "pos": pos, "cell": cell, "abierto": false, "node": node, "body": body}
	return node


func _light(parent: Node3D, color: Color, energy: float, height: float, reach := 3.5) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = "luz"
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position.y = height
	parent.add_child(light)
	return light


func _chest(id: String, cell: Vector2i, pos: Vector3, yaw: float) -> void:
	var node := _register(id, "cofre", cell, pos, yaw, Vector3(1.35, 0.9, 0.9))
	var wood := Body.material(Color(0.33, 0.19, 0.09))
	var gold := Body.material(Color(0.95, 0.72, 0.22), 0.5)
	gold.metallic = 0.6
	Body.box(node, Vector3(1.3, 0.6, 0.85), Vector3(0, 0.3, 0), wood)
	for x in [-0.5, 0.5]:
		Body.box(node, Vector3(0.12, 0.62, 0.89), Vector3(x, 0.31, 0), gold)
	var lid := Node3D.new()
	lid.name = "tapa"
	lid.position = Vector3(0, 0.6, -0.42)
	node.add_child(lid)
	Body.box(lid, Vector3(1.3, 0.26, 0.85), Vector3(0, 0.13, 0.42), wood)
	for x in [-0.5, 0.5]:
		Body.box(lid, Vector3(0.12, 0.28, 0.89), Vector3(x, 0.14, 0.42), gold)
	Body.box(lid, Vector3(0.22, 0.24, 0.08), Vector3(0, 0.04, 0.87), gold)
	_light(node, Color(1.0, 0.75, 0.3), 1.2, 1.3)


func _jar(id: String, cell: Vector2i, pos: Vector3) -> void:
	var node := _register(id, "jarron", cell, pos, 0.0, Vector3(0.62, 1.0, 0.62))
	var clay := Body.material(Color(0.45, 0.24, 0.16).lightened(fposmod(pos.x * 0.37 + pos.z * 0.11, 0.18)))
	var body := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.38
	ball.height = 0.82
	body.mesh = ball
	body.material_override = clay
	body.position.y = 0.41
	node.add_child(body)
	var neck := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.2
	tube.bottom_radius = 0.15
	tube.height = 0.26
	neck.mesh = tube
	neck.material_override = clay
	neck.position.y = 0.9
	node.add_child(neck)


func _note(id: String, cell: Vector2i, pos: Vector3, yaw: float) -> void:
	var node := _register(id, "nota", cell, pos, yaw, Vector3(0.6, 1.2, 0.5))
	var wood := Body.material(Color(0.25, 0.15, 0.08))
	Body.box(node, Vector3(0.14, 1.0, 0.14), Vector3(0, 0.5, 0), wood)
	Body.box(node, Vector3(0.6, 0.1, 0.45), Vector3(0, 0.04, 0), wood)
	Body.box(node, Vector3(0.75, 0.07, 0.55), Vector3(0, 1.05, 0), wood, Vector3(28, 0, 0))
	Body.box(node, Vector3(0.55, 0.03, 0.4), Vector3(0, 1.11, 0.01), Body.material(Color(0.95, 0.88, 0.68), 0.7), Vector3(28, 0, 0))
	_light(node, Color(0.55, 0.75, 1.0), 1.3, 1.6, 3.0)


## Lo más cercano que se puede usar con G: un cofre o un pergamino sin abrir. "" si no hay.
func nearest(pos: Vector3) -> String:
	var best := ""
	var dist := REACH
	for id in list:
		var thing: Dictionary = list[id]
		if thing["abierto"] or thing["tipo"] in ["jarron", "runa"]:
			continue
		var d := pos.distance_to(thing["pos"])
		if d < dist:
			dist = d
			best = id
	return best


func prompt(id: String) -> String:
	if not list.has(id):
		return ""
	return "[G] Abrir el cofre" if list[id]["tipo"] == "cofre" else "[G] Leer el pergamino"


## Jarrones y runas al alcance de un golpe.
func jars_near(pos: Vector3, forward: Vector3, reach: float, arc_degrees: float) -> Array:
	var out: Array = []
	for id in list:
		var thing: Dictionary = list[id]
		if thing["abierto"] or not thing["tipo"] in ["jarron", "runa"]:
			continue
		var to: Vector3 = thing["pos"] - pos
		to.y = 0
		if to.length() > reach + 0.5:
			continue
		if to.length() > 0.9 and rad_to_deg(forward.angle_to(to.normalized())) > arc_degrees * 0.5 + 10.0:
			continue
		out.append(id)
	return out


func opened() -> Array:
	return list.keys().filter(func(id): return list[id]["abierto"])


## Solo lo que se ve; el premio lo reparte el asalto. Devuelve false si ya estaba.
func open(id: String, animate := true) -> bool:
	if not list.has(id) or list[id]["abierto"]:
		return false
	var thing: Dictionary = list[id]
	thing["abierto"] = true
	var node: Node3D = thing["node"]
	match thing["tipo"]:
		"cofre":
			var lid: Node3D = node.get_node("tapa")
			if animate:
				lid.create_tween().tween_property(lid, "rotation:x", -1.9, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				lid.rotation.x = -1.9
			node.get_node("luz").light_energy = 0.25
		"jarron", "runa":
			thing["body"].queue_free()
			node.visible = false
		"nota":
			node.get_node("luz").visible = false
	return true


## Quita de en medio un cofre que en realidad era un bicho (`hide` ya es de Node3D).
func conceal(id: String) -> void:
	if not list.has(id) or list[id].get("oculto", false):
		return
	var thing: Dictionary = list[id]
	thing["abierto"] = true
	thing["oculto"] = true
	thing["node"].visible = false
	if is_instance_valid(thing["body"]):
		thing["body"].collision_layer = 0
		thing["body"].queue_free()


## Celdas con un cofre por abrir (para el mapa).
func chest_cells() -> Array:
	return list.values().filter(func(t): return t["tipo"] == "cofre" and not t["abierto"]).map(func(t): return t["cell"])
