## Sello de brasa: objetivo inmóvil que mantiene el escudo del comandante.
extends "res://src/actors/enemy.gd"

var ember: MeshInstance3D
var ember_t := 0.0


func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	super(enemy_data, enemy_tactics, campaign)
	max_hp = 60.0 * (1.0 + 0.1 * campaign)
	hp = max_hp
	base_speed = 0.0
	brain_off = true
	sturdy = true
	display_name = "Sello de brasa"


func dress() -> void:
	super()
	if model:
		model.visible = false
	for label in find_children("*", "Label3D", true, false):
		label.queue_free()
	var base := MeshInstance3D.new()
	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.72
	bowl.bottom_radius = 0.48
	bowl.height = 0.48
	base.mesh = bowl
	base.material_override = Body.material(Color(0.25, 0.22, 0.2))
	base.position.y = 0.42
	add_child(base)
	var rim := MeshInstance3D.new()
	var rim_mesh := TorusMesh.new()
	rim_mesh.inner_radius = 0.56
	rim_mesh.outer_radius = 0.72
	rim.mesh = rim_mesh
	rim.material_override = Body.material(Color(0.78, 0.25, 0.08), 1.2)
	rim.position.y = 0.66
	add_child(rim)
	ember = MeshInstance3D.new()
	var flame := SphereMesh.new()
	flame.radius = 0.38
	flame.height = 0.8
	ember.mesh = flame
	ember.material_override = Body.material(Color(1.0, 0.34, 0.07), 2.0)
	ember.position.y = 1.2
	add_child(ember)
	var label := Label3D.new()
	label.text = "SELLO DE BRASA"
	label.font_size = 30
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1.0, 0.62, 0.24)
	label.position.y = 2.05
	add_child(label)


func think(_delta: float) -> void:
	brain_off = true
	wish = Vector3.ZERO
	blocking = false
	if state != "muerto":
		state = "libre"


func stun(_time: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	var anchored := global_position
	super(delta)
	if state != "muerto":
		global_position = anchored
		velocity = Vector3.ZERO
		knock = Vector3.ZERO


func _process(delta: float) -> void:
	ember_t += delta
	if ember:
		ember.position.y = 1.2 + sin(ember_t * 3.0) * 0.13
