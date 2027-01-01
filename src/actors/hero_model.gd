## Monta el personaje del jugador mezclando piezas: todos los modelos comparten esqueleto.
extends RefCounted

const Body = preload("res://src/actors/body.gd")
const Hero = preload("res://src/core/hero.gd")
const DIR := "res://assets/kaykit/personajes/"
const DYE := preload("res://src/actors/dye.gdshader")

const FILES := {"caballero": "Knight", "barbaro": "Barbarian", "picaro": "Rogue", "mago": "Mage", "encapuchado": "Rogue_Hooded"}
const PREFIX := {"caballero": "Knight", "barbaro": "Barbarian", "picaro": "Rogue", "mago": "Mage", "encapuchado": "Rogue"}
const HATS := {"yelmo": ["caballero", "Knight_Helmet"], "gorro de piel": ["barbaro", "Barbarian_Hat"], "sombrero de mago": ["mago", "Mage_Hat"]}
const SHIELDS := {"insignia": "Badge_Shield", "rectangular": "Rectangle_Shield", "de pinchos": "Spike_Shield"}
const BUILDS := {"normal": Vector3(1, 1, 1), "menuda": Vector3(0.9, 0.9, 0.9), "robusta": Vector3(1.14, 1.0, 1.1), "alta": Vector3(1.0, 1.1, 1.0)}
const EYE_COLORS := {
	"azul brillante": Color(0.15, 0.55, 1.0), "rojo brillante": Color(1.0, 0.08, 0.04),
	"verde brillante": Color(0.15, 1.0, 0.25), "oro brillante": Color(1.0, 0.65, 0.08),
	"cian brillante": Color(0.05, 1.0, 0.9), "violeta brillante": Color(0.7, 0.15, 1.0),
}


const HEAD_Y := 1.2414  # altura del hueso de la cabeza en los modelos
const SKIN := Color("f6c09c")
const NATURAL_HAIR := {"caballero": Color("e3be8f"), "barbaro": Color("8d837c"), "picaro": Color("834331"), "mago": Color("292528"), "encapuchado": Color("834331")}
enum {AS_IS, OWN_HAIR, BEARD, BROW, SCALP_SKIN, SCALP_HAIR}


## `inner` es el modelo del caballero ya instanciado; se le cambian las piezas.
static func dress(model, inner: Node3D, skeleton: Skeleton3D, hero: Dictionary) -> void:
	var look := Hero.clean(hero)
	var armor: Color = Hero.COLORS[look["color_armadura"]]
	var boots: Color = Hero.COLORS[look["color_botas"]]
	var details: Color = Hero.COLORS[look["color_detalles"]]
	for m in inner.find_children("*", "MeshInstance3D", true, false):
		m.visible = false
	for part in [["cabeza", ["Head"], Color.WHITE], ["torso", ["Body"], armor],
			["brazos", ["ArmLeft", "ArmRight"], armor], ["piernas", ["LegLeft", "LegRight"], boots]]:
		var source: String = look[part[0]]
		for suffix in part[1]:
			var name: String = "%s_%s" % [PREFIX[source], suffix]
			if suffix == "Head":
				_head(model, skeleton, look)
				continue
			_tint(model, _graft(skeleton, source, name), part[2])
	if HATS.has(look["casco"]):
		_tint(model, _graft(skeleton, HATS[look["casco"]][0], HATS[look["casco"]][1]), details)
	elif look["tocado"] == "capucha":
		_hood(model, skeleton, _cloth_color(look))
	if look["capa"] != "ninguna":
		var cape_source: String = look["capa"]
		_tint(model, _graft(skeleton, cape_source, "%s_Cape" % PREFIX[cape_source]), Hero.COLORS[look["color_capa"]])
	_hair(model, look)
	_face(model, look)
	_gear(skeleton, look, details)
	var height: float = {"baja": 0.92, "alta": 1.1, "muy alta": 1.2}.get(look["altura"], 1.0)
	var width: float = {"delgada": 0.86, "ancha": 1.12, "musculosa": 1.22}.get(look["anchura"], 1.0)
	inner.scale *= BUILDS[look["talla"]] * Vector3(width, height, width)


