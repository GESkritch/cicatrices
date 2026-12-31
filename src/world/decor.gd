## El cariño de cada sala: braseros, estatuas, alfombras, huesos, cadenas... y un aire distinto
## cada tres niveles. Lo grande va en las esquinas y contra las paredes: la cruz entre puertas queda libre.
extends RefCounted

const Body = preload("res://src/actors/body.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const MapGen = preload("res://src/core/map_gen.gd")

const CORNERS := [Vector3(-8.3, 0, -8.3), Vector3(8.3, 0, -8.3), Vector3(-8.3, 0, 8.3), Vector3(8.3, 0, 8.3)]
const WALL := 9.35  # cara interior de las paredes

var f  # la fortaleza
var theme := 0  # 0 murallas, 1 catacumbas, 2 forja, 3 trono de ceniza
var mats := {}


func _mat(color: Color, glow := 0.0) -> StandardMaterial3D:
	var key := "%s %s" % [color.to_html(), glow]
	if not mats.has(key):
		var m := Body.material(color, glow)
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mats[key] = m
	return mats[key]


func room(cell: Vector2i, info: Dictionary, r: RandomNumberGenerator) -> void:
	var c: Vector3 = f.center(cell)
	var type: String = info["type"]
	_scatter(c, r)
	_walls(cell, info, c, r)
	match type:
		"trono":
			_throne(cell, c)
		"entrada":
			_carpet(c, info, Color(0.32, 0.07, 0.06))
			_campfire(cell, c + Vector3(-6.0, 0, 6.0))
		_:
			if info["main"]:
				_carpet(c, info, [Color(0.3, 0.08, 0.06), Color(0.07, 0.2, 0.14), Color(0.24, 0.1, 0.04), Color(0.16, 0.08, 0.28)][theme])
			_corners(cell, type, c, r)
	_theme_touch(cell, type, c, r)


# --- suelo ---

## Piedrecitas y restos sueltos, muchos de una vez (cuestan casi nada).
func _scatter(c: Vector3, r: RandomNumberGenerator) -> void:
	var stone: Color = [Color(0.27, 0.25, 0.23), Color(0.2, 0.25, 0.21), Color(0.24, 0.17, 0.14), Color(0.22, 0.2, 0.27)][theme]
	var pebble := BoxMesh.new()
	pebble.size = Vector3(0.22, 0.09, 0.17)
	_many(pebble, _mat(stone), c, r, 26, 0.045, 0.5, 1.6)
	var chip := PrismMesh.new()
	chip.size = Vector3(0.26, 0.06, 0.2)
	_many(chip, _mat(stone.darkened(0.3)), c, r, 18, 0.055, 0.6, 1.4)
	var bone := CapsuleMesh.new()
	bone.radius = 0.045
	bone.height = 0.55
	_many(bone, _mat(Color(0.72, 0.68, 0.56)), c, r, [3, 14, 4, 7][theme], 0.05, 0.8, 1.2, true)


func _many(mesh: Mesh, mat: Material, c: Vector3, r: RandomNumberGenerator, amount: int, height: float, low: float, high: float, flat := false) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = amount
	for i in amount:
		# Más restos cerca de las paredes, donde nadie barre.
		var at := Vector3(r.randf_range(-9.0, 9.0), height, r.randf_range(-9.0, 9.0))
		if i % 2 == 0:
			var axis := r.randi_range(0, 1)
			var edge := r.randf_range(7.6, 9.1) * (1.0 if r.randf() < 0.5 else -1.0)
			if axis == 0:
				at.x = edge
			else:
				at.z = edge
		var basis := Basis(Vector3.UP, r.randf() * TAU)
		if flat:
			basis = basis * Basis(Vector3.RIGHT, PI / 2)
		multi.set_instance_transform(i, Transform3D(basis.scaled(Vector3.ONE * r.randf_range(low, high)), c + at))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = mat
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
		var mid := c + dir * 5.5  # empieza donde acaba el cuadro central
		Body.box(f, along * 8.4 + side * 2.6 + Vector3(0, 0.02, 0), mid + Vector3(0, 0.06, 0), _mat(color))
		for s in [-1.0, 1.0]:
			Body.box(f, along * 8.4 + side * 0.14 + Vector3(0, 0.03, 0), mid + side * s * 1.18 + Vector3(0, 0.067, 0), edge)
	Body.box(f, Vector3(2.6, 0.02, 2.6), c + Vector3(0, 0.06, 0), _mat(color.darkened(0.15)))


# --- paredes ---

func _walls(cell: Vector2i, info: Dictionary, c: Vector3, r: RandomNumberGenerator) -> void:
	for d in MapGen.DIRS:
		if d.y == 1:
			continue  # las del sur son bajas
		var dir := Vector3(d.x, 0, d.y)
		var along := Vector3(absf(d.y), 0, absf(d.x))
		var inward := atan2(float(-d.x), float(-d.y))
		var face := c + dir * WALL
		if d.x != 0:  # estandartes también en los costados
			for s in [-1.0, 1.0]:
				f._piece(f.banner, face + along * s * 6.2 + Vector3(0, -0.2, 0), inward, Vector3(0.85, 0.85, 0.85))
		for s in [-1.0, 1.0]:
			var roll := r.randf()
			var spot: Vector3 = face + along * s * r.randf_range(7.4, 8.4)
			if roll < 0.3:
				_chain(spot + Vector3(0, 3.2, 0) - dir * 0.1, r.randi_range(5, 9))
			elif roll < 0.5:
				f._piece("sword_shield", face + along * s * 5.2 + Vector3(0, 1.3, 0) - dir * 0.05, inward, Vector3(0.6, 0.6, 0.6))
		# Saeteras con luz fría de fuera.
		if d.y == -1 and not info["doors"].has(d):
			var glow := _mat([Color(0.5, 0.62, 0.95), Color(0.35, 0.9, 0.6), Color(1.0, 0.45, 0.12), Color(0.7, 0.55, 1.0)][theme], 1.6)
			for x in [-2.2, 0.0, 2.2]:
				Body.box(f, Vector3(0.28, 1.15, 0.06), face + Vector3(x, 2.3, 0.02), glow)
				Body.box(f, Vector3(0.62, 0.14, 0.14), face + Vector3(x, 1.65, 0.05), _mat(Color(0.16, 0.14, 0.14)))
	# Telarañas en un par de esquinas.
	for i in 4:
		if r.randf() < [0.2, 0.75, 0.15, 0.4][theme]:
			_web(c + Vector3(CORNERS[i].x, 3.0, CORNERS[i].z) * Vector3(1.1, 1, 1.1), CORNERS[i])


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
	f.add_child(node)


# --- esquinas ---

func _corners(cell: Vector2i, type: String, c: Vector3, r: RandomNumberGenerator) -> void:
	var lit := 0
	for i in 4:
		if type == "murallas" or (type == "cuartel" and i < 4 and r.randf() < 0.7):
			continue
		var at: Vector3 = c + CORNERS[i]
		var roll := r.randf()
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
	return [Color(1.0, 0.5, 0.1), Color(0.3, 1.0, 0.45), Color(1.0, 0.3, 0.05), Color(0.7, 0.45, 1.0)][theme]


func _brazier(cell: Vector2i, at: Vector3) -> void:
	var iron := _mat(Color(0.17, 0.15, 0.15))
	f._solid(at + Vector3(0, 0.6, 0), Vector3(0.9, 1.2, 0.9))
	Body.box(f, Vector3(0.22, 1.0, 0.22), at + Vector3(0, 0.5, 0), iron)
	Body.box(f, Vector3(0.7, 0.12, 0.7), at + Vector3(0, 0.08, 0), iron)
	Body.box(f, Vector3(0.95, 0.22, 0.95), at + Vector3(0, 1.08, 0), iron)
	Body.box(f, Vector3(0.66, 0.14, 0.66), at + Vector3(0, 1.22, 0), _mat(_fire_color(), 2.0))
	_flames(cell, at + Vector3(0, 1.35, 0), _fire_color(), 18, 0.24, 1.3)
	_light(cell, at + Vector3(0, 1.9, 0), _fire_color(), 1.5, 8.0)


func _candles(cell: Vector2i, at: Vector3, r: RandomNumberGenerator, lit: bool) -> void:
	for i in 3:
		f._piece("candle_triple", at + Vector3(r.randf_range(-0.6, 0.6), 0, r.randf_range(-0.6, 0.6)), r.randf() * TAU,
			Vector3.ONE * r.randf_range(0.8, 1.4))
	f._solid(at + Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 1.0))
	if lit:
		_light(cell, at + Vector3(0, 1.1, 0), Color(1.0, 0.7, 0.35), 0.9, 4.5)


