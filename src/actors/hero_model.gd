## Monta el personaje del jugador mezclando piezas: todos los modelos comparten esqueleto.
extends RefCounted

const Body = preload("res://src/actors/body.gd")
const Hero = preload("res://src/core/hero.gd")
const DIR := "res://assets/kaykit/personajes/"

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
			if source == "encapuchado" and suffix == "Head":
				name = "Rogue_Head_Hooded"
			_tint(model, _graft(skeleton, source, name), part[2])
	if HATS.has(look["casco"]):
		_tint(model, _graft(skeleton, HATS[look["casco"]][0], HATS[look["casco"]][1]), details)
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
		var mat = mesh.get_active_material(0)
		if mat is BaseMaterial3D:
			var tinted: BaseMaterial3D = mat.duplicate()
			tinted.albedo_color = color.lerp(Color.WHITE, 0.15)
			mesh.material_override = tinted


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
	if color == Color.WHITE:
		return
	var mat = mesh.get_active_material(0)
	if mat is BaseMaterial3D:
		var tinted: BaseMaterial3D = mat.duplicate()
		tinted.albedo_color = color.lerp(Color.WHITE, 0.15)
		mesh.material_override = tinted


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


static func _attachment(skeleton: Skeleton3D, bone: String) -> BoneAttachment3D:
	var holder := BoneAttachment3D.new()
	holder.bone_name = bone
	skeleton.add_child(holder)
	return holder