static func shield(look: Dictionary) -> Node3D:
	var choice: String = look.get("escudo", "redondo")
	if choice == "ninguno":
		return null
	var copy: Node3D
	if choice == "redondo":
		copy = load(DIR + "shield_round.gltf").instantiate()
	else:
		var source: Node = load(DIR + "Knight.glb").instantiate()
		var found: Node3D = source.find_child(SHIELDS[choice], true, false)
		copy = found.duplicate()
		copy.visible = true
		source.free()
	_tint_tree(copy, Hero.COLORS[Hero.clean(look)["color_escudo"]])
	return copy


static func _tint_tree(node: Node, color: Color) -> void:
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		_dye(mesh, color)
	if node is MeshInstance3D:
		_dye(node, color)


static var _tones := {}  # malla -> color medio que trae de fábrica


## El color medio de una pieza (sin contar la piel), mirando su textura.
static func _tone(mesh: MeshInstance3D) -> Color:
	var material := mesh.get_active_material(0) as BaseMaterial3D
	if not material or not material.albedo_texture:
		return Color(0.5, 0.5, 0.5)
	var key := "%s %s" % [mesh.mesh.resource_path, mesh.name]
	if _tones.has(key):
		return _tones[key]
	var image: Image = material.albedo_texture.get_image()
	if image.is_compressed():
		image.decompress()
	var sum := Vector3.ZERO
	var count := 0
	for uv in mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
		var c := image.get_pixel(int(uv.x * image.get_width()) % image.get_width(), int(uv.y * image.get_height()) % image.get_height())
		if c.r > 0.93 and c.g > 0.6 and c.g < 0.83 and c.b > 0.45 and c.b < 0.7:
			continue
		sum += Vector3(c.r, c.g, c.b)
		count += 1
	var out := Color(0.5, 0.5, 0.5)
	if count > 0:
		out = Color(sum.x / count, sum.y / count, sum.z / count)
	_tones[key] = out
	return out


## Pinta una pieza del color elegido ("original" es blanco y la deja como viene).
static func _dye(mesh: MeshInstance3D, color: Color) -> void:
	if color == Color.WHITE:
		return
	var material := mesh.get_active_material(0) as BaseMaterial3D
	if not material or not material.albedo_texture:
		return
	var tone := _tone(mesh)
	var dyed := ShaderMaterial.new()
	dyed.shader = DYE
	dyed.set_shader_parameter("albedo_tex", material.albedo_texture)
	dyed.set_shader_parameter("tint", Vector3(color.r, color.g, color.b))
	dyed.set_shader_parameter("reference", maxf(tone.r * 0.299 + tone.g * 0.587 + tone.b * 0.114, 0.08))
	dyed.set_shader_parameter("roughness", material.roughness)
	dyed.set_shader_parameter("metallic", material.metallic)
	mesh.material_override = dyed


## El color de la tela: el elegido o, si es "original", el que trae la capa puesta.
static func _cloth_color(look: Dictionary) -> Color:
	var chosen: Color = Hero.COLORS[look["color_capa"]]
	if chosen != Color.WHITE:
		return chosen
	var source: String = look["capa"] if look["capa"] != "ninguna" else "caballero"
	var scene: Node = load(DIR + FILES[source] + ".glb").instantiate()
	var tone := _tone(scene.find_child("%s_Cape" % PREFIX[source], true, false))
	scene.free()
	return tone


static func _graft(skeleton: Skeleton3D, source: String, mesh_name: String) -> MeshInstance3D:
	var scene: Node = load(DIR + FILES[source] + ".glb").instantiate()
	var found := scene.find_child(mesh_name, true, false) as MeshInstance3D
	var copy: MeshInstance3D = null
	if found:
		copy = found.duplicate()
		copy.visible = true
		if found.skin:
			skeleton.add_child(copy)
			copy.skeleton = NodePath("..")
		else:  # sombreros y capas cuelgan de un hueso
			var holder := BoneAttachment3D.new()
			holder.bone_name = (found.get_parent() as BoneAttachment3D).bone_name
			skeleton.add_child(holder)
			holder.add_child(copy)
	scene.free()
	return copy


