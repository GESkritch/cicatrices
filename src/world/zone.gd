## Una marca en el suelo que estalla al cabo de un momento. En el PC del invitado solo se ve.
extends Node3D

const Body = preload("res://src/actors/body.gd")
const SwingFx = preload("res://src/world/swing_fx.gd")

var radius := 2.0
var delay := 1.0
var hostile := true  # rojo: te daña a ti. Azul: es tuya
var apply: Callable  # se llama al estallar (solo en el anfitrión)
var t := 0.0
var fill: MeshInstance3D


func _ready() -> void:
	var color := Color(1.0, 0.22, 0.04) if hostile else Color(0.3, 0.65, 1.0)
	_disc(radius, Color(color, 0.18), 0.09)
	fill = _disc(radius, Color(color, 0.45), 0.11)
	fill.scale = Vector3(0.05, 1.0, 0.05)


func _disc(r: float, color: Color, height: float) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = 0.03
	var mat := Body.material(color, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position.y = height
	add_child(node)
	return node


func _physics_process(delta: float) -> void:
	t += delta
	var k := clampf(t / maxf(delay, 0.01), 0.05, 1.0)
	fill.scale = Vector3(k, 1.0, k)
	if t < delay:
		return
	SwingFx.ring(get_parent(), position, radius)
	if apply.is_valid():
		apply.call()
	queue_free()
