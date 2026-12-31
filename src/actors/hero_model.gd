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


## `inner` es el modelo del caballero ya instanciado; se le cambian las piezas.
static func dress(model, inner: Node3D, skeleton: Skeleton3D, hero: Dictionary) -> void:
	var look := Hero.clean(hero)
	var armor: Color = Hero.COLORS[look["color_armadura"]]
	var boots: Color = Hero.COLORS[look["color_botas"]]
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
		_tint(model, _graft(skeleton, HATS[look["casco"]][0], HATS[look["casco"]][1]), armor)
	if look["capa"] != "ninguna":
		var cape_source: String = look["capa"]
		_tint(model, _graft(skeleton, cape_source, "%s_Cape" % PREFIX[cape_source]), Hero.COLORS[look["color_capa"]])
	_hair(model, look)
	inner.scale *= BUILDS[look["talla"]]


static func shield(look: Dictionary) -> Node3D:
	var choice: String = look.get("escudo", "redondo")
	if choice == "ninguno":
		return null
	if choice == "redondo":
		return load(DIR + "shield_round.gltf").instantiate()
	var source: Node = load(DIR + "Knight.glb").instantiate()
	var found: Node3D = source.find_child(SHIELDS[choice], true, false)
	var copy: Node3D = found.duplicate()
	copy.visible = true
	source.free()
	return copy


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
		else:
			_ball(head, Vector3(0, 0.86, -0.08), Vector3(1.2, 0.62, 1.16), mat)
			if style == "puntas":
				for p in [Vector3(0, 1.22, 0), Vector3(0.3, 1.12, 0.15), Vector3(-0.3, 1.12, 0.15), Vector3(0.2, 1.12, -0.3), Vector3(-0.2, 1.12, -0.3)]:
					Body.box(head, Vector3(0.17, 0.3, 0.17), p, mat, Vector3(p.z * 60.0, 0, -p.x * 90.0))
			elif style == "moño":
				_ball(head, Vector3(0, 1.24, -0.2), Vector3(0.42, 0.42, 0.42), mat)
	if style == "melena":
		_ball(head, Vector3(0, 0.4, -0.36), Vector3(1.16, 1.0, 0.6), mat)
	elif style == "coleta":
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
