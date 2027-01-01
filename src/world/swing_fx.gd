## Estela visible de cada golpe, distinta por arma. Solo decora; no decide daño.
extends RefCounted

## El color propio de cada arma; con un elemento encima, manda el del elemento.
const Luxury = preload("res://src/core/luxury.gd")
const WEAPON := {"espada": Color(0.35, 0.75, 1.0), "martillo": Color(1.0, 0.7, 0.2), "lanza": Color(0.4, 1.0, 0.8),
	"dagas": Color(0.75, 0.45, 1.0), "mandoble": Color(1.0, 0.45, 0.35), "hacha": Color(1.0, 0.55, 0.15),
	"guadana": Color(0.85, 0.2, 0.55), "mayal": Color(0.95, 0.85, 0.3), "estoque": Color(0.7, 0.95, 1.0),
	"guanteletes": Color(1.0, 0.35, 0.2), "alabarda": Color(0.45, 0.9, 0.45), "sable": Color(1.0, 0.5, 0.75),
	"ballesta": Color(0.6, 0.8, 1.0), "baculo": Color(1.0, 0.4, 0.9)}
const ELEMENT := {"fuego": Color(1.0, 0.4, 0.08), "hielo": Color(0.55, 0.85, 1.0), "rayo": Color(1.0, 0.92, 0.35), "veneno": Color(0.45, 0.95, 0.25)}


static func spawn(parent: Node, fighter, finisher: bool) -> void:
	var reach: float = fighter.weapon["alcance"]
	var arc := deg_to_rad(float(fighter.weapon["arco"]) + (40.0 if finisher else 0.0))
	var mine: bool = fighter.team == 0
	var color: Color = WEAPON.get(fighter.weapon_id, Color(0.35, 0.75, 1.0)) if mine else Color(1.0, 0.3, 0.15)
	if mine and "worn" in fighter and Luxury.color(fighter.worn, "estela") != null:
		color = Luxury.color(fighter.worn, "estela")
	if mine and ELEMENT.has(str(fighter.element)):
		color = ELEMENT[str(fighter.element)]
	var height := 1.2
	var mesh: ArrayMesh
	var side := 1.0 if fighter.combo_step % 2 == 0 else -1.0
	match fighter.weapon_id:
		"lanza":  # línea de estocada
			mesh = _thrust(reach)
		"martillo":  # arco ancho pegado al suelo
			mesh = _arc(reach * 0.35, reach, arc, side)
			color = color.lerp(Color(1.0, 0.7, 0.2), 0.3)
			height = 0.25
		_:
			mesh = _arc(reach * 0.55, reach, arc, side)
			if finisher:
				color = color.lerp(Color(1.0, 0.92, 0.55), 0.7)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = color
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = fighter.global_position + Vector3(0, height, 0)
	node.rotation.y = fighter.rotation.y
	if fighter.weapon_id == "espada" and not finisher:
		node.rotation.z = side * 0.22  # tajos inclinados
	parent.add_child(node)
	var tween := node.create_tween()
	tween.set_parallel()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tween.tween_property(node, "scale", Vector3.ONE * 1.12, 0.24)
	tween.chain().tween_callback(node.queue_free)


## Onda expansiva: un anillo que crece hasta el radio del golpe.
static func ring(parent: Node, at: Vector3, radius: float) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius * 0.86
	mesh.outer_radius = radius
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.6, 0.15, 0.9)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = Vector3(at.x, 0.25, at.z)
	node.scale = Vector3(0.15, 0.3, 0.15)
	parent.add_child(node)
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3(1.0, 0.3, 1.0), 0.25)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tween.tween_callback(node.queue_free)


## Trozo de anillo delante del personaje (-Z), más brillante hacia donde termina el golpe.
static func _arc(inner: float, outer: float, angle: float, side: float) -> ArrayMesh:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var steps := 18
	for i in steps + 1:
		var k := float(i) / steps
		var a := lerpf(-angle, angle, k) * 0.5 * side
		var dir := Vector3(sin(a), 0, -cos(a))
		points.append(dir * inner)
		colors.append(Color(1, 1, 1, 0.0))
		points.append(dir * outer)
		colors.append(Color(1, 1, 1, 0.1 + 0.75 * k))
	return _strip(points, colors)


static func _thrust(reach: float) -> ArrayMesh:
	var points := PackedVector3Array([Vector3(0, 0, -0.6), Vector3(0, 0, -0.6),
		Vector3(-0.28, 0, -reach * 0.8), Vector3(0.28, 0, -reach * 0.8),
		Vector3(0, 0, -reach - 0.3), Vector3(0, 0, -reach - 0.3)])
	var clear := Color(1, 1, 1, 0.0)
	var bright := Color(1, 1, 1, 0.9)
	return _strip(points, PackedColorArray([clear, clear, bright, bright, bright, bright]))


static func _strip(points: PackedVector3Array, colors: PackedColorArray) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	return mesh
