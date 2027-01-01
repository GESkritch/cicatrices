## Dibuja los lujos de un jugador: aura, mascota y título. La estela va en swing_fx.gd.
extends Node3D

const Luxury = preload("res://src/core/luxury.gd")
const Body = preload("res://src/actors/body.gd")

var pet: Node3D
var _t := 0.0


func setup(worn: Dictionary, titled_height: float) -> void:
	var aura = Luxury.color(worn, "aura")
	if aura != null:
		_aura(aura)
	var tint = Luxury.color(worn, "mascota")
	if tint != null:
		_pet(worn["mascota"], tint)
	var title: String = worn.get("titulo", "")
	if Luxury.ITEMS.has(title):
		var label := Label3D.new()
		label.text = Luxury.ITEMS[title][1]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 30
		label.outline_size = 10
		label.pixel_size = 0.008
		label.modulate = Luxury.ITEMS[title][3]
		label.position.y = titled_height
		add_child(label)


func _aura(color: Color) -> void:
	var p := CPUParticles3D.new()
	p.amount = 20
	p.lifetime = 1.1
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.75
	p.emission_ring_inner_radius = 0.55
	p.emission_ring_height = 0.1
	p.direction = Vector3.UP
	p.spread = 6.0
	p.gravity = Vector3(0, 0.8, 0)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.0
	p.scale_amount_min = 0.4
	var bit := BoxMesh.new()
	bit.size = Vector3.ONE * 0.08
	bit.material = Body.material(color, 2.0)
	p.mesh = bit
	p.position.y = 0.15
	add_child(p)


func _pet(id: String, color: Color) -> void:
	pet = Node3D.new()
	add_child(pet)
	var glow := Body.material(color, 2.5)
	var dark := Body.material(Color(0.05, 0.03, 0.06))
	match "mascota_cuervo" if "cuervo" in id else ("mascota_calavera" if "calavera" in id else id):
		"mascota_cuervo":
			var black := Body.material(color)
			Body.box(pet, Vector3(0.18, 0.16, 0.34), Vector3.ZERO, black)
			Body.box(pet, Vector3(0.66, 0.03, 0.18), Vector3(0, 0.05, 0), black)
			for x in [-0.05, 0.05]:
				Body.box(pet, Vector3(0.03, 0.03, 0.02), Vector3(x, 0.04, -0.18), Body.material(Color(1.0, 0.3, 0.1), 3.0))
		"mascota_calavera":
			var bone := Body.material(color, 0.4)
			var skull := SphereMesh.new()
			skull.radius = 0.19
			skull.height = 0.34
			skull.material = bone
			var head := MeshInstance3D.new()
			head.mesh = skull
			pet.add_child(head)
			Body.box(pet, Vector3(0.18, 0.09, 0.2), Vector3(0, -0.17, -0.03), bone)
			pet.rotation.y = -0.9  # de tres cuartos: se le ven las cuencas
			for x in [-0.08, 0.08]:
				Body.box(pet, Vector3(0.08, 0.08, 0.02), Vector3(x, 0.01, -0.185), dark)
		_:
			var ball := SphereMesh.new()
			ball.radius = 0.16 if id in ["mascota_chispa", "mascota_luciernaga"] else 0.22
			ball.height = ball.radius * 2.0
			ball.material = glow
			var core := MeshInstance3D.new()
			core.mesh = ball
			pet.add_child(core)
			var tail := CPUParticles3D.new()
			tail.amount = 14
			tail.lifetime = 0.6
			tail.local_coords = false
			tail.gravity = Vector3(0, -0.4 if id == "mascota_chispa" else 0.5, 0)
			tail.initial_velocity_min = 0.0
			tail.initial_velocity_max = 0.2
			var bit := BoxMesh.new()
			bit.size = Vector3.ONE * (0.05 if id == "mascota_chispa" else 0.09)
			bit.material = glow
			tail.mesh = bit
			pet.add_child(tail)


func _process(delta: float) -> void:
	if not pet:
		return
	_t += delta
	pet.position = Vector3(sin(_t * 1.1) * 0.25 + 1.0, 2.0 + sin(_t * 2.3) * 0.15, 0.5)