static func _tint(model, mesh: MeshInstance3D, color: Color) -> void:
	if not mesh:
		return
	model.meshes.append(mesh)
	_dye(mesh, color)


## Cabeza del personaje, con su propio pelo teñido o quitado según el peinado.
static func _head(model, skeleton: Skeleton3D, look: Dictionary) -> void:
	var source: String = look["cabeza"]
	var style: String = look["pelo"]
	var tone: String = look["color_pelo"]
	var covered: bool = look["casco"] in ["gorro de piel", "sombrero de mago"] or (look["casco"] == "ninguno" and look["tocado"] == "capucha")
	var bald: bool = covered or style in ["calvo", "cresta", "rapado"]
	if source == "encapuchado" and not bald and style == "ninguno":
		var hooded := _graft(skeleton, source, "Rogue_Head_Hooded")
		_tint(model, hooded, Color.WHITE)
		_remember_face(model, hooded)
		return
	if source == "encapuchado":
		source = "picaro"
	var mesh := _graft(skeleton, source, "%s_Head" % PREFIX[source])
	if not mesh:
		return
	model.meshes.append(mesh)
	var natural: bool = style == "ninguno" and not covered
	_remember_face(model, mesh)
	# El aspecto de fábrica se queda como viene.
	if natural and tone == "original" and source != "barbaro":
		return
	var hair: Color = Hero.HAIR_COLORS.get(tone, NATURAL_HAIR[look["cabeza"]])
	var scalp := SKIN
	if style == "rapado":
		scalp = SKIN.lerp(hair, 0.55)
	elif not covered and not style in ["ninguno", "calvo", "cresta"]:
		scalp = hair
	_paint(mesh, hair, scalp, style, bald)
	_remember_face(model, mesh)
	# La barba de fábrica pintada de piel tapa la boca del bárbaro: se le dibuja una.
	if source == "barbaro":
		var lips := Body.material(Color(0.45, 0.2, 0.17))
		for x in [-0.07, 0.0, 0.07]:
			_stick(model, x, 0.14 + absf(x) * 0.25, Vector3(0.08, 0.035, 0.03), lips, x * 260.0)


## Reparte los triángulos en: como vienen, pelo, piel y cuero cabelludo.
static func _paint(mesh: MeshInstance3D, hair: Color, scalp: Color, style: String, flatten: bool) -> void:
	var arrays: Array = mesh.mesh.surface_get_arrays(0)
	var material := mesh.get_active_material(0)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var kinds := _classify(mesh, arrays, material)
	var groups := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	var skin_uv := Vector2.ZERO
	var best := INF
	for t in kinds.size():
		var kind: int = kinds[t]
		var group := 0
		match kind:
			AS_IS, SCALP_SKIN:
				# La piel de la mejilla sirve de muestra para repintar.
				var middle := (points[indices[t * 3]] + points[indices[t * 3 + 1]] + points[indices[t * 3 + 2]]) / 3.0
				var far := middle.distance_to(Vector3(0.28, HEAD_Y + 0.25, 0.4))
				if far < best:
					best = far
					skin_uv = uvs[indices[t * 3]]
				if kind == SCALP_SKIN and scalp != SKIN:
					group = 3
			BROW:
				group = 1
			BEARD:
				group = 2
			OWN_HAIR:
				group = 2 if style == "calvo" or (flatten and style != "rapado") else 1
			SCALP_HAIR:
				group = 3
		for j in 3:
			groups[group].append(indices[t * 3 + j])
	# Bajo un gorro o sin pelo, el volumen del peinado de fábrica se aplasta contra el cráneo.
	if flatten:
		var center := Vector3(0, HEAD_Y + 0.45, 0)
		var radius := Vector3(0.47, 0.54, 0.47)
		for t in kinds.size():
			if kinds[t] != OWN_HAIR:
				continue
			for j in 3:
				var i := indices[t * 3 + j]
				var far := ((points[i] - center) / radius).length()
				if far > 1.0:
					points[i] = center + (points[i] - center) / far
		arrays[Mesh.ARRAY_VERTEX] = points
	var flat_uvs := uvs.duplicate()
	flat_uvs.fill(skin_uv)
	var materials := [material, Body.material(hair), material, Body.material(scalp)]
	var painted := ArrayMesh.new()
	for g in 4:
		if groups[g].is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = groups[g]
		arrays[Mesh.ARRAY_TEX_UV] = flat_uvs if g == 2 else uvs
		painted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		painted.surface_set_material(painted.get_surface_count() - 1, materials[g])
	mesh.mesh = painted


