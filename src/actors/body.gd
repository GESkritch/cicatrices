## Construye el muñeco 3D de un personaje a partir de sus partes (figuras simples).
extends RefCounted

const BUILDS := {
	"enjuto": {"ancho": 0.75, "alto": 1.05},
	"fornido": {"ancho": 1.0, "alto": 1.0},
	"mole": {"ancho": 1.45, "alto": 1.15},
}


static func material(color: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


static func box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


## look: {"cuerpo", "color" (Color), "cicatrices" (Array), "comandante" (bool), "capitan" (bool)}
static func build(look: Dictionary) -> Node3D:
	var root := Node3D.new()
	var b: Dictionary = BUILDS.get(look.get("cuerpo", "fornido"), BUILDS["fornido"])
	var w: float = b["ancho"]
	var color: Color = look.get("color", Color(0.3, 0.5, 0.9))
	var cloth := material(color)
	var skin := material(Color(0.82, 0.64, 0.5))
	var dark := material(Color(0.12, 0.11, 0.13))

	box(root, Vector3(0.22 * w, 0.75, 0.24), Vector3(-0.17 * w, 0.38, 0), dark)
	box(root, Vector3(0.22 * w, 0.75, 0.24), Vector3(0.17 * w, 0.38, 0), dark)
	box(root, Vector3(0.68 * w, 0.72, 0.4 * w), Vector3(0, 1.1, 0), cloth)
	box(root, Vector3(0.18, 0.66, 0.2), Vector3(-0.46 * w, 1.1, 0), skin)
	sphere(root, 0.24, Vector3(0, 1.68, 0), skin)
	var eyes := material(Color(1.0, 0.85, 0.3), 1.2)
	sphere(root, 0.045, Vector3(-0.09, 1.71, -0.215), eyes)
	sphere(root, 0.045, Vector3(0.09, 1.71, -0.215), eyes)

	if look.get("capitan", false):
		box(root, Vector3(0.9 * w, 0.14, 0.46 * w), Vector3(0, 1.45, 0), dark)
		box(root, Vector3(0.08, 0.22, 0.36), Vector3(0, 1.98, 0), material(color.lightened(0.4)))
	if look.get("comandante", false):
		var gold := material(Color(0.95, 0.75, 0.2), 0.3)
		for x in [-0.14, 0.0, 0.14]:
			box(root, Vector3(0.07, 0.22, 0.07), Vector3(x, 1.95, 0), gold)
		box(root, Vector3(0.66 * w, 1.1, 0.06), Vector3(0, 0.95, 0.28 * w), material(color.darkened(0.45)))

	# Cicatrices: una marca distinta según el arma que la hizo.
	var scar := material(Color(0.75, 0.05, 0.08), 0.5)
	var scars: Array = look.get("cicatrices", [])
	for s in scars:
		match str(s):
			"espada":
				box(root, Vector3(0.05, 0.34, 0.02), Vector3(0.1, 1.7, -0.235), scar, Vector3(0, 0, 35))
			"martillo":
				box(root, Vector3(0.3, 0.14, 0.3), Vector3(-0.1, 1.9, 0), material(Color(0.85, 0.85, 0.8)))
				box(root, Vector3(0.2, 0.04, 0.02), Vector3(-0.08, 1.8, -0.23), scar)
			"lanza":
				sphere(root, 0.075, Vector3(-0.09, 1.71, -0.225), dark)
				box(root, Vector3(0.5, 0.05, 0.02), Vector3(0, 1.77, -0.23), dark, Vector3(0, 0, -15))
		box(root, Vector3(0.5 * w, 0.06, 0.02), Vector3(0, 1.0 + 0.12 * scars.find(s), -0.21 * w), scar, Vector3(0, 0, 25))

	root.scale = Vector3.ONE * float(b["alto"])
	return root


static func build_weapon(id: String) -> Node3D:
	var root := Node3D.new()
	var steel := material(Color(0.8, 0.83, 0.88))
	var wood := material(Color(0.42, 0.28, 0.16))
	match id:
		"martillo":
			box(root, Vector3(0.09, 0.09, 1.3), Vector3(0, 0, -0.55), wood)
			box(root, Vector3(0.55, 0.36, 0.36), Vector3(0, 0, -1.25), material(Color(0.35, 0.36, 0.4)))
		"lanza":
			box(root, Vector3(0.07, 0.07, 2.4), Vector3(0, 0, -0.9), wood)
			box(root, Vector3(0.16, 0.06, 0.45), Vector3(0, 0, -2.3), steel)
		_:
			box(root, Vector3(0.09, 0.09, 0.3), Vector3(0, 0, -0.05), wood)
			box(root, Vector3(0.36, 0.08, 0.08), Vector3(0, 0, -0.22), steel)
			box(root, Vector3(0.1, 0.04, 1.15), Vector3(0, 0, -0.82), steel)
	return root