static func _gear(skeleton: Skeleton3D, look: Dictionary, details: Color) -> void:
	var chest := _attachment(skeleton, "chest")
	var trim := Body.material(details)
	var metal := Body.material(details)
	metal.metallic = 0.65
	metal.roughness = 0.38
	match look["hombreras"]:
		"redondas", "de púas", "de piel":
			var pad_color: Color = Hero.COLORS[look["color_armadura"]] if look["hombreras"] != "de piel" else Color(0.38, 0.24, 0.13)
			var pad_mat := Body.material(pad_color)
			for side in [-1.0, 1.0]:
				_ball(chest, Vector3(side * 0.47, 0.3, 0.0), Vector3(0.58, 0.38, 0.52), pad_mat)
				if look["hombreras"] == "de púas":
					for i in 2:
						Body.box(chest, Vector3(0.11, 0.38, 0.11),
							Vector3(side * (0.42 + i * 0.16), 0.62, -0.02), metal, Vector3(0, 0, side * -18))
				elif look["hombreras"] == "de piel":
					for i in 3:
						_ball(chest, Vector3(side * (0.35 + i * 0.12), 0.12, 0.08), Vector3(0.18, 0.25, 0.2), pad_mat)
	if look["fajin"] != "ninguno":
		var belt_color: Color = Color(0.34, 0.19, 0.1)
		if look["fajin"] in ["rojo", "azul", "oro", "morado"]:
			belt_color = Hero.COLORS[look["fajin"]]
		var hips := _attachment(skeleton, "hips")
		Body.box(hips, Vector3(0.92, 0.16, 0.53), Vector3(0, 0.14, 0), Body.material(belt_color))
		Body.box(hips, Vector3(0.18, 0.2, 0.08), Vector3(0, 0.14, 0.3), metal)
	if look["emblema"] != "ninguno":
		var emblem := Body.material(details, 0.25)
		match look["emblema"]:
			"sol":
				_ball(chest, Vector3(0, 0.48, 0.36), Vector3(0.3, 0.3, 0.1), emblem)
				for i in 8:
					var angle := TAU * i / 8.0
					Body.box(chest, Vector3(0.07, 0.2, 0.07), Vector3(cos(angle) * 0.23, 0.48 + sin(angle) * 0.23, 0.36), emblem, Vector3(0, 0, -angle))
			"runa":
				Body.box(chest, Vector3(0.08, 0.38, 0.08), Vector3(0, 0.48, 0.35), emblem)
				Body.box(chest, Vector3(0.27, 0.08, 0.08), Vector3(0, 0.55, 0.35), emblem, Vector3(0, 0, -32))
				Body.box(chest, Vector3(0.25, 0.08, 0.08), Vector3(0, 0.38, 0.35), emblem, Vector3(0, 0, 32))
			"cráneo":
				_ball(chest, Vector3(0, 0.5, 0.36), Vector3(0.28, 0.28, 0.12), emblem)
				for x in [-0.08, 0.08]:
					_ball(chest, Vector3(x, 0.52, 0.47), Vector3(0.06, 0.07, 0.04), Body.material(Color(0.08, 0.06, 0.05)))
			"estrella":
				Body.box(chest, Vector3(0.1, 0.42, 0.08), Vector3(0, 0.48, 0.35), emblem)
				Body.box(chest, Vector3(0.4, 0.1, 0.08), Vector3(0, 0.48, 0.35), emblem)
	if look["guantes"] != "ninguno":
		var glove_color: Color = {"cuero": Color(0.3, 0.17, 0.09), "metal": details, "piel": Color(0.48, 0.35, 0.22)}[look["guantes"]]
		for bone in ["hand.l", "hand.r"]:
			var hand := _attachment(skeleton, bone)
			var glove_mat := Body.material(glove_color)
			if look["guantes"] == "metal":
				glove_mat.metallic = 0.65
			_ball(hand, Vector3(0, 0, 0.04), Vector3(0.38, 0.3, 0.42), glove_mat)
	if look["tocado"] != "ninguno" and look["casco"] == "ninguno":
		var head := _attachment(skeleton, "head")
		match look["tocado"]:
			"cuernos":
				for side in [-1.0, 1.0]:
					Body.box(head, Vector3(0.13, 0.34, 0.13), Vector3(side * 0.34, 1.08, -0.02), Body.material(Color(0.82, 0.75, 0.58)), Vector3(0, 0, side * -28))
					Body.box(head, Vector3(0.1, 0.27, 0.1), Vector3(side * 0.48, 1.3, -0.02), Body.material(Color(0.82, 0.75, 0.58)), Vector3(0, 0, side * 22))
			"corona":
				var ring_node := MeshInstance3D.new()
				var ring := TorusMesh.new()
				ring.inner_radius = 0.3
				ring.outer_radius = 0.39
				ring_node.mesh = ring
				ring_node.material_override = metal
				ring_node.position.y = 1.0
				head.add_child(ring_node)
				for i in 5:
					var angle := TAU * i / 5.0
					Body.box(head, Vector3(0.08, 0.22, 0.08), Vector3(cos(angle) * 0.34, 1.14, sin(angle) * 0.34), metal)
			"capucha":
				_ball(head, Vector3(0, 0.52, -0.22), Vector3(1.24, 1.35, 0.92), Body.material(Color(0.16, 0.14, 0.17)))
	if look["espalda"] != "ninguno":
		match look["espalda"]:
			"carcaj":
				var quiver := _attachment(skeleton, "spine")
				var leather := Body.material(Color(0.34, 0.17, 0.08))
				var tube := MeshInstance3D.new()
				var cylinder := CylinderMesh.new()
				cylinder.top_radius = 0.12
				cylinder.bottom_radius = 0.17
				cylinder.height = 0.92
				tube.mesh = cylinder
				tube.material_override = leather
				tube.position = Vector3(0.3, 0.35, -0.38)
				tube.rotation.z = -0.28
				quiver.add_child(tube)
				for i in 3:
					Body.box(quiver, Vector3(0.035, 0.52, 0.035), Vector3(0.3 + (i - 1) * 0.1, 0.98, -0.38), metal, Vector3(0, 0, -12))
			"antorcha":
				var back_torch := _attachment(skeleton, "spine")
				Body.box(back_torch, Vector3(0.12, 0.72, 0.12), Vector3(-0.3, 0.48, -0.43), Body.material(Color(0.38, 0.2, 0.09)), Vector3(0, 0, -12))
				_ball(back_torch, Vector3(-0.38, 0.88, -0.43), Vector3(0.24, 0.38, 0.22), Body.material(Color(1.0, 0.35, 0.04), 2.5))
			"estandarte":
				var banner := _attachment(skeleton, "spine")
				Body.box(banner, Vector3(0.07, 1.45, 0.07), Vector3(0, 0.48, -0.45), metal)
				var cloth := Body.material(Hero.COLORS[look["color_capa"]])
				Body.box(banner, Vector3(0.78, 0.9, 0.06), Vector3(0.38, 0.68, -0.45), cloth)
				Body.box(banner, Vector3(0.38, 0.2, 0.08), Vector3(0.38, 0.68, -0.38), Body.material(details))