## Guardias de piedra: antiguos caídos de la fortaleza.
func _statue(at: Vector3, yaw: float, r: RandomNumberGenerator) -> void:
	var stone := _mat([Color(0.3, 0.29, 0.28), Color(0.25, 0.31, 0.27), Color(0.2, 0.17, 0.17), Color(0.3, 0.27, 0.36)][theme])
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
		Body.box(f, Vector3(0.18, 0.16, 1.1), at + Vector3(0, 0.12, 0), wood, Vector3(0, i * 45, 0))
	for i in 8:
		Body.box(f, Vector3(0.28, 0.18, 0.28), at + Vector3(cos(TAU * i / 8), 0, sin(TAU * i / 8)) * 0.75 + Vector3(0, 0.08, 0), _mat(Color(0.3, 0.28, 0.27)))
	f._solid(at + Vector3(0, 0.25, 0), Vector3(1.4, 0.5, 1.4))
	_flames(cell, at + Vector3(0, 0.25, 0), Color(1.0, 0.55, 0.1), 22, 0.2, 1.4)
	_light(cell, at + Vector3(0, 1.2, 0), Color(1.0, 0.6, 0.25), 1.8, 9.0)
	# La tienda y los pertrechos de quien llegó antes que tú.
	f._prop("barrel_small_stack", at + Vector3(-2.2, 0, 1.6), PI / 2, Vector3(0.7, 0.7, 0.7))