## Guarda los triángulos de la cara para pegar las marcas justo sobre la piel.
static func _remember_face(model, mesh: MeshInstance3D) -> void:
	var triangles := PackedVector3Array()
	for s in mesh.mesh.get_surface_count():
		var arrays: Array = mesh.mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in arrays[Mesh.ARRAY_INDEX]:
			triangles.append(points[i] - Vector3(0, HEAD_Y, 0))
	model.set_meta("cara", triangles)


## Hasta dónde llega la cara por delante en ese punto (coordenadas del hueso de la cabeza).
static func _front(model, x: float, y: float) -> float:
	var triangles: PackedVector3Array = model.get_meta("cara", PackedVector3Array())
	var best := -INF
	for t in range(0, triangles.size(), 3):
		var hit = Geometry3D.ray_intersects_triangle(Vector3(x, y, 2.0), Vector3(0, 0, -1), triangles[t], triangles[t + 1], triangles[t + 2])
		if hit != null:
			best = maxf(best, hit.z)
	return best if best > -INF else 0.45


static func _stick(model, x: float, y: float, size: Vector3, mat: Material, roll := 0.0) -> void:
	Body.box(model.head, size, Vector3(x, y, _front(model, x, y) + 0.008), mat, Vector3(0, 0, roll))


static var _kinds := {}


## Qué es cada triángulo de una cabeza, por su color en la textura y el sitio donde está.
static func _classify(mesh: MeshInstance3D, arrays: Array, material: Material) -> PackedByteArray:
	var key := str(mesh.name).get_slice("_", 0)
	if _kinds.has(key):
		return _kinds[key]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var image: Image = (material as BaseMaterial3D).albedo_texture.get_image()
	if image.is_compressed():
		image.decompress()
	# Piezas sueltas de la malla (cráneo, orejas, cejas...), uniendo vértices en el mismo sitio.
	var parent := {}
	var keys: Array = []
	for p in points:
		var k := Vector3i((p * 1000.0).round())
		keys.append(k)
		parent[k] = k
	for t in range(0, indices.size(), 3):
		var root := _root(parent, keys[indices[t]])
		for j in [1, 2]:
			parent[_root(parent, keys[indices[t + j]])] = root
	var boxes := {}
	var counts := {}
	for t in range(0, indices.size(), 3):
		var root := _root(parent, keys[indices[t]])
		if not boxes.has(root):
			boxes[root] = AABB(points[indices[t]], Vector3.ZERO)
			counts[root] = 0
		counts[root] += 1
		for j in 3:
			boxes[root] = boxes[root].expand(points[indices[t + j]])
	var skull: Vector3i
	var most := 0
	for root in counts:
		if counts[root] > most:
			most = counts[root]
			skull = root
	var out := PackedByteArray()
	for t in range(0, indices.size(), 3):
		var root := _root(parent, keys[indices[t]])
		var kind := AS_IS
		if root == skull:
			var uv := (uvs[indices[t]] + uvs[indices[t + 1]] + uvs[indices[t + 2]]) / 3.0
			var color := image.get_pixel(int(uv.x * image.get_width()) % image.get_width(), int(uv.y * image.get_height()) % image.get_height())
			var skin: bool = color.r > 0.93 and color.g > 0.6 and color.g < 0.83 and color.b > 0.45 and color.b < 0.7
			var middle := (points[indices[t]] + points[indices[t + 1]] + points[indices[t + 2]]) / 3.0
			var y := middle.y - HEAD_Y
			var top: bool = y > 0.7 or (middle.z < -0.1 and y > 0.34)
			if not skin:
				# Lo que no es piel es pelo, salvo la barba (delante y abajo).
				kind = BEARD if key == "Barbarian" and y < 0.3 and middle.z > 0.0 else OWN_HAIR
			elif top:
				kind = SCALP_SKIN
		else:
			var box: AABB = boxes[root]
			var center := box.get_center()
			var y := center.y - HEAD_Y
			if y > 0.4 and y < 0.62 and center.z > 0.2 and absf(center.x) > 0.1:
				kind = BROW
		out.append(kind)
	_kinds[key] = out
	return out


