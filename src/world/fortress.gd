## Construye en 3D el mapa generado. Los obstáculos nunca tapan la cruz entre puertas.
extends Node3D

const MapGen = preload("res://src/core/map_gen.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const Body = preload("res://src/actors/body.gd")

const SIZE := 20.0
const PIECES := "res://assets/kaykit/piezas/"

var map: Dictionary
var banner_color := Color(0.6, 0.1, 0.1)
var spikes := {}  # celda -> [posiciones]
var spike_nodes: Array = []
var banner := "banner_red"
var lights := {}  # celda -> [luces], solo se encienden cerca del jugador


static func center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * SIZE, 0, cell.y * SIZE)


static func cell_of(pos: Vector3) -> Vector2i:
	return Vector2i(roundi(pos.x / SIZE), roundi(pos.z / SIZE))


func build(map_data: Dictionary, seed_text: String, traits: Array = []) -> void:
	map = map_data
	for cell in map["rooms"]:
		_room(cell, map["rooms"][cell], SeedUtil.rng(seed_text, "sala %d" % map["rooms"][cell]["index"]), traits)


## Caja que bloquea el paso. Si `visible_color` tiene alfa 0, no se dibuja.
func _solid(pos: Vector3, size: Vector3, visible_color := Color(0, 0, 0, 0)) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	sb.add_child(shape)
	if visible_color.a > 0.0:
		Body.box(sb, size, Vector3.ZERO, Body.material(visible_color))
	add_child(sb)


func _piece(name: String, pos: Vector3, yaw := 0.0, scale := Vector3.ONE) -> Node3D:
	var n: Node3D = load(PIECES + name + ".glb").instantiate()
	n.position = pos
	n.rotation.y = yaw
	n.scale = scale
	add_child(n)
	return n


## Obstáculo: modelo + caja de colisión.
func _prop(name: String, pos: Vector3, size: Vector3, yaw := 0.0, scale := Vector3.ONE) -> void:
	_piece(name, pos, yaw, scale)
	_solid(pos + Vector3(0, size.y / 2, 0), size)


func _torch(cell: Vector2i, pos: Vector3, yaw: float) -> void:
	_piece("torch_mounted", pos, yaw)
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, 0.8, 0) + Vector3(0, 0, 0.7).rotated(Vector3.UP, yaw)
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 1.3
	light.omni_range = 9.0
	light.visible = false
	add_child(light)
	if not lights.has(cell):
		lights[cell] = []
	lights[cell].append(light)


func light_around(cell: Vector2i) -> void:
	for c in lights:
		for l in lights[c]:
			l.visible = c.distance_to(cell) < 1.5