func _throne(cell: Vector2i, c: Vector3) -> void:
	var stone := _mat(Color(0.14, 0.12, 0.14))
	var gold := _mat(Color(0.75, 0.55, 0.18), 0.25)
	var cloth := _mat(Color(0.35, 0.04, 0.05))
	# Alfombra larga desde la entrada hasta el trono.
	Body.box(f, Vector3(3.4, 0.02, 16.0), c + Vector3(0, 0.06, 0.6), cloth)
	for x in [-1.55, 1.55]:
		Body.box(f, Vector3(0.18, 0.03, 16.0), c + Vector3(x, 0.067, 0.6), gold)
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
			var moss := _mat(Color(0.18, 0.3, 0.12, 0.6))
			for i in 7:
				_patch(c + _near_wall(r), r.randf_range(0.5, 1.3), moss)
			var leaf := PrismMesh.new()
			leaf.size = Vector3(0.09, 0.3, 0.05)
			_many(leaf, _mat(Color(0.24, 0.36, 0.13)), c, r, 36, 0.13, 0.7, 1.5)
		1:  # catacumbas: nichos, sarcófagos y fuegos fatuos
			for s in [-1.0, 1.0]:
				if r.randf() < 0.6 and type != "trono":
					_coffin(c + Vector3(s * 8.6, 0, 6.45 * (1.0 if r.randf() < 0.5 else -1.0)))  # entre jarrones y esquina
			_flames(cell, c + Vector3(0, 0.4, 0), Color(0.35, 1.0, 0.55), 10, 7.5, 0.5, 3.5)
		2:  # la forja: grietas de lava, yunques y chispas
			var lava := _mat(Color(1.0, 0.32, 0.03), 2.0)
			for i in 9:
				var at := c + _near_wall(r)
				var yaw := r.randf() * 360.0
				for step in 3:
					Body.box(f, Vector3(0.09, 0.02, r.randf_range(0.4, 0.9)), at + Vector3(step * 0.2, 0.055, step * 0.35), lava,
						Vector3(0, yaw + step * r.randf_range(-35, 35), 0))
			if r.randf() < 0.4 and type != "trono":
				_anvil(c + Vector3(8.4 * (1.0 if r.randf() < 0.5 else -1.0), 0, 6.4))
			_flames(cell, c + Vector3(0, 0.1, 0), Color(1.0, 0.45, 0.05), 18, 8.0, 1.1, 2.6)
		_:  # trono de ceniza: cristales y ceniza amontonada
			var crystal := _mat(Color(0.62, 0.42, 1.0), 1.6)
			for i in 5:
				var at := c + _near_wall(r)
				for k in 3:
					Body.box(f, Vector3(0.14, r.randf_range(0.35, 1.0), 0.14), at + Vector3(k * 0.18 - 0.18, 0.25, r.randf_range(-0.2, 0.2)), crystal,
						Vector3(r.randf_range(-22, 22), r.randf() * 90, r.randf_range(-22, 22)))
			for i in 6:
				_patch(c + _near_wall(r), r.randf_range(0.6, 1.6), _mat(Color(0.5, 0.47, 0.52, 0.5)))
			_flames(cell, c + Vector3(0, 0.3, 0), Color(0.72, 0.55, 1.0), 12, 8.0, 0.6, 3.5)