static func _root(parent: Dictionary, k: Vector3i) -> Vector3i:
	while parent[k] != k:
		parent[k] = parent[parent[k]]
		k = parent[k]
	return k


## La capucha sale de la cabeza encapuchada: solo la tela, sin la cara.
static func _hood(model, skeleton: Skeleton3D, color: Color) -> void:
	var mesh := _graft(skeleton, "encapuchado", "Rogue_Head_Hooded")
	if not mesh:
		return
	var arrays: Array = mesh.mesh.surface_get_arrays(0)
	var material := mesh.get_active_material(0) as BaseMaterial3D
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var image := material.albedo_texture.get_image()
	if image.is_compressed():
		image.decompress()
	var cloth := PackedInt32Array()
	for t in range(0, indices.size(), 3):
		var uv := (uvs[indices[t]] + uvs[indices[t + 1]] + uvs[indices[t + 2]]) / 3.0
		var pixel := image.get_pixel(int(uv.x * image.get_width()) % image.get_width(), int(uv.y * image.get_height()) % image.get_height())
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var middle := (points[indices[t]] + points[indices[t + 1]] + points[indices[t + 2]]) / 3.0
		# Fuera la cara y el embozo que cruza la boca.
		if pixel.g > pixel.r * 1.4 and not (middle.z > 0.3 and middle.y - HEAD_Y < 0.34 and absf(middle.x) < 0.3):
			for j in 3:
				cloth.append(indices[t + j])
	arrays[Mesh.ARRAY_INDEX] = cloth
	# Un poco más holgada que el cráneo para que no lo atraviese.
	var grown: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var center := Vector3(0, HEAD_Y + 0.45, 0)
	for i in grown.size():
		grown[i] = center + (grown[i] - center) * 1.09
	arrays[Mesh.ARRAY_VERTEX] = grown
	var hood := ArrayMesh.new()
	hood.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var dyed := Body.material(color.darkened(0.15))
	dyed.cull_mode = BaseMaterial3D.CULL_DISABLED
	hood.surface_set_material(0, dyed)
	mesh.mesh = hood
	model.meshes.append(mesh)


