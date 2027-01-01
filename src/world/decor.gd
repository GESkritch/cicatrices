## El cariño de cada sala: braseros, estatuas, alfombras, huesos, cadenas... y un aire distinto
## cada tres niveles. Lo grande va en las esquinas y contra las paredes: la cruz entre puertas queda libre.
extends RefCounted

const Body = preload("res://src/actors/body.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const MapGen = preload("res://src/core/map_gen.gd")

const CORNERS := [Vector3(-8.3, 0, -8.3), Vector3(8.3, 0, -8.3), Vector3(-8.3, 0, 8.3), Vector3(8.3, 0, 8.3)]
const WALL := 9.35  # cara interior de las paredes
const FLOOR_TOP := 0.055

var f  # la fortaleza
var theme := 0  # 0 murallas, 1 catacumbas, 2 forja, 3 pantano, 4 cumbres, 5 trono
var mats := {}


func _mat(color: Color, glow := 0.0, priority := 0) -> StandardMaterial3D:
	var key := "%s %s %d" % [color.to_html(), glow, priority]
	if not mats.has(key):
		var m := Body.material(color, glow)
		m.render_priority = priority
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mats[key] = m
	return mats[key]


func _wall_dist(cell: Vector2i, d: Vector2i) -> float:
	return f.wall_face(cell, d)


func room(cell: Vector2i, info: Dictionary, r: RandomNumberGenerator) -> void:
	var c: Vector3 = f.center(cell)
	var type: String = info["type"]
	_scatter(c, info, r)
	_walls(cell, info, c, r)
	match type:
		"trono":
			_throne(cell, c)
		"entrada":
			_carpet(c, info, Color(0.32, 0.07, 0.06))
			_campfire(cell, c + Vector3(-6.0, 0, 6.0))
		_:
			if info["main"]:
				_carpet(c, info, [
					Color(0.3, 0.08, 0.06), Color(0.07, 0.2, 0.14), Color(0.24, 0.1, 0.04),
					Color(0.1, 0.19, 0.12), Color(0.18, 0.3, 0.37), Color(0.16, 0.08, 0.28)
				][theme])
			_corners(cell, type, c, r)
	_theme_touch(cell, type, c, r)


# --- suelo ---

## Piedrecitas y restos sueltos, muchos de una vez (cuestan casi nada).
func _scatter(c: Vector3, info: Dictionary, r: RandomNumberGenerator) -> void:
	var type: String = info["type"]
	var has_carpet: bool = type == "entrada" or type == "trono" or bool(info.get("main", false))
	var stone: Color = [
		Color(0.27, 0.25, 0.23), Color(0.2, 0.25, 0.21), Color(0.24, 0.17, 0.14),
		Color(0.18, 0.24, 0.19), Color(0.27, 0.33, 0.38), Color(0.22, 0.2, 0.27)
	][theme]
	var pebble := BoxMesh.new()
	pebble.size = Vector3(0.22, 0.09, 0.17)
	_many(pebble, _mat(stone), c, r, 26, 0.075, 0.5, 1.5, false, has_carpet, type == "trono")
	var chip := PrismMesh.new()
	chip.size = Vector3(0.26, 0.06, 0.2)
	_many(chip, _mat(stone.darkened(0.3)), c, r, 18, 0.082, 0.6, 1.35, false, has_carpet, type == "trono")
	var bone := CapsuleMesh.new()
	bone.radius = 0.045
	bone.height = 0.55
	_many(bone, _mat(Color(0.72, 0.68, 0.56)), c, r, [3, 14, 4, 2, 5, 7][theme], 0.075, 0.8, 1.2, true, has_carpet, type == "trono")


func _avoid_carpet(at: Vector3, r: RandomNumberGenerator, has_carpet: bool, throne_room: bool) -> Vector3:
	if not has_carpet:
		return at
	if throne_room and absf(at.x) < 2.1:
		at.x = r.randf_range(2.2, 8.8) * (1.0 if at.x >= 0.0 else -1.0)
	elif absf(at.x) < 1.65:
		at.x = r.randf_range(1.75, 8.8) * (1.0 if at.x >= 0.0 else -1.0)
	if not throne_room and absf(at.z) < 1.65:
		at.z = r.randf_range(1.75, 8.8) * (1.0 if at.z >= 0.0 else -1.0)
	return at


func _many(mesh: Mesh, mat: Material, c: Vector3, r: RandomNumberGenerator, amount: int, height: float, low: float, high: float,
		flat := false, has_carpet := false, throne_room := false) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = amount
	for i in amount:
		# Más restos cerca de las paredes, donde nadie barre.
		var at := Vector3(r.randf_range(-8.8, 8.8), height, r.randf_range(-8.8, 8.8))
		if i % 2 == 0:
			var axis := r.randi_range(0, 1)
			var edge := r.randf_range(7.5, 8.8) * (1.0 if r.randf() < 0.5 else -1.0)
			if axis == 0:
				at.x = edge
			else:
				at.z = edge
		at = _avoid_carpet(at, r, has_carpet, throne_room)
		var basis := Basis(Vector3.UP, r.randf() * TAU)
		if flat:
			basis = basis * Basis(Vector3.RIGHT, PI / 2)
		var instance_basis := basis.scaled(Vector3.ONE * r.randf_range(low, high))
		var bounds: AABB = Transform3D(instance_basis, Vector3.ZERO) * mesh.get_aabb()
		at.y = maxf(at.y, FLOOR_TOP - bounds.position.y)
		multi.set_instance_transform(i, Transform3D(instance_basis, c + at))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(node)


func _many_near_wall(mesh: Mesh, mat: Material, c: Vector3, r: RandomNumberGenerator, amount: int, height: float, low: float, high: float) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = amount
	for i in amount:
		var at := _near_wall(r)
		at.y = height
		var basis := Basis(Vector3.UP, r.randf() * TAU)
		var instance_basis := basis.scaled(Vector3.ONE * r.randf_range(low, high))
		var bounds: AABB = Transform3D(instance_basis, Vector3.ZERO) * mesh.get_aabb()
		at.y = maxf(at.y, FLOOR_TOP - bounds.position.y)
		multi.set_instance_transform(i, Transform3D(instance_basis, c + at))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(node)


## Alfombra gastada que señala el camino hacia las puertas.
## La cara del suelo está a 0,05: todo lo plano va por encima, y sin dos piezas a la misma altura,
## o parpadean al mover la cámara.
func _carpet(c: Vector3, info: Dictionary, color: Color) -> void:
	var edge := _mat(Color(0.6, 0.45, 0.18))
	for d in info["doors"]:
		var dir := Vector3(d.x, 0, d.y)
		var side := Vector3(absf(d.y), 0, absf(d.x))
		var along := Vector3(absf(d.x), 0, absf(d.y))
		# Extiende hasta +/-10,0 para cruzar el umbral sin dejar hueco entre salas vecinas.
		var mid := c + dir * 5.65
		Body.box(f, along * 8.7 + side * 2.6 + Vector3(0, 0.016, 0), mid + Vector3(0, 0.066, 0), _mat(color))
		for s in [-1.0, 1.0]:
			Body.box(f, along * 8.7 + side * 0.14 + Vector3(0, 0.022, 0), mid + side * s * 1.18 + Vector3(0, 0.075, 0), edge)
	Body.box(f, Vector3(2.6, 0.018, 2.6), c + Vector3(0, 0.068, 0), _mat(color.darkened(0.15)))


# --- paredes ---

func _walls(cell: Vector2i, info: Dictionary, c: Vector3, r: RandomNumberGenerator) -> void:
	for d in MapGen.DIRS:
		if d.y == 1:
			continue  # las del sur son bajas o pertenecen a la sala vecina
		var dir := Vector3(d.x, 0, d.y)
		var along := Vector3(absf(d.y), 0, absf(d.x))
		var inward := atan2(float(-d.x), float(-d.y))
		var inner := _wall_dist(cell, d)
		var face := c + dir * inner
		if d.x != 0:  # estandartes también en los costados
			for s in [-1.0, 1.0]:
				f._piece(f.banner, c + dir * (inner + 0.24) + along * s * 6.2 + Vector3(0, -0.2, 0), inward, Vector3(0.85, 0.85, 0.85))
		for s in [-1.0, 1.0]:
			var roll := r.randf()
			if roll < 0.3:
				var spot: Vector3 = face + along * s * r.randf_range(7.4, 8.4)
				_chain(spot + Vector3(0, 3.2, 0) - dir * 0.12, r.randi_range(5, 9))
			elif roll < 0.5:
				# Separado del estandarte (en +/-6,0..6,2) para que no se atraviesen.
				f._piece("sword_shield", face + along * s * 8.0 + Vector3(0, 1.35, 0) - dir * 0.08, inward, Vector3(0.55, 0.55, 0.55))
		# Saeteras con luz fría de fuera.
		if d.y == -1 and not info["doors"].has(d) and not MapGen.secret_wall(f.map, cell, d):
			var glow := _mat([
				Color(0.5, 0.62, 0.95), Color(0.35, 0.9, 0.6), Color(1.0, 0.45, 0.12),
				Color(0.35, 0.72, 0.35), Color(0.35, 0.72, 1.0), Color(0.7, 0.55, 1.0)
			][theme], 1.2)
			var xs: Array = [-2.6, 2.6] if info["type"] == "trono" else [-2.2, 0.0, 2.2]
			for x in xs:
				Body.box(f, Vector3(0.26, 1.1, 0.06), face - dir * 0.07 + Vector3(x, 2.3, 0), glow)
				Body.box(f, Vector3(0.56, 0.12, 0.14), face - dir * 0.09 + Vector3(x, 1.69, 0), _mat(Color(0.16, 0.14, 0.14)))
	# Telarañas pegadas a las esquinas interiores de los muros.
	for i in 4:
		if r.randf() < [0.2, 0.75, 0.15, 0.28, 0.08, 0.4][theme]:
			var corner: Vector3 = CORNERS[i]
			var dx := Vector2i(int(signf(corner.x)), 0)
			var dz := Vector2i(0, int(signf(corner.z)))
			var web_at := c + Vector3(signf(corner.x) * (_wall_dist(cell, dx) - 0.08), 3.05, signf(corner.z) * (_wall_dist(cell, dz) - 0.08))
			_web(web_at, corner)


func _chain(top: Vector3, links: int) -> void:
	var iron := _mat(Color(0.2, 0.2, 0.23))
	for i in links:
		var link := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.07
		ring.outer_radius = 0.13
		ring.rings = 10
		ring.ring_segments = 6
		link.mesh = ring
		link.material_override = iron
		link.position = top - Vector3(0, i * 0.19, 0)
		link.rotation = Vector3(PI / 2, 0.0 if i % 2 == 0 else PI / 2, 0)
		f.add_child(link)


func _web(at: Vector3, corner: Vector3) -> void:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var x := Vector3(-signf(corner.x) * 2.2, 0, 0)
	var z := Vector3(0, 0, -signf(corner.z) * 2.2)
	var down := Vector3(0, -1.6, 0)
	var lines := ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_LINES)
	for end in [x, z, down, (x + down) * 0.6, (z + down) * 0.6, (x + z) * 0.55]:
		lines.surface_add_vertex(Vector3.ZERO)
		lines.surface_add_vertex(end)
	for k in [0.35, 0.65, 0.95]:
		var ring := [x * k, (x + z) * 0.5 * k * 0.9, z * k, (z + down) * 0.5 * k * 0.9, down * k, (x + down) * 0.5 * k * 0.9, x * k]
		for i in ring.size() - 1:
			lines.surface_add_vertex(ring[i])
			lines.surface_add_vertex(ring[i + 1])
	lines.surface_end()
	var node := MeshInstance3D.new()
	node.mesh = lines
	var mat := _mat(Color(0.8, 0.82, 0.85, 0.4))
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = mat
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 26.0
	f.add_child(node)


