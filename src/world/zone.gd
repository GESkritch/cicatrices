## Una marca en el suelo que estalla al cabo de un momento. En el PC del invitado solo se ve.
extends Node3D

const Body = preload("res://src/actors/body.gd")
const SwingFx = preload("res://src/world/swing_fx.gd")

var radius := 2.0
var delay := 1.0
var hostile := true  # rojo: te daña a ti. Azul: es tuya
var effect := ""
var apply: Callable  # se llama al estallar (solo en el anfitrión)
var t := 0.0
var fill: MeshInstance3D


func _ready() -> void:
	var color := _effect_color()
	_disc(radius, Color(color, 0.18), 0.09)
	fill = _disc(radius, Color(color, 0.45), 0.12)
	fill.scale = Vector3(0.05, 1.0, 0.05)


func _effect_color() -> Color:
	match effect:
		"lento":
			return Color(0.45, 0.85, 1.0)
		"veneno":
			return Color(0.35, 0.9, 0.25)
		"fuego":
			return Color(1.0, 0.38, 0.06)
		"rayo":
			return Color(0.78, 0.62, 1.0)
		_:
			return Color(1.0, 0.22, 0.04) if hostile else Color(0.3, 0.65, 1.0)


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
	_burst_visual()
	if apply.is_valid():
		apply.call()
	queue_free()


func _burst_visual() -> void:
	if effect == "":
		SwingFx.ring(get_parent(), position, radius)
		return
	var color := _effect_color()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = radius * 0.86
	ring_mesh.outer_radius = radius
	var ring_mat := Body.material(color, 1.0)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.material_override = ring_mat
	ring.position = Vector3(position.x, 0.25, position.z)
	ring.scale = Vector3(0.15, 0.3, 0.15)
	get_parent().add_child(ring)
	var tween := ring.create_tween()
	tween.tween_property(ring, "scale", Vector3(1.0, 0.3, 1.0), 0.35)
	tween.parallel().tween_property(ring_mat, "albedo_color:a", 0.0, 0.55)
	tween.tween_callback(ring.queue_free)
	match effect:
		"rayo":
			_light_column(color)
		"lento":
			_ice_shards(color)
		"fuego":
			_particles(color, 32, 1.1, 2.8, Vector3(0, 1, 0))
		"veneno":
			_particles(color, 24, 1.25, 1.0, Vector3(0, 1, 0))


func _light_column(color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.22
	mesh.bottom_radius = 0.22
	mesh.height = 4.5
	var mat := Body.material(Color(color, 0.4), 0.9)  # visible sin encandilar
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var column := MeshInstance3D.new()
	column.mesh = mesh
	column.material_override = mat
	column.position = Vector3(position.x, 2.25, position.z)
	get_parent().add_child(column)
	var tween := column.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.6)
	tween.tween_callback(column.queue_free)


func _ice_shards(color: Color) -> void:
	for i in 7:
		var shard := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.12, 0.55, 0.12)
		shard.mesh = mesh
		var mat := Body.material(color, 1.3)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shard.material_override = mat
		var angle := TAU * float(i) / 7.0
		shard.position = position + Vector3(cos(angle) * 0.3, 0.2, sin(angle) * 0.3)
		shard.rotation.z = -0.45
		get_parent().add_child(shard)
		var tween := shard.create_tween()
		tween.tween_property(shard, "position", shard.position + Vector3(cos(angle), 1.4, sin(angle)), 0.65)
		tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.65)
		tween.tween_callback(shard.queue_free)


func _particles(color: Color, count: int, life: float, speed: float, going: Vector3) -> void:
	var particles := CPUParticles3D.new()
	particles.amount = count
	particles.lifetime = life
	particles.one_shot = true
	particles.emitting = true
	particles.direction = going
	particles.spread = 32.0
	particles.initial_velocity_min = speed * 0.5
	particles.initial_velocity_max = speed
	particles.gravity = Vector3(0, 1.4 if effect == "fuego" else 0.3, 0)
	particles.color = Color(color, 0.8)
	if effect == "veneno":
		var bubble := SphereMesh.new()
		bubble.radius = 0.07
		bubble.height = 0.14
		bubble.material = Body.material(color, 0.7)
		particles.mesh = bubble
	else:
		var flame := BoxMesh.new()
		flame.size = Vector3(0.08, 0.16, 0.08)
		flame.material = Body.material(color, 2.0)
		particles.mesh = flame
	particles.position = Vector3(position.x, 0.25, position.z)
	get_parent().add_child(particles)
	get_tree().create_timer(life + 0.1).timeout.connect(particles.queue_free)
