## Construye en 3D el mapa generado. Los obstáculos nunca tapan la cruz entre puertas.
extends Node3D

const Looks = preload("res://src/world/looks.gd")
const MapGen = preload("res://src/core/map_gen.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const Body = preload("res://src/actors/body.gd")
const Decor = preload("res://src/world/decor.gd")

const SIZE := 20.0
const FAR := 46.0  # más lejos que esto, el contenido de las salas no se dibuja
const PIECES := "res://assets/kaykit/piezas/"

var map: Dictionary
var solids: Array[AABB] = []  # lo que ya ocupa suelo, para no encimar cosas
var plug: Node3D  # la pared que tapa la sala oculta, mientras siga en pie
var banner_color := Color(0.6, 0.1, 0.1)
var spikes := {}  # celda -> [posiciones]
var spike_nodes: Array = []
var banner := "banner_red"
var decor  # adornos de las salas
var lights := {}  # celda -> [luces], solo se encienden cerca del jugador
var effects := {}  # celda -> [fuegos y motas], igual que las luces
var torch_color := Color(1.0, 0.6, 0.25)
var theme := 0  # aire de la zona (cada tres niveles)
var fountains := {}  # celda -> dónde está el pilón
var _mat_cache := {}  # materiales KayKit ajustados (rugosidad mate y filtro anisótropo)
var _tiles: Dictionary = {}  # modelo -> sitios de la sala que se está armando
var _tile_cache: Dictionary = {}


static func center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * SIZE, 0, cell.y * SIZE)


static func cell_of(pos: Vector3) -> Vector2i:
	return Vector2i(roundi(pos.x / SIZE), roundi(pos.z / SIZE))


func build(map_data: Dictionary, seed_text: String, traits: Array = []) -> void:
	map = map_data
	decor = Decor.new()
	decor.f = self
	decor.theme = theme
	decor.outside(map)
	var backdrop := get_child_count()  # el paisaje de fuera se ve siempre
	for cell in map["rooms"]:
		var info: Dictionary = map["rooms"][cell]
		_room(cell, info, SeedUtil.rng(seed_text, "sala %d" % info["index"]), traits)
		_batch_tiles(cell)
		decor.room(cell, info, SeedUtil.rng(seed_text, "adorno %d" % info["index"]))
	_trim(backdrop)


## Lo lejano no se dibuja y lo plano o menudo no proyecta sombra: mismo aspecto, menos trabajo.
func _trim(first: int) -> void:
	for i in range(first, get_child_count()):
		var node := get_child(i)
		var shapes: Array = node.find_children("*", "GeometryInstance3D", true, false)
		if node is GeometryInstance3D:
			shapes.append(node)
		for shape in shapes:
			var size: Vector3 = shape.get_aabb().size
			var detail_size := size
			if shape is MultiMeshInstance3D and shape.multimesh and shape.multimesh.mesh:
				detail_size = shape.multimesh.mesh.get_aabb().size
			if shape.has_meta("tiles"):
				continue  # los lotes de suelo y muro ya traen su sombra y distancia
			if shape is MultiMeshInstance3D or size.y < 0.35 or size.length() < 0.8:
				shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Detalles muy finos (telarañas, cadenas) desaparecen antes para evitar aliasing lejano.
			if shape.visibility_range_end == 0.0:
				shape.visibility_range_end = FAR if detail_size.length() >= 0.8 else 32.0


## La pared agrietada que tapa la sala oculta, con apenas dos piedrecitas al pie como pista.
func _plug(edge: Vector3, along: Vector3, inward: Vector3, yaw: float) -> void:
	plug = Node3D.new()
	plug.position = edge
	add_child(plug)
	var wall := _piece("wall_cracked", Vector3.ZERO, yaw, Vector3(1, 0.857, 0.6))
	wall.reparent(plug, false)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = along * 4.0 + Vector3(absf(inward.x), 0, absf(inward.z)) * 0.6 + Vector3(0, 3.4, 0)
	shape.shape = box
	shape.position.y = 1.7
	body.add_child(shape)
	plug.add_child(body)
	var stone := Body.material(Color(0.4, 0.37, 0.34))
	for i in 2:
		var size := 0.1 + 0.04 * i
		Body.box(plug, Vector3.ONE * size, inward * (0.5 + 0.18 * i) + along * (i - 0.5) * 0.9 + Vector3(0, size / 2.0, 0),
			stone, Vector3(0, i * 37, 0))