# --- esquinas ---

func _corners(cell: Vector2i, type: String, c: Vector3, r: RandomNumberGenerator) -> void:
	var lit := 0
	for i in 4:
		if type == "murallas" or (type == "cuartel" and i < 4 and r.randf() < 0.7):
			continue
		var at: Vector3 = c + CORNERS[i]
		var roll := r.randf()
		if not f.free_at(at, 0.7):
			continue
		if roll < 0.26 and lit < 2:
			lit += 1
			_brazier(cell, at)
		elif roll < 0.4:
			_statue(at, atan2(CORNERS[i].x, CORNERS[i].z), r)
		elif roll < 0.54:
			f._prop("barrel_small_stack" if r.randf() < 0.5 else "keg", at, r.randi_range(0, 3) * PI / 2, Vector3(0.75, 0.75, 0.75))
		elif roll < 0.66:
			_candles(cell, at, r, lit < 2)
			lit += 1
		elif roll < 0.76:
			_bone_pile(at, r)
		elif roll < 0.84:
			f._prop("table_medium_broken", at, r.randf() * TAU, Vector3(0.7, 0.7, 0.7))


func _light(cell: Vector2i, at: Vector3, color: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.visible = false
	f.add_child(light)
	if not f.lights.has(cell):
		f.lights[cell] = []
	f.lights[cell].append(light)


func _flames(cell: Vector2i, at: Vector3, color: Color, amount: int, width: float, speed: float, life := 0.9) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(width, 0.05, width)
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	var flake := BoxMesh.new()
	flake.size = Vector3.ONE * 0.07
	flake.material = _mat(color, 2.2)
	p.mesh = flake
	p.position = at
	p.visible = false
	f.add_child(p)
	if not f.effects.has(cell):
		f.effects[cell] = []
	f.effects[cell].append(p)


func _fire_color() -> Color:
	return [
		Color(1.0, 0.5, 0.1), Color(0.3, 1.0, 0.45), Color(1.0, 0.3, 0.05),
		Color(0.38, 0.78, 0.32), Color(0.4, 0.72, 1.0), Color(0.7, 0.45, 1.0)
	][theme]


func _brazier(cell: Vector2i, at: Vector3) -> void:
	var iron := _mat(Color(0.17, 0.15, 0.15))
	var base := at + Vector3(0, 0.03, 0)
	f._solid(base + Vector3(0, 0.6, 0), Vector3(0.9, 1.2, 0.9))
	Body.box(f, Vector3(0.22, 1.0, 0.22), base + Vector3(0, 0.5, 0), iron)
	Body.box(f, Vector3(0.7, 0.12, 0.7), base + Vector3(0, 0.08, 0), iron)
	Body.box(f, Vector3(0.95, 0.22, 0.95), base + Vector3(0, 1.08, 0), iron)
	Body.box(f, Vector3(0.66, 0.14, 0.66), base + Vector3(0, 1.22, 0), _mat(_fire_color(), 2.0))
	_flames(cell, base + Vector3(0, 1.35, 0), _fire_color(), 18, 0.24, 1.3)
	_light(cell, base + Vector3(0, 1.9, 0), _fire_color(), 1.5, 8.0)


func _candles(cell: Vector2i, at: Vector3, r: RandomNumberGenerator, lit: bool) -> void:
	for i in 3:
		f._piece("candle_triple", at + Vector3(r.randf_range(-0.6, 0.6), 0, r.randf_range(-0.6, 0.6)), r.randf() * TAU,
			Vector3.ONE * r.randf_range(0.8, 1.4))
	f._solid(at + Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 1.0))
	if lit:
		_light(cell, at + Vector3(0, 1.1, 0), Color(1.0, 0.7, 0.35), 0.9, 4.5)