static func _ball(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	node.scale = size
	parent.add_child(node)
	return node


static func _ring(parent: Node3D, inner: float, outer: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var ring := TorusMesh.new()
	ring.inner_radius = inner
	ring.outer_radius = outer
	var node := MeshInstance3D.new()
	node.mesh = ring
	node.material_override = mat
	node.position = pos
	parent.add_child(node)
	return node


static func _attachment(skeleton: Skeleton3D, bone: String) -> BoneAttachment3D:
	var holder := BoneAttachment3D.new()
	holder.bone_name = bone
	skeleton.add_child(holder)
	return holder


static func _gear(skeleton: Skeleton3D, look: Dictionary, details: Color) -> void:
	var chest := _attachment(skeleton, "chest")
	# "Original" es blanco (sin teñir): en las piezas propias se usa acero u oro.
	var plain: bool = look["color_detalles"] == "original"
	var steel := Color(0.52, 0.56, 0.62)
	var gold := Color(0.9, 0.68, 0.2)
	var metal := Body.material(steel if plain else details)
	metal.metallic = 0.65
	metal.roughness = 0.38
	var armor: Color = steel if look["color_armadura"] == "original" else Hero.COLORS[look["color_armadura"]]
	if look["hombreras"] != "ninguna":
		var fur: bool = look["hombreras"] == "de piel"
		var pad_mat := Body.material(Color(0.38, 0.24, 0.13) if fur else armor)
		for side in [-1.0, 1.0]:
			_ball(chest, Vector3(side * 0.45, 0.17, 0.0), Vector3(0.4, 0.28, 0.46), pad_mat)
			if look["hombreras"] == "de púas":
				for i in 2:
					Body.box(chest, Vector3(0.08, 0.22, 0.08),
						Vector3(side * (0.47 + i * 0.14), 0.33 - i * 0.04, 0.0), metal, Vector3(0, 0, side * (-22 - i * 22)))
			elif fur:
				for i in 3:
					_ball(chest, Vector3(side * (0.37 + i * 0.1), 0.08, 0.1), Vector3(0.16, 0.2, 0.2), pad_mat)
	if look["fajin"] != "ninguno":
		var belt_color: Color = Color(0.34, 0.19, 0.1)
		if look["fajin"] in ["rojo", "azul", "oro", "morado"]:
			belt_color = Hero.COLORS[look["fajin"]]
		var hips := _attachment(skeleton, "hips")
		var belt := _ring(hips, 0.36, 0.48, Vector3(0, 0.13, 0.035), Body.material(belt_color))
		belt.scale = Vector3(0.94, 1.1, 0.75)  # sin asomar por la capa
		Body.box(hips, Vector3(0.18, 0.17, 0.06), Vector3(0, 0.13, 0.41), metal)
	if look["emblema"] != "ninguno":
		var emblem := Body.material(gold if plain else details, 0.25)
		var spot := Node3D.new()
		chest.add_child(spot)
		spot.position = Vector3(0, -0.04, 0.4)
		match look["emblema"]:
			"sol":
				_ball(spot, Vector3.ZERO, Vector3(0.18, 0.18, 0.08), emblem)
				for i in 8:
					var angle := TAU * i / 8.0
					Body.box(spot, Vector3(0.04, 0.09, 0.04), Vector3(cos(angle) * 0.14, sin(angle) * 0.14, 0), emblem, Vector3(0, 0, rad_to_deg(angle) - 90.0))
			"runa":
				Body.box(spot, Vector3(0.05, 0.32, 0.06), Vector3.ZERO, emblem)
				Body.box(spot, Vector3(0.17, 0.05, 0.06), Vector3(0.06, 0.08, 0), emblem, Vector3(0, 0, -32))
				Body.box(spot, Vector3(0.17, 0.05, 0.06), Vector3(-0.06, -0.06, 0), emblem, Vector3(0, 0, -32))
			"cráneo":
				_ball(spot, Vector3(0, 0.03, 0), Vector3(0.22, 0.2, 0.1), emblem)
				Body.box(spot, Vector3(0.12, 0.08, 0.07), Vector3(0, -0.08, 0), emblem)
				for x in [-0.05, 0.05]:
					_ball(spot, Vector3(x, 0.03, 0.05), Vector3(0.055, 0.06, 0.03), Body.material(Color(0.08, 0.06, 0.05)))
			"estrella":
				_ball(spot, Vector3.ZERO, Vector3(0.13, 0.13, 0.06), emblem)
				for i in 5:
					var angle := TAU * i / 5.0 + PI / 2.0
					var tip := MeshInstance3D.new()
					var prism := PrismMesh.new()
					prism.size = Vector3(0.09, 0.11, 0.05)
					tip.mesh = prism
					tip.material_override = emblem
					tip.position = Vector3(cos(angle) * 0.1, sin(angle) * 0.1, 0)
					tip.rotation.z = angle - PI / 2.0
					spot.add_child(tip)
	if look["guantes"] != "ninguno":
		var glove_color: Color = {"cuero": Color(0.3, 0.17, 0.09), "metal": steel if plain else details, "piel": Color(0.55, 0.42, 0.28)}[look["guantes"]]
		for bone in ["hand.l", "hand.r"]:
			var hand := _attachment(skeleton, bone)
			var glove_mat := Body.material(glove_color)
			if look["guantes"] == "metal":
				glove_mat.metallic = 0.65
			_ball(hand, Vector3(0, 0.09, 0), Vector3(0.27, 0.27, 0.27), glove_mat)
			var cuff := _ring(hand, 0.08, 0.14, Vector3(0, -0.04, 0), glove_mat)
			cuff.scale = Vector3(1, 1.4, 1)
	if look["casco"] == "ninguno" and look["tocado"] in ["cuernos", "corona"]:
		var head := _attachment(skeleton, "head")
		if look["tocado"] == "cuernos":
			var bone_mat := Body.material(Color(0.82, 0.75, 0.58))
			for side in [-1.0, 1.0]:
				Body.box(head, Vector3(0.13, 0.32, 0.13), Vector3(side * 0.44, 0.9, 0.0), bone_mat, Vector3(0, 0, side * -45))
				Body.box(head, Vector3(0.09, 0.26, 0.09), Vector3(side * 0.56, 1.11, 0.0), bone_mat, Vector3(0, 0, side * -5))
		else:
			var crown := Body.material(gold if plain else details)
			crown.metallic = 0.5
			crown.roughness = 0.35
			_ring(head, 0.31, 0.4, Vector3(0, 1.0, -0.03), crown)
			for i in 5:
				var angle := TAU * i / 5.0
				Body.box(head, Vector3(0.08, 0.2, 0.08), Vector3(cos(angle) * 0.35, 1.11, sin(angle) * 0.35 - 0.03), crown)
	match look["espalda"]:
		"carcaj":
			var quiver := _attachment(skeleton, "spine")
			var leather := Body.material(Color(0.34, 0.17, 0.08))
			var tube := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.12
			cylinder.bottom_radius = 0.15
			cylinder.height = 0.72
			tube.mesh = cylinder
			tube.material_override = leather
			tube.position = Vector3(0.14, 0.18, -0.54)
			tube.rotation.z = -0.5
			quiver.add_child(tube)
			for i in 3:
				Body.box(quiver, Vector3(0.035, 0.28, 0.035), Vector3(0.32 + (i - 1) * 0.08, 0.6 - absf(i - 1) * 0.03, -0.54), metal, Vector3(0, 0, -28))
		"antorcha":
			var back_torch := _attachment(skeleton, "spine")
			Body.box(back_torch, Vector3(0.1, 0.66, 0.1), Vector3(-0.28, 0.24, -0.56), Body.material(Color(0.38, 0.2, 0.09)), Vector3(0, 0, 30))
			_ball(back_torch, Vector3(-0.48, 0.6, -0.56), Vector3(0.22, 0.34, 0.22), Body.material(Color(1.0, 0.35, 0.04), 2.5))
		"estandarte":
			var banner := _attachment(skeleton, "spine")
			Body.box(banner, Vector3(0.06, 1.9, 0.06), Vector3(0.44, 0.65, -0.56), metal)
			var cloth := Body.material(_cloth_color(look))
			Body.box(banner, Vector3(0.46, 0.66, 0.04), Vector3(0.7, 1.22, -0.56), cloth)
			var mark := Body.material(gold if plain else details)
			for face in [-1.0, 1.0]:
				Body.box(banner, Vector3(0.18, 0.18, 0.02), Vector3(0.7, 1.24, -0.56 + face * 0.03), mark, Vector3(0, 0, 45))


## Los añadidos de cada peinado (el pelo pegado al cráneo ya va pintado en la cabeza).
static func _hair(model, look: Dictionary) -> void:
	var head: Node3D = model.head
	var tone: String = look["color_pelo"]
	var mat := Body.material(Hero.HAIR_COLORS.get(tone, NATURAL_HAIR.get(look["cabeza"], NATURAL_HAIR["caballero"])), 0.0)
	var covered: bool = look["casco"] != "ninguno" or look["tocado"] == "capucha"
	var style: String = look["pelo"]
	# Con la cabeza cubierta solo asoma lo que cuelga por detrás.
	if not covered:
		match style:
			"cresta":
				for i in 8:
					var z := 0.34 - i * 0.12
					Body.box(head, Vector3(0.12, 0.26, 0.15), Vector3(0, 1.08 - z * z * 0.9, z), mat)
			"corto":
				_ball(head, Vector3(0, 0.96, 0.02), Vector3(0.8, 0.26, 0.82), mat)
			"puntas":
				for p in [Vector3(0, 1.1, 0.1), Vector3(0.27, 0.99, 0.18), Vector3(-0.27, 0.99, 0.18), Vector3(0.22, 1.01, -0.22), Vector3(-0.22, 1.01, -0.22), Vector3(0, 1.06, -0.18)]:
					Body.box(head, Vector3(0.15, 0.28, 0.15), p, mat, Vector3(p.z * 70.0, 0, -p.x * 100.0))
			"moño":
				_ball(head, Vector3(0, 1.1, -0.18), Vector3(0.4, 0.36, 0.4), mat)
			"dos coletas":
				for side in [-1.0, 1.0]:
					_ball(head, Vector3(side * 0.52, 0.66, -0.2), Vector3(0.24, 0.24, 0.24), mat)
					_ball(head, Vector3(side * 0.62, 0.36, -0.22), Vector3(0.24, 0.52, 0.24), mat)
	match style:
		"melena":
			_ball(head, Vector3(0, 0.46, -0.3), Vector3(1.08, 1.0, 0.56), mat)
		"coleta":
			_ball(head, Vector3(0, 0.66, -0.52), Vector3(0.3, 0.3, 0.3), mat)
			_ball(head, Vector3(0, 0.34, -0.6), Vector3(0.28, 0.64, 0.24), mat)
		"trenza":
			for i in 6:
				_ball(head, Vector3(0, 0.62 - i * 0.14, -0.53), Vector3(0.24 - i * 0.015, 0.2, 0.2), mat)
	match look["barba"]:
		"corta":
			_ball(head, Vector3(0, 0.06, 0.34), Vector3(0.62, 0.26, 0.3), mat)
		"larga":
			_ball(head, Vector3(0, 0.05, 0.34), Vector3(0.66, 0.3, 0.32), mat)
			_ball(head, Vector3(0, -0.18, 0.4), Vector3(0.44, 0.5, 0.24), mat)
		"bigote":
			for side in [-1.0, 1.0]:
				_stick(model, side * 0.09, 0.2, Vector3(0.18, 0.065, 0.06), mat, side * -18)
		"trenzada":
			_ball(head, Vector3(0, 0.05, 0.34), Vector3(0.66, 0.3, 0.32), mat)
			for i in 4:
				_ball(head, Vector3(0, -0.13 - i * 0.11, 0.43), Vector3(0.18, 0.17, 0.16), mat)
		"perilla":
			_ball(head, Vector3(0, -0.01, 0.43), Vector3(0.22, 0.17, 0.11), mat)


static func _face(model, look: Dictionary) -> void:
	var head: Node3D = model.head
	match look["marca"]:
		"tajo":
			var cut := Body.material(Color(0.65, 0.06, 0.07))
			for i in 7:
				_stick(model, 0.31 - i * 0.032, 0.18 + i * 0.062, Vector3(0.045, 0.085, 0.025), cut, 28)
		"pintura de guerra":
			var paint := Body.material(Color(0.55, 0.05, 0.06))
			for side in [-1.0, 1.0]:
				for i in 2:
					for j in 3:
						_stick(model, side * (0.21 + j * 0.06), 0.23 - i * 0.09 + j * 0.015, Vector3(0.075, 0.045, 0.025), paint, side * 14.0)
		"parche":
			var black := Body.material(Color(0.04, 0.035, 0.04))
			_ball(head, Vector3(-0.2, 0.36, _front(model, -0.2, 0.36)), Vector3(0.24, 0.22, 0.09), black)
			var strap := _ring(head, 0.47, 0.5, Vector3(0, 0.46, -0.01), black)
			strap.rotation_degrees.z = -14.0
	if EYE_COLORS.has(look["ojos"]):
		var glow := Body.material(EYE_COLORS[look["ojos"]], 1.6)
		for x in [-0.2, 0.2]:
			_ball(head, Vector3(x, 0.365, _front(model, x, 0.365)), Vector3(0.11, 0.13, 0.05), glow)
