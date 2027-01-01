## Color para las habilidades y la esquiva. Solo decora; se ve igual en todos los PC.
extends RefCounted

const SwingFx = preload("res://src/world/swing_fx.gd")

const ABILITY := {
	"onda": Color(1.0, 0.72, 0.25), "remate": Color(1.0, 0.15, 0.2), "embate": Color(0.65, 0.45, 1.0), "saeta": Color(0.4, 0.95, 1.0),
	"manto": Color(0.95, 0.75, 0.4), "gancho": Color(0.75, 0.8, 0.9), "filo_fuego": Color(1.0, 0.45, 0.1), "torbellino": Color(0.3, 0.9, 1.0),
	"grito": Color(1.0, 0.35, 0.1), "llamarada": Color(1.0, 0.4, 0.05), "sombra": Color(0.6, 0.2, 0.95), "escarcha": Color(0.55, 0.85, 1.0),
	"meteoro": Color(1.0, 0.3, 0.05), "filo_hielo": Color(0.5, 0.85, 1.0), "cuervos": Color(0.45, 0.3, 0.75), "salto": Color(1.0, 0.55, 0.15),
	"filo_rayo": Color(0.95, 0.9, 0.35), "rayo": Color(0.65, 0.75, 1.0), "filo_veneno": Color(0.45, 0.95, 0.25), "sed": Color(0.9, 0.08, 0.25),
	"juicio": Color(1.0, 0.8, 0.3), "frasco": Color(0.35, 1.0, 0.45),
}
const SPIN_NAME := "giro_fx"


static func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	return m


## Al usar una habilidad: un aro a los pies y chispas de su color que suben.
static func cast(fighter, id: String) -> void:
	var color: Color = ABILITY.get(id, Color.WHITE)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.9
	ring.outer_radius = 1.05
	var material := _mat(Color(color, 0.85))
	var node := MeshInstance3D.new()
	node.mesh = ring
	node.material_override = material
	node.position = Vector3(0, 0.15, 0)
	node.scale = Vector3.ONE * 0.4
	fighter.add_child(node)
	var tween := node.create_tween().set_parallel()
	tween.tween_property(node, "scale", Vector3.ONE * 2.1, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.5)
	tween.chain().tween_callback(node.queue_free)
	var motes := CPUParticles3D.new()
	motes.one_shot = true
	motes.amount = 24
	motes.lifetime = 0.7
	motes.explosiveness = 0.8
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 0.7
	motes.direction = Vector3.UP
	motes.spread = 15.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 1.0
	motes.initial_velocity_max = 3.0
	var flake := BoxMesh.new()
	flake.size = Vector3.ONE * 0.08
	flake.material = _mat(color)
	motes.mesh = flake
	motes.position = Vector3(0, 0.6, 0)
	motes.emitting = true
	fighter.add_child(motes)
	motes.finished.connect(motes.queue_free)


## Las cuchillas de luz que dan vueltas mientras dura el Torbellino. `on` las pone o las quita.
static func whirl(fighter, on: bool, delta := 0.0) -> void:
	var node: Node3D = fighter.get_node_or_null(SPIN_NAME)
	if not on:
		if node:
			node.queue_free()
			node.name = "adios"
		return
	if not node:
		node = Node3D.new()
		node.name = SPIN_NAME
		var color: Color = ABILITY["torbellino"]
		for i in 3:
			var blade := MeshInstance3D.new()
			blade.mesh = SwingFx._arc(1.5 - i * 0.2, 3.1 - i * 0.45, PI * 0.9, 1.0)
			var material := _mat(Color(color.lerp(Color.WHITE, i * 0.3), 0.75))
			material.vertex_color_use_as_albedo = true
			blade.material_override = material
			blade.rotation.y = TAU * i / 3.0
			blade.position.y = 0.6 + i * 0.45
			node.add_child(blade)
		fighter.add_child(node)
	node.rotation.y += delta * 17.0


## Siluetas que quedan atrás al rodar.
static func afterimage(fighter) -> void:
	var world: Node = fighter.get_parent()
	var body := CapsuleMesh.new()
	body.radius = 0.38
	body.height = 1.5
	var material := _mat(Color(0.35, 0.75, 1.0, 0.38))
	var node := MeshInstance3D.new()
	node.mesh = body
	node.material_override = material
	world.add_child(node)
	node.global_position = fighter.global_position + Vector3(0, 0.85, 0)
	var tween := node.create_tween().set_parallel()
	tween.tween_property(material, "albedo_color:a", 0.0, 0.3)
	tween.tween_property(node, "scale", Vector3(0.6, 0.85, 0.6), 0.3)
	tween.chain().tween_callback(node.queue_free)