## Guardias de piedra: antiguos caídos de la fortaleza.
func _statue(at: Vector3, yaw: float, r: RandomNumberGenerator) -> void:
	var stone := _mat([
		Color(0.3, 0.29, 0.28), Color(0.25, 0.31, 0.27), Color(0.2, 0.17, 0.17),
		Color(0.2, 0.27, 0.2), Color(0.31, 0.38, 0.44), Color(0.3, 0.27, 0.36)
	][theme])
	f._solid(at + Vector3(0, 1.1, 0), Vector3(1.2, 2.2, 1.2))
	Body.box(f, Vector3(1.25, 0.5, 1.25), at + Vector3(0, 0.25, 0), stone)
	Body.box(f, Vector3(1.0, 0.14, 1.0), at + Vector3(0, 0.57, 0), stone)
	var model: Node3D = load("res://assets/kaykit/personajes/%s.glb" % ("Knight" if r.randf() < 0.55 else "Skeleton_Warrior")).instantiate()
	model.position = at + Vector3(0, 0.62, 0)
	model.rotation.y = yaw + PI  # mira hacia dentro de la sala
	model.scale = Vector3.ONE * 0.78
	f.add_child(model)
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var n := str(mesh.name)
		if n.contains("Offhand") or n.contains("1H_Sword") or n.contains("Badge") or n.contains("Rectangle") or n.contains("Spike"):
			mesh.visible = false
		mesh.material_override = stone
	var anim: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	anim.play(["Idle", "2H_Melee_Idle", "Blocking", "Cheer"][r.randi_range(0, 3)])
	anim.seek(r.randf() * 0.5, true)
	anim.pause()


func _bone_pile(at: Vector3, r: RandomNumberGenerator) -> void:
	var bone := _mat(Color(0.74, 0.7, 0.58))
	var dark := _mat(Color(0.07, 0.05, 0.04))
	for i in 7:
		var pos := at + Vector3(r.randf_range(-0.7, 0.7), 0.1 + r.randf() * 0.18, r.randf_range(-0.7, 0.7))
		Body.box(f, Vector3(0.09, 0.09, r.randf_range(0.35, 0.75)), pos, bone, Vector3(r.randf_range(-20, 20), r.randf() * 360, 0))
	for i in 3:
		var skull := Node3D.new()
		skull.position = at + Vector3(r.randf_range(-0.5, 0.5), 0.26 + i * 0.07, r.randf_range(-0.5, 0.5))
		skull.rotation.y = atan2(-CORNERS[0].x, -CORNERS[0].z) + r.randf_range(-1.5, 1.5)
		f.add_child(skull)
		Body.box(skull, Vector3(0.3, 0.27, 0.3), Vector3.ZERO, bone)
		for x in [-0.07, 0.07]:
			Body.box(skull, Vector3(0.08, 0.08, 0.02), Vector3(x, 0.02, 0.16), dark)


# --- salas especiales ---

func _campfire(cell: Vector2i, at: Vector3) -> void:
	var wood := _mat(Color(0.22, 0.13, 0.07))
	for i in 4:
		Body.box(f, Vector3(0.18, 0.16, 1.1), at + Vector3(0, 0.13 + i * 0.085, 0), wood, Vector3(0, i * 45, 0))
	for i in 8:
		Body.box(f, Vector3(0.28, 0.18, 0.28), at + Vector3(cos(TAU * i / 8), 0, sin(TAU * i / 8)) * 0.75 + Vector3(0, 0.14, 0), _mat(Color(0.3, 0.28, 0.27)))
	f._solid(at + Vector3(0, 0.25, 0), Vector3(1.4, 0.5, 1.4))
	_flames(cell, at + Vector3(0, 0.25, 0), Color(1.0, 0.55, 0.1), 22, 0.2, 1.4)
	_light(cell, at + Vector3(0, 1.2, 0), Color(1.0, 0.6, 0.25), 1.8, 9.0)
	# La tienda y los pertrechos de quien llegó antes que tú.
	f._prop("barrel_small_stack", at + Vector3(-2.2, 0, 1.6), PI / 2, Vector3(0.7, 0.7, 0.7))