func _room(cell: Vector2i, room: Dictionary, r: RandomNumberGenerator, traits: Array) -> void:
	var c := center(cell)
	var type: String = room["type"]
	var floor_piece: String = {"patio": "floor_dirt_large", "almacen": "floor_wood_large", "cuartel": "floor_wood_large",
		"murallas": "floor_dirt_large"}.get(type, "floor_tile_large")
	_solid(c + Vector3(0, -0.5, 0), Vector3(SIZE, 1, SIZE))
	for x in 5:
		for z in 5:
			var piece := floor_piece
			if piece == "floor_tile_large" and r.randf() < 0.12 and type != "entrada":
				piece = "floor_tile_large_rocks"
			_piece(piece, c + Vector3(x * 4 - 8, 0, z * 4 - 8), r.randi_range(0, 3) * PI / 2)

	for d in MapGen.DIRS:
		var along := Vector3(absf(d.y), 0, absf(d.x))
		var edge := c + Vector3(d.x, 0, d.y) * (SIZE / 2 - 0.3)
		var yaw := 0.0 if d.x == 0 else PI / 2
		var inward := atan2(float(-d.x), float(-d.y))
		var door: bool = room["doors"].has(d)
		for i in 5:
			if door and i == 2:
				continue
			var piece := "wall"
			var roll := r.randf()
			if roll < 0.12:
				piece = "wall_cracked"
			elif roll < 0.2:
				piece = "wall_arched"
			# Las paredes del sur son bajas para que la cámara vea bien.
			_piece(piece, edge + along * (i * 4 - 8), yaw, Vector3(1, 0.4 if d.y == 1 else 0.85, 0.6))
		var thick := Vector3(absf(d.x) * 0.6, 0, absf(d.y) * 0.6)
		if door:
			for s in [-1.0, 1.0]:
				_solid(edge + along * s * 6.0 + Vector3(0, 1.7, 0), along * 8.0 + thick + Vector3(0, 3.4, 0))
				_prop("pillar", edge + along * s * 2.6, Vector3(1.1, 3.4, 1.1), 0.0, Vector3(0.75, 0.9, 0.75))
		else:
			_solid(edge + Vector3(0, 1.7, 0), along * SIZE + thick + Vector3(0, 3.4, 0))
		if d.y != 1:
			var face := edge - Vector3(d.x, 0, d.y) * 0.35
			for s in [-1.0, 1.0]:
				if d.y == -1:
					_piece(banner, face + along * s * 6.0 + Vector3(0, -0.2, 0), inward, Vector3(0.9, 0.9, 0.9))
				_torch(cell, face + along * s * 3.9 + Vector3(0, 1.8, 0), inward)

	var quadrants := [Vector3(-5.5, 0, -5.5), Vector3(5.5, 0, -5.5), Vector3(-5.5, 0, 5.5), Vector3(5.5, 0, 5.5)]
	match type:
		"columnas":
			for q in quadrants:
				_prop("pillar_decorated" if r.randf() < 0.5 else "pillar", c + q, Vector3(1.5, 4, 1.5))
		"capilla":
			for q in quadrants:
				_prop("column", c + q, Vector3(1.0, 2.2, 1.0), 0.0, Vector3(1.4, 1.6, 1.4))
				_piece("candle_triple", c + q * 0.75, r.randf() * TAU, Vector3(1.6, 1.6, 1.6))
		"almacen":
			var goods := ["crates_stacked", "barrel_large", "box_stacked", "keg", "barrel_small_stack"]
			for q in quadrants:
				_prop(SeedUtil.pick(r, goods), c + q, Vector3(2.0, 1.8, 2.0), r.randi_range(0, 3) * PI / 2)
		"cuartel":
			for q in quadrants:
				_prop("bed_decorated", c + q * 1.15, Vector3(1.6, 0.8, 2.8), 0.0, Vector3(0.75, 0.75, 0.75))
			_prop("table_long_decorated_A", c + quadrants[r.randi_range(0, 3)] * 0.6, Vector3(1.8, 1.0, 1.8), r.randf() * TAU, Vector3(0.6, 0.8, 0.6))
		"armeria":
			for q in [quadrants[0], quadrants[1]]:
				_prop("shelf_large", c + Vector3(q.x, 1.2, -8.4), Vector3(3.6, 1.0, 1.0))
				_prop("barrel_large", c + q, Vector3(1.6, 1.8, 1.6))
			_piece("sword_shield", c + Vector3(0, 0.1, 0), PI, Vector3(1.3, 1.3, 1.3))
		"fuente":
			Body.box(self, Vector3(2.6, 0.35, 2.6), c + Vector3(0, 0.17, 0), Body.material(Color(0.45, 0.45, 0.52)))
			Body.box(self, Vector3(2.0, 0.4, 2.0), c + Vector3(0, 0.2, 0), Body.material(Color(0.2, 0.7, 1.0), 1.4))
			for q in quadrants:
				_prop("column", c + q, Vector3(1.0, 2.0, 1.0), 0.0, Vector3(1.4, 1.5, 1.4))
		"murallas":
			for q in quadrants:
				_prop("barrier", c + q, Vector3(3.2, 1.2, 0.8) if r.randf() < 0.5 else Vector3(3.2, 1.2, 0.8), 0.0, Vector3(0.8, 0.8, 0.8))
				_piece("rubble_large" if r.randf() < 0.5 else "rubble_half", c + q * 1.45, r.randf() * TAU, Vector3(0.6, 0.6, 0.6))
		"trono":
			for x in [-6.5, 6.5]:
				_prop("pillar_decorated", c + Vector3(x, 0, -6.5), Vector3(1.5, 4, 1.5))
				_prop("pillar_decorated", c + Vector3(x, 0, 6.5), Vector3(1.5, 4, 1.5))
			_piece("chest_gold", c + Vector3(0, 0, -8), 0.0, Vector3(1.4, 1.4, 1.4))
			_piece(banner, c + Vector3(0, 0.1, -8.9), 0.0, Vector3(2.0, 1.2, 1.0))
		"patio", "entrada":
			for q in quadrants:
				if r.randf() < 0.55:
					_prop("barrel_large" if r.randf() < 0.5 else "crates_stacked", c + q * 1.2, Vector3(1.8, 1.8, 1.8))

	if type == "pinchos":
		_add_spikes(cell, quadrants)
	elif "trampas" in traits and room["main"] and type not in ["entrada", "trono", "fuente"]:
		_add_spikes(cell, [quadrants[r.randi_range(0, 3)] * 0.55])
	if "barricadas" in traits and type not in ["entrada", "trono"]:
		for q in quadrants:
			if r.randf() < 0.4:
				_prop("barrier", c + q * 1.4, Vector3(2.4, 1.0, 0.7), 0.0, Vector3(0.6, 0.7, 0.7))


