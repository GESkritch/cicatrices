## Charco elemental que daña a los rivales mientras permanezcan encima.
extends Node3D

const Body = preload("res://src/actors/body.gd")

var radius := 2.0
var seconds := 4.0
var dps := 8.0
var effect := "fuego"
var team := 1
var world
var source

var elapsed := 0.0
var tick_elapsed := 0.0
var _color := Color.ORANGE
var _disk_material: StandardMaterial3D
var _particles: CPUParticles3D


func _ready() -> void:
	_color = _effect_color()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.035
	_disk_material = Body.material(Color(_color, 0.28), 0.5)
	_disk_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var disk := MeshInstance3D.new()
	disk.mesh = mesh
	disk.material_override = _disk_material
	disk.position.y = 0.06
	add_child(disk)
	_particles = CPUParticles3D.new()
	_particles.amount = 28
	_particles.lifetime = 1.1
	_particles.emitting = true
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_particles.emission_sphere_radius = radius * 0.7
	_particles.direction = Vector3(0, 1, 0)
	_particles.spread = 28.0
	_particles.initial_velocity_min = 0.25
	_particles.initial_velocity_max = 1.2
	_particles.gravity = Vector3(0, 0.5, 0)
	_particles.color = Color(_color, 0.5)
	var bubble := SphereMesh.new()
	bubble.radius = 0.06
	bubble.height = 0.12
	bubble.material = Body.material(_color, 1.1)
	_particles.mesh = bubble
	add_child(_particles)


func _effect_color() -> Color:
	match effect:
		"veneno":
			return Color(0.35, 0.9, 0.25)
		"lento":
			return Color(0.45, 0.85, 1.0)
		_:
			return Color(1.0, 0.38, 0.06)


func _physics_process(delta: float) -> void:
	elapsed += delta
	if elapsed >= seconds:
		queue_free()
		return
	var fade := clampf(seconds - elapsed, 0.0, 1.0)
	_disk_material.albedo_color = Color(_color, 0.28 * fade)
	_particles.color = Color(_color, 0.5 * fade)
	if world.client:
		return
	tick_elapsed += delta
	while tick_elapsed >= 0.5 and elapsed < seconds:
		tick_elapsed -= 0.5
		_apply_tick()


func _apply_tick() -> void:
	for f in world.fighters:
		if not is_instance_valid(f) or f.team == team or not f.is_alive():
			continue
		if f.state == "esquiva" or f.untouchable():
			continue
		var gap: Vector3 = f.global_position - global_position
		gap.y = 0
		if gap.length() <= radius:
			f.seep(effect, dps, 0.8, source)