## Un punto pegado a una pared, lejos de los pasos entre puertas.
func _near_wall(r: RandomNumberGenerator) -> Vector3:
	var far := r.randf_range(8.0, 9.0) * (1.0 if r.randf() < 0.5 else -1.0)
	var along := r.randf_range(3.2, 8.6) * (1.0 if r.randf() < 0.5 else -1.0)
	return Vector3(far, 0, along) if r.randf() < 0.5 else Vector3(along, 0, far)


func _patch(at: Vector3, radius: float, mat: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.012
	mesh.radial_segments = 9
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at + Vector3(0, 0.056, 0)
	node.scale.z = 0.7
	f.add_child(node)


func _coffin(at: Vector3) -> void:
	var stone := _mat(Color(0.22, 0.27, 0.24))
	f._solid(at + Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 2.2))
	Body.box(f, Vector3(1.0, 0.6, 2.2), at + Vector3(0, 0.3, 0), stone)
	Body.box(f, Vector3(1.14, 0.16, 2.34), at + Vector3(0, 0.68, 0), stone, Vector3(0, 0, 3))
	Body.box(f, Vector3(0.14, 0.05, 1.3), at + Vector3(0, 0.78, 0), _mat(Color(0.35, 0.9, 0.55), 1.0))
	Body.box(f, Vector3(0.6, 0.05, 0.14), at + Vector3(0, 0.78, -0.35), _mat(Color(0.35, 0.9, 0.55), 1.0))


func _anvil(at: Vector3) -> void:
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
		_mat([Color(0.045, 0.04, 0.038), Color(0.02, 0.045, 0.033), Color(0.06, 0.02, 0.012), Color(0.04, 0.032, 0.062)][theme]))
	var r := SeedUtil.rng("fuera", str(map["rooms"].size()) + str(map["boss"]))
	var rock := _mat([Color(0.14, 0.13, 0.13), Color(0.09, 0.14, 0.11), Color(0.13, 0.08, 0.07), Color(0.13, 0.11, 0.18)][theme])
	for cell in map["rooms"]:
		for d in MapGen.DIRS:
			if map["rooms"].has(cell + d):
				continue
			var c: Vector3 = f.center(cell) + Vector3(d.x, 0, d.y) * r.randf_range(13.0, 17.0) + Vector3(absf(d.y), 0, absf(d.x)) * r.randf_range(-8.0, 8.0)
			var height := r.randf_range(2.0, 7.0) * (0.35 if d.y == 1 else 1.0)
			Body.box(f, Vector3(r.randf_range(2.0, 4.5), height, r.randf_range(2.0, 4.5)), c + Vector3(0, height / 2.0 - 1.2, 0), rock,
				Vector3(0, r.randf() * 90, r.randf_range(-6, 6)))
			if r.randf() < 0.25 and d.y != 1:
				Body.box(f, Vector3(0.3, 0.55, 0.05), c + Vector3(0, height * 0.6, 2.4), _mat(_fire_color(), 1.8))