func _throne(cell: Vector2i, c: Vector3) -> void:
	var stone := _mat(Color(0.14, 0.12, 0.14))
	var gold := _mat(Color(0.75, 0.55, 0.18), 0.25)
	var cloth := _mat(Color(0.35, 0.04, 0.05))
	# Alfombra larga desde la entrada hasta el trono (cruza el umbral hasta +10,0).
	Body.box(f, Vector3(3.4, 0.016, 17.6), c + Vector3(0, 0.066, 1.2), cloth)
	for x in [-1.55, 1.55]:
		Body.box(f, Vector3(0.18, 0.022, 17.6), c + Vector3(x, 0.075, 1.2), gold)
	var back := c + Vector3(0, 0, -8.3)
	Body.box(f, Vector3(4.6, 0.3, 2.4), back + Vector3(0, 0.15, 0), stone)
	f._solid(back + Vector3(0, 1.2, -0.3), Vector3(2.4, 2.4, 1.6))
	Body.box(f, Vector3(1.9, 0.8, 1.3), back + Vector3(0, 0.7, -0.1), stone)
	Body.box(f, Vector3(1.6, 0.18, 1.0), back + Vector3(0, 1.18, 0), cloth)
	Body.box(f, Vector3(1.9, 3.0, 0.35), back + Vector3(0, 2.3, -0.75), stone)
	for x in [-0.95, -0.45, 0.45, 0.95]:
		Body.box(f, Vector3(0.18, 0.9 if absf(x) > 0.6 else 1.4, 0.18), back + Vector3(x, 4.1, -0.75), gold)
	for x in [-1.2, 1.2]:
		Body.box(f, Vector3(0.45, 1.2, 1.3), back + Vector3(x, 0.9, -0.1), stone)
	for x in [-4.6, 4.6]:
		_statue(c + Vector3(x, 0, -8.0), 0.0 if x == 0 else atan2(x * 0.2, -8.0), SeedUtil.rng("trono", str(x)))
		_brazier(cell, c + Vector3(x * 0.72, 0, -6.2))
		_brazier(cell, c + Vector3(x * 1.75, 0, 2.0))


# --- cada zona ---

