extends Node3D

const Body = preload("res://src/actors/body.gd")

const SPAWNS := [
	Vector3(-10.0, 0.0, -10.0), Vector3(10.0, 0.0, -10.0),
	Vector3(10.0, 0.0, 10.0), Vector3(-10.0, 0.0, 10.0),
]
const FOUNTAIN_RECHARGE := 25.0

var fountain_t := 0.0
var fountain: MeshInstance3D
var fountain_light: OmniLight3D


func build() -> void:
	var floor_mat := Body.material(Color(0.19, 0.18, 0.18))
	var trim_mat := Body.material(Color(0.45, 0.31, 0.19))
	var dark_mat := Body.material(Color(0.11, 0.10, 0.10))
	var floor := StaticBody3D.new()
	floor.name = "Suelo"
	floor.collision_layer = 1
	floor.collision_mask = 0
	add_child(floor)
	var slab := BoxMesh.new()
	slab.size = Vector3(32.0, 0.5, 32.0)
	slab.material = floor_mat
	var slab_mesh := MeshInstance3D.new()
	slab_mesh.mesh = slab
	slab_mesh.position.y = -0.25
	floor.add_child(slab_mesh)
	var slab_shape := CollisionShape3D.new()
	var slab_collision := BoxShape3D.new()
	slab_collision.size = slab.size
	slab_shape.shape = slab_collision
	slab_shape.position.y = -0.25
	floor.add_child(slab_shape)

	for side in [-1.0, 1.0]:
		_wall(Vector3(0, 1.6, side * 16.0), Vector3(32.0, 3.2, 0.7), dark_mat)
		_wall(Vector3(side * 16.0, 1.6, 0), Vector3(0.7, 3.2, 32.0), dark_mat)
		Body.box(self, Vector3(31.5, 0.16, 0.9), Vector3(0, 3.23, side * 16.0), trim_mat)
		Body.box(self, Vector3(0.9, 0.16, 31.5), Vector3(side * 16.0, 3.23, 0), trim_mat)

	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var at := Vector3(x * 5.2, 0.0, z * 5.2)
			_pillar(at, trim_mat, dark_mat)
	for at in [Vector3(-12.0, 0, 0), Vector3(12.0, 0, 0), Vector3(0, 0, -12.0), Vector3(0, 0, 12.0)]:
		_torch(at, trim_mat)

	var dais := CylinderMesh.new()
	dais.top_radius = 2.7
	dais.bottom_radius = 3.0
	dais.height = 0.28
	dais.material = trim_mat
	var platform := MeshInstance3D.new()
	platform.mesh = dais
	platform.position.y = 0.14
	add_child(platform)
	var basin := CylinderMesh.new()
	basin.top_radius = 1.7
	basin.bottom_radius = 1.9
	basin.height = 0.46
	basin.material = dark_mat
	var basin_mesh := MeshInstance3D.new()
	basin_mesh.mesh = basin
	basin_mesh.position.y = 0.47
	add_child(basin_mesh)
	var water := CylinderMesh.new()
	water.top_radius = 1.38
	water.bottom_radius = 1.38
	water.height = 0.06
	water.material = Body.material(Color(0.17, 0.7, 0.74), 0.6)
	fountain = MeshInstance3D.new()
	fountain.mesh = water
	fountain.position.y = 0.72
	add_child(fountain)
	fountain_light = OmniLight3D.new()
	fountain_light.light_color = Color(0.22, 0.78, 0.9)
	fountain_light.light_energy = 1.3
	fountain_light.omni_range = 8.0
	fountain_light.position = Vector3(0, 1.8, 0)
	add_child(fountain_light)


func _wall(at: Vector3, size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = at
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	Body.box(body, size, Vector3.ZERO, material)
	add_child(body)


func _pillar(at: Vector3, stone: Material, trim: Material) -> void:
	var body := StaticBody3D.new()
	body.position = at
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var collision := CylinderShape3D.new()
	collision.radius = 1.0
	collision.height = 2.8
	shape.shape = collision
	shape.position.y = 1.4
	body.add_child(shape)
	var column := CylinderMesh.new()
	column.top_radius = 0.72
	column.bottom_radius = 1.0
	column.height = 2.8
	column.material = stone
	var mesh := MeshInstance3D.new()
	mesh.mesh = column
	mesh.position.y = 1.4
	body.add_child(mesh)
	for y in [0.25, 2.55]:
		var band := CylinderMesh.new()
		band.top_radius = 1.08
		band.bottom_radius = 1.08
		band.height = 0.18
		band.material = trim
		var trim_mesh := MeshInstance3D.new()
		trim_mesh.mesh = band
		trim_mesh.position.y = y
		body.add_child(trim_mesh)
	add_child(body)


func _torch(at: Vector3, stone: Material) -> void:
	Body.box(self, Vector3(0.42, 0.32, 0.42), at + Vector3(0, 0.16, 0), stone)
	Body.box(self, Vector3(0.16, 1.1, 0.16), at + Vector3(0, 0.85, 0), stone)
	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.38
	bowl.bottom_radius = 0.25
	bowl.height = 0.25
	bowl.material = Body.material(Color(0.67, 0.28, 0.1))
	var bowl_mesh := MeshInstance3D.new()
	bowl_mesh.mesh = bowl
	bowl_mesh.position = at + Vector3(0, 1.55, 0)
	add_child(bowl_mesh)
	var flame := MeshInstance3D.new()
	var fire := SphereMesh.new()
	fire.radius = 0.22
	fire.height = 0.52
	fire.material = Body.material(Color(1.0, 0.37, 0.08), 2.2)
	flame.mesh = fire
	flame.position = at + Vector3(0, 1.93, 0)
	add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.38, 0.12)
	light.light_energy = 1.7
	light.omni_range = 8.0
	light.position = at + Vector3(0, 2.1, 0)
	add_child(light)