## Derriba la pared y levanta la sala oculta. Antes no existe, así no se adivina desde arriba.
func open_secret() -> bool:
	if plug == null:
		return false
	plug.queue_free()
	plug = null
	var cell: Vector2i = map["secret"]["cell"]
	var toward: Vector2i = -map["secret"]["dir"]
	var c := center(cell)
	_solid(c + Vector3(0, -0.5, 0), Vector3(SIZE, 1, SIZE))
	for x in 5:
		for z in 5:
			_tile("floor_wood_large", c + Vector3(x * 4 - 8, 0, z * 4 - 8), (x + z) % 2 * PI)
	for d in MapGen.DIRS:
		if d == toward:
			continue
		var along := Vector3(absf(d.y), 0, absf(d.x))
		var dir := Vector3(d.x, 0, d.y)
		var edge := c + dir * (SIZE / 2.0 - 0.3)
		for i in 5:
			_tile("wall", edge + along * (i * 4 - 8), 0.0 if d.x == 0 else PI / 2, Vector3(1, 0.4 if d.y == 1 else 0.857, 0.6))
		_solid(edge + Vector3(0, 1.7, 0), along * SIZE + Vector3(absf(d.x) * 0.6, 3.4, absf(d.y) * 0.6))
		if d.y != 1:
			for s in [-1.0, 1.0]:
				_torch(cell, c + dir * (SIZE / 2.0 - 0.65) + along * s * 3.9 + Vector3(0, 1.8, 0), atan2(float(-d.x), float(-d.y)))
	_batch_tiles(cell)
	for corner in [Vector3(-7.5, 0, -7.5), Vector3(7.5, 0, -7.5), Vector3(-7.5, 0, 7.5), Vector3(7.5, 0, 7.5)]:
		_prop("crates_stacked" if corner.x < 0.0 else "barrel_large", c + corner)
	return true


## Caja que bloquea el paso. Si `visible_color` tiene alfa 0, no se dibuja.
func _solid(pos: Vector3, size: Vector3, visible_color := Color(0, 0, 0, 0), yaw := 0.0) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation.y = yaw
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	sb.add_child(shape)
	if visible_color.a > 0.0:
		Body.box(sb, size, Vector3.ZERO, Body.material(visible_color))
	add_child(sb)
	if maxf(size.x, size.z) <= 5.5 and pos.y + size.y / 2.0 > 0.2:  # muebles, no suelos ni muros
		solids.append(Transform3D(Basis(Vector3.UP, yaw), pos) * AABB(-size / 2.0, size))


## ¿Cabe aquí algo de medio lado `half` sin pisar lo que ya está puesto?
func free_at(pos: Vector3, half: float) -> bool:
	return _fits(AABB(Vector3(pos.x - half, 0.0, pos.z - half), Vector3(half * 2.0, 1.0, half * 2.0)))


func _fits(box: AABB) -> bool:
	for other in solids:
		var both := box.intersection(other)
		if both.size.x > 0.12 and both.size.z > 0.12 and both.size.y > 0.0:
			return false
	return true


## El primer sitio libre de la lista (y si no hay ninguno, el primero).
func first_free(spots: Array, half: float) -> Vector3:
	for spot in spots:
		if free_at(spot, half):
			return spot
	return spots[0]


## Distancia del centro de la sala a la cara interior de la pared en `d`.
func wall_face(cell: Vector2i, d: Vector2i) -> float:
	if map.has("rooms") and (map["rooms"].has(cell + d) or MapGen.secret_wall(map, cell, d)):
		return SIZE / 2.0 - 0.35
	return SIZE / 2.0 - 0.65


## Ajusta los materiales importados de KayKit: filtro anisótropo y rugosidad mate en suelos/muros/telas
## para quitar brillos blancos en las juntas y el parpadeo en ángulo rasante.
func _polish(node: Node3D, piece_name: String) -> void:
	var rough := 0.0
	if piece_name.begins_with("floor_") or piece_name.begins_with("wall") or piece_name.begins_with("pillar") or piece_name == "column":
		rough = 0.9
	elif piece_name.begins_with("banner_"):
		rough = 0.94
	var meshes: Array = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for m in meshes:
		var mi := m as MeshInstance3D
		if not mi.mesh:
			continue
		for s in mi.mesh.get_surface_count():
			var src := mi.get_active_material(s)
			if not (src is BaseMaterial3D):
				continue
			var key := "%d_%.2f" % [src.get_rid().get_id(), rough]
			if not _mat_cache.has(key):
				var copy := src.duplicate() as BaseMaterial3D
				copy.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				if rough > 0.0:
					copy.roughness = rough
				_mat_cache[key] = copy
			mi.set_surface_override_material(s, _mat_cache[key])