func _theme_touch(cell: Vector2i, type: String, c: Vector3, r: RandomNumberGenerator) -> void:
	match theme:
		0:  # murallas viejas: musgo y hierbajos
			var moss := _mat(Color(0.18, 0.3, 0.12, 0.6), 0.0, 1)
			for i in 7:
				_patch(c + _near_wall(r), r.randf_range(0.5, 1.3), moss, i)
			var leaf := PrismMesh.new()
			leaf.size = Vector3(0.09, 0.3, 0.05)
			_many(leaf, _mat(Color(0.24, 0.36, 0.13)), c, r, 36, 0.16, 0.7, 1.5, false, true, type == "trono")
		1:  # catacumbas: nichos, sarcófagos y fuegos fatuos
			for s in [-1.0, 1.0]:
				if r.randf() < 0.6 and type != "trono":
					var dir := Vector2i(int(s), 0)
					_coffin(c + Vector3(s * (_wall_dist(cell, dir) - 0.65), 0, 4.6 * (1.0 if r.randf() < 0.5 else -1.0)))
			_flames(cell, c + Vector3(0, 0.4, 0), Color(0.35, 1.0, 0.55), 10, 7.5, 0.5, 3.5)
		2:  # la forja: grietas de lava, yunques y chispas
			var lava := _mat(Color(1.0, 0.32, 0.03), 2.0)
			for i in 9:
				var at := c + _near_wall(r)
				var near_z_wall := absf(at.z - c.z) > absf(at.x - c.x)
				var yaw := (90.0 if near_z_wall else 0.0) + r.randf_range(-12.0, 12.0)
				Body.box(f, Vector3(0.09, 0.016, r.randf_range(0.4, 0.85)),
					at + Vector3(0, 0.07, 0), lava, Vector3(0, yaw, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if r.randf() < 0.4 and type != "trono":
				_anvil(c + Vector3(8.4 * (1.0 if r.randf() < 0.5 else -1.0), 0, 6.4))
			_flames(cell, c + Vector3(0, 0.1, 0), Color(1.0, 0.45, 0.05), 18, 8.0, 1.1, 2.6)
		3:  # el pantano podrido: agua estancada, juncos y raíces
			var water := _mat(Color(0.18, 0.34, 0.12, 0.72), 0.0, 1)
			for i in 5:
				_patch(c + _near_wall(r), r.randf_range(0.65, 1.4), water, i)
			var reed := BoxMesh.new()
			reed.size = Vector3(0.055, 0.55, 0.055)
			_many_near_wall(reed, _mat(Color(0.25, 0.34, 0.11)), c, r, 18, 0.28, 0.7, 1.35)
			var mushroom := SphereMesh.new()
			mushroom.radius = 0.12
			mushroom.height = 0.12
			_many_near_wall(mushroom, _mat(Color(0.62, 0.92, 0.28), 1.8), c, r, 8, 0.14, 0.7, 1.25)
			var root_mat := _mat(Color(0.19, 0.15, 0.1))
			for i in 3:
				var at := c + _near_wall(r)
				var along_x := absf(at.x - c.x) < absf(at.z - c.z)
				var root_size := Vector3(0.12, 0.16, 1.25) if along_x else Vector3(1.25, 0.16, 0.12)
				for branch in 3:
					var offset := Vector3(r.randf_range(-0.35, 0.35), 0.08, r.randf_range(-0.35, 0.35))
					Body.box(f, root_size * Vector3(r.randf_range(0.8, 1.2), 1.0, 1.0), at + offset, root_mat,
						Vector3(r.randf_range(-8, 8), r.randf_range(-35, 35), r.randf_range(-8, 8)))
			_ambient_particles(cell, c + Vector3(0, 0.18, 0), Color(0.48, 0.68, 0.35, 0.2), 9,
				Vector3(7.0, 0.16, 7.0), Vector3(0.0, 0.2, 0.0), 160.0, 0.02, 0.08, Vector3.ZERO, 5.0, Vector3(0.3, 0.09, 0.16))
		4:  # las cumbres heladas: nieve, hielo y escarcha
			var snow := _mat(Color(0.78, 0.88, 0.95, 0.78), 0.0, 1)
			for i in 8:
				_patch(c + _near_wall(r), r.randf_range(0.7, 1.5), snow, i)
			var ice := PrismMesh.new()
			ice.size = Vector3(0.28, 0.9, 0.28)
			_many_near_wall(ice, _mat(Color(0.35, 0.72, 0.95), 0.55), c, r, 9, 0.42, 0.55, 1.15)
			# Carámbanos colgados del borde superior interior de los muros (las salas no tienen techo).
			var icicle := CylinderMesh.new()
			icicle.bottom_radius = 0.09
			icicle.top_radius = 0.015
			icicle.height = 0.55
			var icicle_places: Array = []
			for d in MapGen.DIRS:
				if d.y == 1:
					continue
				var dir := Vector3(d.x, 0, d.y)
				var along := Vector3(absf(d.y), 0, absf(d.x))
				var face := c + dir * (_wall_dist(cell, d) - 0.12)
				for k in 3:
					var s := -1.0 if k == 0 else (1.0 if k == 1 else (1.0 if r.randf() < 0.5 else -1.0))
					var dist := r.randf_range(3.0, 8.2)
					icicle_places.append(face + along * s * dist + Vector3(0, 3.05, 0))
			var icicles := MultiMesh.new()
			icicles.transform_format = MultiMesh.TRANSFORM_3D
			icicles.mesh = icicle
			icicles.instance_count = icicle_places.size()
			for i in icicle_places.size():
				var basis := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, PI)
				icicles.set_instance_transform(i, Transform3D(basis.scaled(Vector3.ONE * r.randf_range(0.6, 1.05)), icicle_places[i]))
			var icicle_node := MultiMeshInstance3D.new()
			icicle_node.multimesh = icicles
			icicle_node.material_override = _mat(Color(0.64, 0.82, 0.91, 0.88), 0.15)
			icicle_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			f.add_child(icicle_node)
			var rock_mat := _mat(Color(0.28, 0.34, 0.37))
			var frost := _mat(Color(0.72, 0.86, 0.91))
			for i in 4:
				var at := c + _near_wall(r)
				Body.box(f, Vector3(0.48, 0.3, 0.4), at + Vector3(0, 0.15, 0), rock_mat,
					Vector3(r.randf_range(-12, 12), r.randf() * 180, r.randf_range(-12, 12))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				Body.box(f, Vector3(0.34, 0.045, 0.27), at + Vector3(0, 0.32, 0), frost,
					Vector3(0, r.randf() * 180, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_ambient_particles(cell, c + Vector3(0, 3.0, 0), Color(0.82, 0.92, 1.0, 0.95), 20,
				Vector3(7.0, 1.8, 7.0), Vector3(0.0, -1.0, 0.0), 12.0, 0.12, 0.34, Vector3(0.0, -0.08, 0.0), 5.0, Vector3(0.045, 0.045, 0.045))
		5:  # trono de ceniza: cristales y ceniza amontonada
			var crystal := _mat(Color(0.62, 0.42, 1.0), 1.6)
			for i in 5:
				var at := c + _near_wall(r)
				for k in 3:
					Body.box(f, Vector3(0.14, r.randf_range(0.35, 1.0), 0.14), at + Vector3(k * 0.18 - 0.18, 0.25, r.randf_range(-0.2, 0.2)), crystal,
						Vector3(r.randf_range(-22, 22), r.randf() * 90, r.randf_range(-22, 22)))
			var ash_mat := _mat(Color(0.5, 0.47, 0.52, 0.5), 0.0, 1)
			for i in 6:
				_patch(c + _near_wall(r), r.randf_range(0.6, 1.6), ash_mat, i)
			_flames(cell, c + Vector3(0, 0.3, 0), Color(0.72, 0.55, 1.0), 12, 8.0, 0.6, 3.5)


func _ambient_particles(cell: Vector2i, at: Vector3, color: Color, amount: int, extents: Vector3,
		direction: Vector3, spread: float, velocity_min: float, velocity_max: float, gravity: Vector3, life: float, size: Vector3) -> void:
	var particles := CPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = life
	particles.preprocess = life
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = extents
	particles.direction = direction
	particles.spread = spread
	particles.gravity = gravity
	particles.initial_velocity_min = velocity_min
	particles.initial_velocity_max = velocity_max
	var mesh := BoxMesh.new()
	mesh.size = size
	particles.mesh = mesh
	var material := _mat(color)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	particles.material_override = material
	particles.position = at
	particles.visible = false
	f.add_child(particles)
	if not f.effects.has(cell):
		f.effects[cell] = []
	f.effects[cell].append(particles)


## Un punto pegado a una pared, lejos de los pasos entre puertas y esquinas ocupadas.
func _near_wall(r: RandomNumberGenerator) -> Vector3:
	var far := r.randf_range(7.2, 8.4) * (1.0 if r.randf() < 0.5 else -1.0)
	var along := r.randf_range(3.2, 7.6) * (1.0 if r.randf() < 0.5 else -1.0)
	return Vector3(far, 0, along) if r.randf() < 0.5 else Vector3(along, 0, far)


func _patch(at: Vector3, radius: float, mat: Material, layer := 0) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.012
	mesh.radial_segments = 9
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var patch_material := mat.duplicate() as BaseMaterial3D
	patch_material.render_priority = layer + 1
	node.material_override = patch_material
	node.position = at + Vector3(0, 0.07, 0)
	node.scale.z = 0.7
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(node)


func _coffin(at: Vector3) -> void:
	if not f.free_at(at, 0.9):
		return
	var stone := _mat(Color(0.22, 0.27, 0.24))
	f._solid(at + Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 2.2))
	Body.box(f, Vector3(1.0, 0.6, 2.2), at + Vector3(0, 0.3, 0), stone)
	Body.box(f, Vector3(1.14, 0.16, 2.34), at + Vector3(0, 0.68, 0), stone, Vector3(0, 0, 3))
	Body.box(f, Vector3(0.14, 0.05, 1.3), at + Vector3(0, 0.78, 0), _mat(Color(0.35, 0.9, 0.55), 1.0))
	Body.box(f, Vector3(0.6, 0.05, 0.14), at + Vector3(0, 0.8, -0.35), _mat(Color(0.35, 0.9, 0.55), 1.0))


func _anvil(at: Vector3) -> void:
	if not f.free_at(at, 0.5):
		return
	var iron := _mat(Color(0.16, 0.16, 0.18))
	f._solid(at + Vector3(0, 0.45, 0), Vector3(1.0, 0.9, 0.8))
	Body.box(f, Vector3(0.6, 0.45, 0.55), at + Vector3(0, 0.23, 0), _mat(Color(0.25, 0.14, 0.08)))
	Body.box(f, Vector3(0.35, 0.22, 0.3), at + Vector3(0, 0.55, 0), iron)
	Body.box(f, Vector3(1.1, 0.2, 0.42), at + Vector3(0, 0.76, 0), iron)
	Body.box(f, Vector3(0.35, 0.05, 0.3), at + Vector3(-0.1, 0.89, 0), _mat(Color(1.0, 0.4, 0.05), 1.8))


## Lo que se ve más allá de los muros: suelo oscuro y torres lejanas, para que no flote en la nada.
func outside(map: Dictionary) -> void:
	var low := Vector3.ZERO
	var high := Vector3.ZERO
	for cell in map["rooms"]:
		var c: Vector3 = f.center(cell)
		low = low.min(c)
		high = high.max(c)
	var span := high - low + Vector3(90, 0, 90)
	Body.box(f, Vector3(span.x, 0.2, span.z), (low + high) / 2.0 + Vector3(0, -1.2, 0),
		_mat([
			Color(0.045, 0.04, 0.038), Color(0.02, 0.045, 0.033), Color(0.06, 0.02, 0.012),
			Color(0.025, 0.045, 0.02), Color(0.52, 0.62, 0.68), Color(0.04, 0.032, 0.062)
		][theme]))
	var r := SeedUtil.rng("fuera", str(map["rooms"].size()) + str(map["boss"]))
	var rock := _mat([
		Color(0.14, 0.13, 0.13), Color(0.09, 0.14, 0.11), Color(0.13, 0.08, 0.07),
		Color(0.08, 0.13, 0.07), Color(0.28, 0.36, 0.42), Color(0.13, 0.11, 0.18)
	][theme])
	for cell in map["rooms"]:
		for d in MapGen.DIRS:
			if map["rooms"].has(cell + d) or MapGen.secret_wall(map, cell, d):
				continue
			var c: Vector3 = f.center(cell) + Vector3(d.x, 0, d.y) * r.randf_range(13.0, 17.0) + Vector3(absf(d.y), 0, absf(d.x)) * r.randf_range(-8.0, 8.0)
			var height := r.randf_range(2.0, 7.0) * (0.35 if d.y == 1 else 1.0)
			var size := Vector3(r.randf_range(2.0, 4.5), height, r.randf_range(2.0, 4.5))
			var tower := Node3D.new()
			tower.position = c + Vector3(0, height / 2.0 - 1.2, 0)
			tower.rotation_degrees = Vector3(0, r.randf() * 90, r.randf_range(-6, 6))
			f.add_child(tower)
			Body.box(tower, size, Vector3.ZERO, rock)
			if r.randf() < 0.25 and d.y != 1:
				Body.box(tower, Vector3(0.3, 0.55, 0.05), Vector3(0, height * 0.12, size.z / 2.0 + 0.03), _mat(_fire_color(), 1.8))


# --- lo propio de cada zona ---

func _cone(at: Vector3, bottom: float, top: float, height: float, mat: Material, tilt := Vector3.ZERO) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 7
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at + Vector3(0, height / 2.0, 0)
	node.rotation_degrees = tilt
	node.visibility_range_end = 50.0
	f.add_child(node)


## Un adorno de la zona. Devuelve su alto si estorba el paso (0 si se puede pisar).
func prop(at: Vector3, kind: String, r: RandomNumberGenerator, tint := Color.WHITE) -> float:
	var size := r.randf_range(0.8, 1.25)
	match kind:
		"arena":  # cactus y dunas
			if r.randf() < 0.55:
				var green := _mat(Color(0.2, 0.46, 0.22))
				_cone(at, 0.24 * size, 0.2 * size, 1.9 * size, green)
				for s in [-1.0, 1.0]:
					Body.box(f, Vector3(0.4, 0.14, 0.14), at + Vector3(s * 0.32, 0.85 * size + s * 0.15, 0), green)
					_cone(at + Vector3(s * 0.48, 0.85 * size + s * 0.15, 0), 0.1, 0.08, 0.55 * size, green)
				return 1.6
			_cone(at, 1.1 * size, 0.1, 0.34 * size, _mat(Color(0.82, 0.64, 0.32)))
		"juncos":  # juncos y hongos venenosos
			if r.randf() < 0.6:
				var reed := _mat(Color(0.42, 0.52, 0.12))
				for i in 9:
					var off := Vector3(r.randf_range(-0.5, 0.5), 0, r.randf_range(-0.5, 0.5))
					_cone(at + off, 0.035, 0.012, r.randf_range(0.6, 1.5), reed, Vector3(r.randf_range(-12, 12), 0, r.randf_range(-12, 12)))
			else:
				_cone(at, 0.16 * size, 0.13 * size, 0.8 * size, _mat(Color(0.75, 0.72, 0.55)))
				_cone(at + Vector3(0, 0.75 * size, 0), 0.6 * size, 0.05, 0.4 * size, _mat(Color(0.65, 0.95, 0.2), 0.8))
				return 1.1
		"hielo":  # agujas de hielo
			var ice := _mat(Color(0.7, 0.9, 1.0, 0.8), 0.5)
			for i in 4:
				var off := Vector3(r.randf_range(-0.35, 0.35), 0, r.randf_range(-0.35, 0.35))
				_cone(at + off, 0.22 * size, 0.01, r.randf_range(0.7, 2.0), ice, Vector3(r.randf_range(-18, 18), 0, r.randf_range(-18, 18)))
			return 1.4
		"agua":  # pilotes rotos y nenúfares
			if r.randf() < 0.45:
				_cone(at, 0.3 * size, 0.26 * size, r.randf_range(0.5, 1.6), _mat(Color(0.25, 0.3, 0.32)))
				return 1.0
			for i in 5:
				var off := Vector3(r.randf_range(-0.9, 0.9), 0.06, r.randf_range(-0.9, 0.9))
				_cone(at + off, r.randf_range(0.18, 0.34), 0.18, 0.03, _mat(Color(0.14, 0.46, 0.26)))
		"brasas":  # rocas al rojo
			_cone(at, 0.55 * size, 0.2 * size, 0.7 * size, _mat(Color(0.13, 0.07, 0.06)))
			_cone(at + Vector3(0, 0.6 * size, 0), 0.2 * size, 0.02, 0.18, _mat(Color(1.0, 0.35, 0.03), 2.5))
			return 0.8
		"huesos":  # estacas con calaveras
			_cone(at, 0.05, 0.05, 1.5 * size, _mat(Color(0.2, 0.14, 0.1)))
			_cone(at + Vector3(0, 1.45 * size, 0), 0.17, 0.13, 0.28, _mat(Color(0.78, 0.74, 0.6)))
			return 1.5
		"ceniza":  # obeliscos violeta
			_cone(at, 0.32 * size, 0.12 * size, 2.2 * size, _mat(Color(0.16, 0.12, 0.24)))
			_cone(at + Vector3(0, 2.25 * size, 0), 0.16, 0.01, 0.35, _mat(Color(0.7, 0.45, 1.0), 2.2))
			return 2.0
		"arboles":  # troncos secos
			var bark := _mat(Color(0.24, 0.17, 0.11))
			_cone(at, 0.26 * size, 0.12 * size, 2.4 * size, bark)
			for i in 4:
				_cone(at + Vector3(0, r.randf_range(1.2, 2.0) * size, 0), 0.08, 0.02, 1.0 * size, bark,
					Vector3(r.randf_range(-65, 65), 0, r.randf_range(-65, 65)))
			return 2.0
		"ruinas":  # columnas rotas y cascotes
			var stone := _mat(Color(0.55, 0.52, 0.46))
			var tall := r.randf_range(0.6, 2.2)
			_cone(at, 0.38, 0.34, tall, stone)
			_cone(at + Vector3(0.6, 0, 0.3), 0.22, 0.14, 0.24, stone, Vector3(0, 0, 14))
			return tall
		"tumbas":  # lápidas torcidas
			var slab := _mat(Color(0.36, 0.38, 0.4))
			Body.box(f, Vector3(0.62, 0.9 * size, 0.16), at + Vector3(0, 0.45 * size, 0), slab, Vector3(0, r.randf_range(-20, 20), r.randf_range(-9, 9)))
			Body.box(f, Vector3(0.7, 0.14, 1.0), at + Vector3(0, 0.07, 0.4), _mat(Color(0.22, 0.2, 0.18)))
			return 0.9
		"cristales":  # racimos del color de la zona
			var gem := _mat(Color(tint.r, tint.g, tint.b, 0.9), 1.4)
			for i in 5:
				var off := Vector3(r.randf_range(-0.4, 0.4), 0, r.randf_range(-0.4, 0.4))
				_cone(at + off, 0.17 * size, 0.01, r.randf_range(0.4, 1.4), gem, Vector3(r.randf_range(-32, 32), 0, r.randf_range(-32, 32)))
			return 1.0
		"hongos":  # setas grandes y pequeñas
			for i in 3:
				var off := Vector3(r.randf_range(-0.45, 0.45), 0, r.randf_range(-0.45, 0.45)) * float(i)
				var high: float = (1.3 - i * 0.38) * size
				_cone(at + off, 0.12, 0.09, high, _mat(Color(0.8, 0.76, 0.66)))
				_cone(at + off + Vector3(0, high - 0.05, 0), 0.52 - i * 0.12, 0.04, 0.34, _mat(Color(tint.r, tint.g, tint.b), 1.1))
			return 1.4
		"flores":  # matas en flor
			for i in 8:
				var off := Vector3(r.randf_range(-0.8, 0.8), 0, r.randf_range(-0.8, 0.8))
				var high := r.randf_range(0.2, 0.55)
				_cone(at + off, 0.03, 0.02, high, _mat(Color(0.2, 0.42, 0.18)))
				_cone(at + off + Vector3(0, high, 0), 0.04, 0.17, 0.12, _mat(Color(0.86, 0.1, 0.2) if i % 3 else Color(0.95, 0.8, 0.85), 0.5))
		"cajas":  # cajas y barriles
			var wood := _mat(Color(0.46, 0.29, 0.13))
			if r.randf() < 0.5:
				Body.box(f, Vector3.ONE * 0.62, at + Vector3(0, 0.31, 0), wood, Vector3(0, r.randf_range(0, 45), 0))
				Body.box(f, Vector3.ONE * 0.42, at + Vector3(0, 0.83, 0), wood, Vector3(0, r.randf_range(0, 45), 0))
				return 1.0
			_cone(at, 0.34, 0.3, 0.9, wood)
			_cone(at + Vector3(0, 0.62, 0), 0.35, 0.35, 0.07, _mat(Color(0.18, 0.18, 0.2)))
			return 0.9
		"oro":  # montones de monedas y cofres abiertos
			var coin := _mat(Color(1.0, 0.76, 0.18), 0.45)
			_cone(at, 0.6 * size, 0.08, 0.5 * size, coin)
			for i in 6:
				_cone(at + Vector3(r.randf_range(-0.8, 0.8), 0, r.randf_range(-0.8, 0.8)), 0.12, 0.12, 0.05, coin)
		"engranajes":  # ruedas dentadas tiradas o en pie
			var brass := _mat(Color(0.55, 0.4, 0.18), 0.15)
			var high := 0.55 * size
			for i in 8:
				var a := TAU * i / 8.0
				Body.box(f, Vector3(0.24, 0.24, 0.16), at + Vector3(cos(a) * high, high + sin(a) * high, 0), brass, Vector3(0, 0, rad_to_deg(a)))
				Body.box(f, Vector3(high, 0.1, 0.1), at + Vector3(cos(a) * high / 2.0, high + sin(a) * high / 2.0, 0), brass, Vector3(0, 0, rad_to_deg(a)))
			return 1.0
		"coral":
			var coral := _mat(Color(1.0, 0.4, 0.45) if r.randf() < 0.5 else Color(0.95, 0.65, 0.25), 0.6)
			for i in 6:
				var off := Vector3(r.randf_range(-0.35, 0.35), 0, r.randf_range(-0.35, 0.35))
				_cone(at + off, 0.1, 0.05, r.randf_range(0.5, 1.5) * size, coral, Vector3(r.randf_range(-30, 30), 0, r.randf_range(-30, 30)))
			return 1.0
		"jaulas":  # jaulas oxidadas
			var rust := _mat(Color(0.3, 0.2, 0.16))
			for i in 8:
				var a := TAU * i / 8.0
				_cone(at + Vector3(cos(a), 0, sin(a)) * 0.45, 0.035, 0.035, 1.5 * size, rust)
			_cone(at + Vector3(0, 1.5 * size, 0), 0.52, 0.05, 0.22, rust)
			return 1.6
		"velas":  # grupos de velas encendidas
			for i in 6:
				var off := Vector3(r.randf_range(-0.55, 0.55), 0, r.randf_range(-0.55, 0.55))
				var high := r.randf_range(0.2, 0.75)
				_cone(at + off, 0.07, 0.06, high, _mat(Color(0.9, 0.86, 0.72)))
				_cone(at + off + Vector3(0, high, 0), 0.05, 0.005, 0.14, _mat(Color(1.0, 0.6, 0.15), 3.0))
		"huevos":
			var shell := _mat(Color(0.78, 0.86, 0.55), 0.35)
			for i in 5:
				var off := Vector3(r.randf_range(-0.5, 0.5), 0, r.randf_range(-0.5, 0.5))
				var high := r.randf_range(0.3, 0.75) * size
				_cone(at + off, high * 0.3, high * 0.42, high * 0.5, shell)
				_cone(at + off + Vector3(0, high * 0.5, 0), high * 0.42, high * 0.08, high * 0.55, shell)
			return 0.8
		"armas":  # espadas clavadas
			var blade := _mat(Color(0.62, 0.65, 0.7), 0.1)
			for i in 3:
				var off := Vector3(r.randf_range(-0.6, 0.6), 0, r.randf_range(-0.6, 0.6))
				var lean := r.randf_range(-16, 16)
				Body.box(f, Vector3(0.12, 1.0 * size, 0.04), at + off + Vector3(0, 0.45 * size, 0), blade, Vector3(0, r.randf_range(0, 180), lean))
				Body.box(f, Vector3(0.34, 0.07, 0.08), at + off + Vector3(0, 0.98 * size, 0), _mat(Color(0.35, 0.25, 0.1)), Vector3(0, 0, lean))
			return 1.1
		"espejos":  # marcos con cristal
			var frame := _mat(Color(0.6, 0.48, 0.2))
			var turn := r.randf_range(-40, 40)
			Body.box(f, Vector3(0.9, 1.8 * size, 0.12), at + Vector3(0, 0.9 * size, 0), frame, Vector3(0, turn, 0))
			Body.box(f, Vector3(0.7, 1.55 * size, 0.16), at + Vector3(0, 0.9 * size, 0), _mat(Color(0.75, 0.9, 1.0), 0.7), Vector3(0, turn, 0))
			return 1.8
		"raices":  # raíces que salen del suelo
			var root := _mat(Color(0.3, 0.2, 0.09))
			for i in 7:
				var off := Vector3(r.randf_range(-0.55, 0.55), 0, r.randf_range(-0.55, 0.55))
				_cone(at + off, 0.14 * size, 0.02, r.randf_range(0.5, 1.5), root, Vector3(r.randf_range(-48, 48), 0, r.randf_range(-48, 48)))
			return 0.9
	return 0.0


## Lo que flota en el aire de la sala.
func air(cell: Vector2i, c: Vector3, kind: String) -> void:
	var wide := Vector3(8.5, 1.2, 8.5)
	match kind:
		"arena":
			_ambient_particles(cell, c + Vector3(0, 1.4, 0), Color(0.95, 0.76, 0.42, 0.75), 55, wide, Vector3(1, 0, 0.2), 8.0, 2.5, 4.5, Vector3.ZERO, 3.0, Vector3(0.16, 0.025, 0.025))
		"juncos":
			_ambient_particles(cell, c + Vector3(0, 0.5, 0), Color(0.6, 0.95, 0.2, 0.7), 26, wide, Vector3.UP, 20.0, 0.1, 0.4, Vector3.ZERO, 4.0, Vector3(0.09, 0.09, 0.09))
		"hielo":
			_ambient_particles(cell, c + Vector3(0, 4.0, 0), Color(0.95, 0.98, 1.0), 90, wide, Vector3.DOWN, 25.0, 0.5, 1.0, Vector3(0.2, -0.2, 0), 4.5, Vector3(0.06, 0.06, 0.06))
		"agua":
			_ambient_particles(cell, c + Vector3(0, 5.0, 0), Color(0.55, 0.82, 1.0, 0.7), 60, wide, Vector3.DOWN, 2.0, 4.0, 6.0, Vector3(0, -4.0, 0), 1.0, Vector3(0.02, 0.3, 0.02))
		"brasas", "ceniza":
			var spark := Color(1.0, 0.45, 0.08) if kind == "brasas" else Color(0.72, 0.6, 0.95, 0.8)
			_ambient_particles(cell, c + Vector3(0, 0.4, 0), spark, 40, wide, Vector3.UP, 25.0, 0.3, 1.0, Vector3(0, 0.2, 0), 4.0, Vector3(0.05, 0.05, 0.05))
		"hojas":
			_ambient_particles(cell, c + Vector3(0, 4.0, 0), Color(0.75, 0.52, 0.14), 34, wide, Vector3(0.6, -1, 0), 30.0, 0.4, 1.1, Vector3(0.2, -0.3, 0), 4.5, Vector3(0.14, 0.02, 0.09))
		"petalos":
			_ambient_particles(cell, c + Vector3(0, 4.0, 0), Color(1.0, 0.55, 0.68), 45, wide, Vector3(0.4, -1, 0.2), 35.0, 0.3, 0.9, Vector3(0, -0.25, 0), 5.0, Vector3(0.09, 0.015, 0.07))
		"luciernagas":
			_ambient_particles(cell, c + Vector3(0, 1.4, 0), Color(0.95, 1.0, 0.45), 22, wide, Vector3.UP, 180.0, 0.2, 0.6, Vector3.ZERO, 4.0, Vector3(0.07, 0.07, 0.07))
		"polvo":
			_ambient_particles(cell, c + Vector3(0, 1.6, 0), Color(0.75, 0.68, 0.55, 0.55), 40, wide, Vector3(1, 0, 0), 90.0, 0.05, 0.25, Vector3.ZERO, 5.0, Vector3(0.05, 0.05, 0.05))
		"huesos":
			_ambient_particles(cell, c + Vector3(0, 1.0, 0), Color(0.4, 1.0, 0.65, 0.5), 18, wide, Vector3.UP, 60.0, 0.1, 0.3, Vector3.ZERO, 4.0, Vector3(0.12, 0.12, 0.12))
		"burbujas":
			_ambient_particles(cell, c + Vector3(0, 0.3, 0), Color(0.7, 0.95, 1.0, 0.6), 34, wide, Vector3.UP, 12.0, 0.4, 1.0, Vector3(0, 0.15, 0), 4.5, Vector3(0.08, 0.08, 0.08))
		"destellos":
			_ambient_particles(cell, c + Vector3(0, 1.8, 0), Color(1.0, 0.98, 0.85), 30, wide, Vector3.UP, 180.0, 0.02, 0.12, Vector3.ZERO, 2.5, Vector3(0.05, 0.05, 0.05))
		"humo":
			_ambient_particles(cell, c + Vector3(0, 0.3, 0), Color(0.3, 0.27, 0.26, 0.4), 28, wide, Vector3.UP, 20.0, 0.25, 0.6, Vector3(0.1, 0.1, 0), 5.0, Vector3(0.24, 0.24, 0.24))