func _add_spikes(cell: Vector2i, offsets: Array) -> void:
	for off in offsets:
		var p: Vector3 = center(cell) + off * 0.7
		Body.box(self, Vector3(2.4, 0.04, 2.4), p + Vector3(0, 0.02, 0), Body.material(Color(0.1, 0.1, 0.1)))
		var group := Node3D.new()
		group.position = p
		add_child(group)
		for x in 3:
			for z in 3:
				Body.box(group, Vector3(0.14, 0.7, 0.14), Vector3(x - 1, 0.3, z - 1) * Vector3(0.7, 1, 0.7), Body.material(Color(0.8, 0.8, 0.85)))
		spike_nodes.append(group)
		if not spikes.has(cell):
			spikes[cell] = []
		spikes[cell].append(p)


var bars: Array = []


## Cierra las puertas de una sala (la del comandante) o las abre.
func seal(cell: Vector2i, closed: bool) -> void:
	for n in bars:
		n.queue_free()
	bars = []
	if not closed:
		return
	for d in map["rooms"][cell]["doors"]:
		var along := Vector3(absf(d.y), 0, absf(d.x))
		var pos: Vector3 = center(cell) + Vector3(d.x, 0, d.y) * (SIZE / 2 - 0.3)
		var sb := StaticBody3D.new()
		sb.position = pos + Vector3(0, 1.6, 0)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = along * 4.4 + Vector3(absf(d.x), 3.2, absf(d.y)) * Vector3(0.5, 1.0, 0.5)
		shape.shape = box
		sb.add_child(shape)
		var iron := Body.material(Color(0.2, 0.2, 0.24))
		for i in 7:
			Body.box(sb, Vector3(0.16, 3.2, 0.16), along * (i * 0.6 - 1.8), iron)
		Body.box(sb, along * 4.2 + Vector3(0.2, 0.2, 0.2), Vector3(0, 0.8, 0), iron)
		add_child(sb)
		bars.append(sb)


## `time` en segundos de juego: los pinchos suben 1 s de cada 2,4 s.
func set_spikes(time: float) -> bool:
	var up := fmod(time, 2.4) > 1.4
	for n in spike_nodes:
		n.position.y = 0.0 if up else -0.75
	return up


func on_spikes(pos: Vector3) -> bool:
	for p in spikes.get(cell_of(pos), []):
		if absf(pos.x - p.x) < 1.3 and absf(pos.z - p.z) < 1.3:
			return true
	return false