func _piece(name: String, pos: Vector3, yaw := 0.0, scale := Vector3.ONE) -> Node3D:
	var n: Node3D = load(PIECES + name + ".glb").instantiate()
	_polish(n, name)
	n.position = pos
	n.rotation.y = yaw
	n.scale = scale
	add_child(n)
	return n


## Suelos y muros: se apuntan aquí y al terminar la sala se dibujan juntos, un lote por modelo,
## en vez de un dibujo por loseta.
func _tile(name: String, pos: Vector3, yaw := 0.0, scale := Vector3.ONE) -> void:
	if not _tiles.has(name):
		_tiles[name] = []
	_tiles[name].append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(scale), pos))


func _batch_tiles(cell: Vector2i) -> void:
	var center := Vector3(cell.x * SIZE, 0, cell.y * SIZE)
	# Un lote por modelo y cuarto de sala: uno de sala entera tocaría más antorchas de las que el
	# motor admite por objeto y se vería más oscuro.
	var groups: Dictionary = {}
	for name in _tiles:
		for place in _tiles[name]:
			var off: Vector3 = (place as Transform3D).origin - center
			var key := [name, -1 if off.x < 0.0 else 1, -1 if off.z < 0.0 else 1]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(place)
	for key in groups:
		var name: String = key[0]
		var mid := center + Vector3(key[1], 0, key[2]) * SIZE / 4.0
		for part in _tile_parts(name):
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.mesh = part[0]
			multi.instance_count = groups[key].size()
			var floored := name.begins_with("floor_")
			if floored:
				multi.instance_count = 0
				multi.use_colors = true
				multi.instance_count = groups[key].size()
			for i in multi.instance_count:
				var place: Transform3D = groups[key][i] * (part[1] as Transform3D)
				place.origin -= mid
				multi.set_instance_transform(i, place)
				if floored:  # cada loseta un poco distinta, para que el suelo no sea una mancha plana
					var tone := 0.84 + 0.16 * fposmod(sin((place.origin.x + mid.x) * 12.9 + (place.origin.z + mid.z) * 78.2) * 43758.5, 1.0)
					multi.set_instance_color(i, Color(tone * 0.95, tone * 0.96, tone))
			var node := MultiMeshInstance3D.new()
			node.multimesh = multi
			node.position = mid
			node.set_meta("tiles", true)
			if name.begins_with("floor_"):
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end = FAR + SIZE * 0.35  # se mide desde el centro del lote
			add_child(node)
	_tiles.clear()


## Las mallas de una pieza (ya pulidas) y su sitio dentro del modelo.
func _tile_parts(name: String) -> Array:
	if not _tile_cache.has(name):
		var model: Node3D = load(PIECES + name + ".glb").instantiate()
		_polish(model, name)
		var meshes: Array = model.find_children("*", "MeshInstance3D", true, false)
		if model is MeshInstance3D:
			meshes.append(model)
		var parts: Array = []
		for found in meshes:
			var mi := found as MeshInstance3D
			var place := Transform3D.IDENTITY
			var step: Node = mi
			while step != model:
				place = (step as Node3D).transform * place
				step = step.get_parent()
			var mesh := mi.mesh.duplicate() as Mesh
			for surface in mesh.get_surface_count():
				var mat := mi.get_active_material(surface)
				if name.begins_with("floor_") and mat is BaseMaterial3D:
					mat = mat.duplicate()
					mat.vertex_color_use_as_albedo = true
				mesh.surface_set_material(surface, mat)
			parts.append([mesh, place])
		model.free()
		_tile_cache[name] = parts
	return _tile_cache[name]


## La caja que envuelve un modelo, en sus propias medidas.
static func _bounds(node: Node3D) -> AABB:
	var meshes: Array = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	var out := AABB()
	var first := true
	for mesh in meshes:
		var place := Transform3D.IDENTITY
		var step: Node = mesh
		while step != node:
			place = (step as Node3D).transform * place
			step = step.get_parent()
		var part: AABB = place * (mesh as MeshInstance3D).get_aabb()
		out = part if first else out.merge(part)
		first = false
	return out