static func _hair(model, look: Dictionary) -> void:
	var head: Node3D = model.head
	var mat := Body.material(Hero.HAIR_COLORS[look["color_pelo"]], 0.9)
	var helmet: bool = look["casco"] != "ninguno"
	var style: String = look["pelo"]
	# Con casco solo asoma lo que cuelga por detrás.
	if style != "ninguno" and not helmet:
		if style == "cresta":
			for i in 6:
				var z := 0.4 - i * 0.16
				Body.box(head, Vector3(0.14, 0.3, 0.17), Vector3(0, 1.12 - z * z * 0.6, z), mat)
		elif style == "rapado":
			_ball(head, Vector3(0, 0.82, -0.07), Vector3(1.05, 0.46, 1.02), mat)
		else:
			var cap_size := Vector3(1.2, 0.62, 1.16) if style != "corto" else Vector3(1.08, 0.46, 1.05)
			_ball(head, Vector3(0, 0.86, -0.08), cap_size, mat)
			if style == "puntas":
				for p in [Vector3(0, 1.22, 0), Vector3(0.3, 1.12, 0.15), Vector3(-0.3, 1.12, 0.15), Vector3(0.2, 1.12, -0.3), Vector3(-0.2, 1.12, -0.3)]:
					Body.box(head, Vector3(0.17, 0.3, 0.17), p, mat, Vector3(p.z * 60.0, 0, -p.x * 90.0))
			elif style == "moño":
				_ball(head, Vector3(0, 1.24, -0.2), Vector3(0.42, 0.42, 0.42), mat)
			elif style == "trenza":
				for i in 5:
					_ball(head, Vector3(0, 0.47 - i * 0.15, -0.45), Vector3(0.2, 0.23, 0.2), mat)
			elif style == "dos coletas":
				for side in [-1.0, 1.0]:
					_ball(head, Vector3(side * 0.42, 0.66, -0.16), Vector3(0.3, 0.3, 0.3), mat)
					_ball(head, Vector3(side * 0.5, 0.36, -0.3), Vector3(0.24, 0.48, 0.24), mat)
	if style == "melena":
		_ball(head, Vector3(0, 0.4, -0.36), Vector3(1.16, 1.0, 0.6), mat)
	elif style in ["coleta", "trenza"]:
		_ball(head, Vector3(0, 0.7, -0.64), Vector3(0.34, 0.34, 0.34), mat)
		_ball(head, Vector3(0, 0.36, -0.7), Vector3(0.26, 0.62, 0.26), mat)
	match look["barba"]:
		"corta":
			_ball(head, Vector3(0, 0.1, 0.36), Vector3(0.66, 0.34, 0.34), mat)
		"larga":
			_ball(head, Vector3(0, 0.08, 0.36), Vector3(0.7, 0.4, 0.36), mat)
			_ball(head, Vector3(0, -0.16, 0.42), Vector3(0.42, 0.56, 0.26), mat)
		"bigote":
			Body.box(head, Vector3(0.36, 0.08, 0.08), Vector3(0, 0.27, 0.52), mat)
		"trenzada":
			_ball(head, Vector3(0, 0.08, 0.36), Vector3(0.7, 0.4, 0.34), mat)
			for i in 4:
				_ball(head, Vector3(0, -0.18 - i * 0.12, 0.4), Vector3(0.2, 0.2, 0.18), mat)
		"perilla":
			_ball(head, Vector3(0, 0.08, 0.39), Vector3(0.36, 0.33, 0.3), mat)


static func _face(model, look: Dictionary) -> void:
	var head: Node3D = model.head
	if look["marca"] != "ninguna":
		match look["marca"]:
			"tajo":
				Body.box(head, Vector3(0.07, 0.72, 0.04), Vector3(0.16, 0.45, 0.56), Body.material(Color(0.65, 0.06, 0.07)), Vector3(0, 0, 35))
			"pintura de guerra":
				var paint := Body.material(Color(0.08, 0.04, 0.05))
				for side in [-1.0, 1.0]:
					Body.box(head, Vector3(0.08, 0.48, 0.04), Vector3(side * 0.32, 0.45, 0.57), paint, Vector3(0, 0, side * -24))
					Body.box(head, Vector3(0.22, 0.06, 0.04), Vector3(side * 0.3, 0.3, 0.57), paint, Vector3(0, 0, side * 18))
			"parche":
				_ball(head, Vector3(-0.2, 0.48, 0.54), Vector3(0.3, 0.27, 0.08), Body.material(Color(0.04, 0.035, 0.04)))
				Body.box(head, Vector3(0.88, 0.055, 0.035), Vector3(0, 0.64, 0.53), Body.material(Color(0.04, 0.035, 0.04)), Vector3(0, 0, -12))
	if EYE_COLORS.has(look["ojos"]):
		var glow := Body.material(EYE_COLORS[look["ojos"]], 3.0)
		for x in [-0.17, 0.17]:
			_ball(head, Vector3(x, 0.46, 0.59), Vector3(0.11, 0.065, 0.045), glow)