## Obstáculo: el modelo y una caja de colisión de su tamaño real.
func _prop(name: String, pos: Vector3, yaw := 0.0, scale := Vector3.ONE) -> void:
	var node := _piece(name, pos, yaw, scale)
	var box := _bounds(node)
	var middle: Vector3 = box.get_center() * scale
	var size: Vector3 = box.size * scale
	if not _fits(Transform3D(Basis(Vector3.UP, yaw), pos + middle.rotated(Vector3.UP, yaw)) * AABB(-size / 2.0, size)):
		node.free()  # ahí ya hay otra cosa
		return
	_solid(pos + middle.rotated(Vector3.UP, yaw), box.size * scale, Color(0, 0, 0, 0), yaw)


func _torch(cell: Vector2i, pos: Vector3, yaw: float) -> void:
	_piece("torch_mounted", pos, yaw)
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, 0.8, 0) + Vector3(0, 0, 0.7).rotated(Vector3.UP, yaw)
	light.light_color = torch_color
	light.light_energy = 1.7
	light.omni_range = 9.0
	light.visible = false
	add_child(light)
	if not lights.has(cell):
		lights[cell] = []
	lights[cell].append(light)
	Looks.flame(self, pos + Vector3(0, 0.62, 0) + Vector3(0, 0, 0.42).rotated(Vector3.UP, yaw), torch_color, FAR)


## El suelo de la zona: arena, agua, nieve... una capa fina sobre las losas.
func cover(color: Color) -> void:
	if color.a <= 0.0:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.12 if color.b > color.r else 0.95  # el agua y el hielo brillan
	mat.render_priority = -1
	var plane := PlaneMesh.new()
	plane.size = Vector2(SIZE - 0.7, SIZE - 0.7)
	plane.material = mat
	for cell in map["rooms"]:
		var floor_layer := MeshInstance3D.new()
		floor_layer.mesh = plane
		floor_layer.position = center(cell) + Vector3(0, 0.062, 0)
		floor_layer.visibility_range_end = FAR + SIZE * 0.35
		add_child(floor_layer)


## Lo que solo se ve en esa zona: cactus, juncos, hielo... y lo que flota en el aire.
func furnish(seed_text: String, kind: String, air: String, tint: Color) -> void:
	var r := SeedUtil.rng(seed_text, "zona")
	for cell in map["rooms"]:
		var type: String = map["rooms"][cell]["type"]
		decor.air(cell, center(cell), air)
		if kind == "" or type in ["entrada", "trono"]:
			continue
		for i in 6:
			var far := r.randf_range(6.6, 8.2) * (1.0 if r.randf() < 0.5 else -1.0)
			var along := r.randf_range(3.4, 7.4) * (1.0 if r.randf() < 0.5 else -1.0)
			var at: Vector3 = center(cell) + (Vector3(far, 0, along) if r.randf() < 0.5 else Vector3(along, 0, far))
			if free_at(at, 0.7):
				var tall: float = decor.prop(at, kind, r, tint)
				if tall > 0.0:
					_solid(at + Vector3(0, tall / 2.0, 0), Vector3(0.6, tall, 0.6))


func light_around(cell: Vector2i) -> void:
	for c in effects:
		for node in effects[c]:
			node.visible = c.distance_to(cell) < 1.5
	# El motor solo dibuja un número fijo de luces y descarta el resto al azar: las salas en diagonal,
	# que apenas se ven, dejan encendida una sola antorcha.
	for c in lights:
		var far: float = c.distance_to(cell)
		for i in lights[c].size():
			lights[c][i].visible = far < 1.1 or (far < 1.5 and i == 0)


func _room(cell: Vector2i, room: Dictionary, r: RandomNumberGenerator, traits: Array) -> void:
	var c := center(cell)
	var type: String = room["type"]
	Looks.edges(self, c, SIZE).visibility_range_end = FAR + SIZE * 0.35
	var floor_piece: String = {"patio": "floor_dirt_large", "almacen": "floor_wood_large", "cuartel": "floor_wood_large",
		"murallas": "floor_dirt_large"}.get(type, "floor_tile_large")
	# `floor_dirt_large` sube hasta 0,109 m (las losetas y la madera acaban en 0,05 m): bajarlo evita
	# que tape y parpadee con alfombras, charcos, grietas de lava y placas de pinchos.
	var floor_y := -0.058 if floor_piece == "floor_dirt_large" else 0.0
	var has_carpet: bool = type == "entrada" or type == "trono" or info_has_carpet(room)
	_solid(c + Vector3(0, -0.5, 0), Vector3(SIZE, 1, SIZE))
	for x in 5:
		for z in 5:
			var piece := floor_piece
			var on_carpet: bool = (type == "trono" and x == 2) or (has_carpet and (x == 2 or z == 2))
			var on_fountain: bool = type == "fuente" and x <= 1 and z <= 1
			if piece == "floor_tile_large" and r.randf() < 0.12 and type != "entrada" and not on_carpet and not on_fountain:
				piece = "floor_tile_large_rocks"
			var yaw: float = (r.randi_range(0, 1) * PI) if piece == "floor_wood_large" else (r.randi_range(0, 3) * PI / 2)
			_tile(piece, c + Vector3(x * 4 - 8, floor_y, z * 4 - 8), yaw)

	for d in MapGen.DIRS:
		var along := Vector3(absf(d.y), 0, absf(d.x))
		var dir := Vector3(d.x, 0, d.y)
		var hidden := MapGen.secret_wall(map, cell, d)
		var shared: bool = map["rooms"].has(cell + d) or hidden
		# Las paredes compartidas entre salas se construyen una sola vez, centradas en el borde (SIZE/2),
		# por la sala que la tiene al norte o al oeste: evita paredes dobles, pilares repetidos y z-fighting.
		var build_wall: bool = not shared or d.x < 0 or d.y < 0 or hidden
		var edge := c + dir * (SIZE / 2.0 if shared else SIZE / 2.0 - 0.3)
		var yaw := 0.0 if d.x == 0 else PI / 2
		var inward := atan2(float(-d.x), float(-d.y))
		var door: bool = room["doors"].has(d) or hidden
		if build_wall:
			for i in 5:
				if door and i == 2:
					continue
				var piece := "wall"
				var roll := r.randf()
				if roll < 0.12:
					piece = "wall_cracked"
				elif roll < 0.2:
					piece = "wall_arched"
				# Las paredes del sur exteriores son bajas para que la cámara vea bien. Las de los costados,
				# un pelo más altas: en las esquinas se cruzan y, a la misma altura, parpadearían.
				var height := 0.4 if (d.y == 1 and not shared) else (0.85 if d.x == 0 else 0.857)
				_tile(piece, edge + along * (i * 4 - 8), yaw, Vector3(1, height, 0.6))
			var thick := Vector3(absf(d.x) * 0.6, 0, absf(d.y) * 0.6)
			if door:
				for s in [-1.0, 1.0]:
					_solid(edge + along * s * 6.0 + Vector3(0, 1.7, 0), along * 8.0 + thick + Vector3(0, 3.4, 0))
					if not hidden:
						_prop("pillar", edge + along * s * 2.6, 0.0, Vector3(0.75, 0.9, 0.75))
				if hidden:
					_plug(edge, along, -dir, yaw)
			else:
				_solid(edge + Vector3(0, 1.7, 0), along * SIZE + thick + Vector3(0, 3.4, 0))
		if d.y != 1:
			var inner := wall_face(cell, d)
			var face := c + dir * inner
			for s in [-1.0, 1.0]:
				if d.y == -1:
					# `banner_red` trae su tela adelantada +0,378 m en Z local: acercarla al muro evita que flote.
					_piece(banner, c + dir * (inner + 0.24) + along * s * 6.0 + Vector3(0, -0.2, 0), inward, Vector3(0.9, 0.9, 0.9))
				_torch(cell, face + along * s * 3.9 + Vector3(0, 1.8, 0), inward)

	var quadrants := [Vector3(-5.5, 0, -5.5), Vector3(5.5, 0, -5.5), Vector3(-5.5, 0, 5.5), Vector3(5.5, 0, 5.5)]
	match type:
		"columnas":
			for q in quadrants:
				_prop("pillar_decorated" if r.randf() < 0.5 else "pillar", c + q)
		"capilla":
			for q in quadrants:
				_prop("column", c + q, 0.0, Vector3(1.4, 1.6, 1.4))
				_prop("candle_triple", c + q * 0.62, r.randf() * TAU, Vector3(1.6, 1.6, 1.6))
		"almacen":
			var goods := ["crates_stacked", "barrel_large", "box_stacked", "keg", "barrel_small_stack"]
			for q in quadrants:
				_prop(SeedUtil.pick(r, goods), c + q, r.randi_range(0, 3) * PI / 2)
		"cuartel":
			for q in quadrants:
				_prop("bed_decorated", c + q * 1.15, 0.0, Vector3(0.75, 0.75, 0.75))
			_prop("table_long_decorated_A", c + quadrants[r.randi_range(0, 3)] * 0.6, r.randf() * TAU, Vector3(0.6, 0.8, 0.6))
		"armeria":
			var north_face := wall_face(cell, Vector2i(0, -1))
			for s in [-1.0, 1.0]:
				_prop("shelf_large", c + Vector3(s * 7.8, 1.25, -north_face))
			for q in [quadrants[0], quadrants[1]]:
				_prop("barrel_large", c + q)
			var table_pos: Vector3 = c + quadrants[2]
			var table_yaw := r.randf() * TAU
			_prop("table_medium_broken", table_pos, table_yaw, Vector3(0.8, 0.8, 0.8))
			var trophy := _piece("sword_shield", table_pos + Vector3(0, 0.83, 0), table_yaw, Vector3.ONE * 0.52)
			trophy.rotation.x = -PI / 2
			_prop("crates_stacked", c + quadrants[3], r.randi_range(0, 3) * PI / 2, Vector3(0.8, 0.8, 0.8))
		"fuente":
			# En un lado, para no cortar el paso entre puertas.
			var spot: Vector3 = c + Vector3(-4.4, 0, -4.4)
			fountains[cell] = spot
			Body.box(self, Vector3(2.6, 0.34, 2.6), spot + Vector3(0, 0.22, 0), Body.material(Color(0.45, 0.45, 0.52)))
			Body.box(self, Vector3(2.0, 0.38, 2.0), spot + Vector3(0, 0.24, 0), Body.material(Color(0.2, 0.7, 1.0), 1.4))
			Body.box(self, Vector3(0.45, 1.5, 0.45), spot + Vector3(0, 0.79, 0), Body.material(Color(0.4, 0.4, 0.47)))
			Body.box(self, Vector3(0.75, 0.2, 0.75), spot + Vector3(0, 1.59, 0), Body.material(Color(0.5, 0.85, 1.0), 2.0))
			_solid(spot + Vector3(0, 0.6, 0), Vector3(2.6, 1.2, 2.6))
			for q in quadrants.slice(1):
				_prop("column", c + q, 0.0, Vector3(1.4, 1.5, 1.4))
		"murallas":
			for q in quadrants:
				_prop("barrier", c + q, 0.0, Vector3(0.8, 0.8, 0.8))
				_prop("rubble_large" if r.randf() < 0.5 else "rubble_half", c + q * 1.15, r.randi_range(0, 3) * PI / 2, Vector3(0.38, 0.38, 0.38))
		"trono":
			for x in [-6.5, 6.5]:
				_prop("pillar_decorated", c + Vector3(x, 0, -6.5))
				_prop("pillar_decorated", c + Vector3(x, 0, 6.5))
			# El botín del comandante, a un lado del trono.
			_prop("chest_gold", c + Vector3(-8.0, 0, -4.2), PI / 2, Vector3(1.4, 1.4, 1.4))
			var back_wall := wall_face(cell, Vector2i(0, -1))
			_piece(banner, c + Vector3(0, -0.1, -(back_wall + 0.24)), 0.0, Vector3(1.3, 0.85, 1.0))
		"patio", "entrada":
			for q in quadrants:
				if r.randf() < 0.55 and not (type == "entrada" and q.x < 0.0 and q.z > 0.0):  # ahí va la fogata
					_prop("barrel_large" if r.randf() < 0.5 else "crates_stacked", c + q * 1.2)

	if type == "pinchos":
		_add_spikes(cell, quadrants)
	elif "trampas" in traits and room["main"] and type not in ["entrada", "trono", "fuente"]:
		_add_spikes(cell, [quadrants[r.randi_range(0, 3)] * 0.55])
	if "barricadas" in traits and type not in ["entrada", "trono"]:
		for q in quadrants:
			if r.randf() < 0.4:
				_prop("barrier", c + q * 0.68, 0.0, Vector3(0.6, 0.7, 0.7))


static func info_has_carpet(room: Dictionary) -> bool:
	return bool(room.get("main", false))


func _add_spikes(cell: Vector2i, offsets: Array) -> void:
	for off in offsets:
		var p: Vector3 = center(cell) + off * 0.7
		Body.box(self, Vector3(2.4, 0.036, 2.4), p + Vector3(0, 0.058, 0), Body.material(Color(0.1, 0.1, 0.1)))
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
		var shared: bool = map["rooms"].has(cell + d)
		var pos: Vector3 = center(cell) + Vector3(d.x, 0, d.y) * (SIZE / 2.0 if shared else SIZE / 2.0 - 0.3)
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
