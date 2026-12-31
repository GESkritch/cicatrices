## Proyectiles rectos de armas y habilidades.
extends Node3D

const Body = preload("res://src/actors/body.gd")
const SwingFx = preload("res://src/world/swing_fx.gd")

const SPEED := 24.0

var owner_fighter
var damage := 20.0
var direction := Vector3.FORWARD
var travelled := 0.0
var hostile := false
var kind := "saeta"
var from_weapon := false  # disparo del arma (no de una habilidad)
var weapon_id := ""
var strong := false  # salió de un golpe fuerte o cargado
var hit_fighters := {}


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	if from_weapon and is_instance_valid(owner_fighter):
		weapon_id = owner_fighter.weapon_id
		strong = not owner_fighter.move.is_empty()
	var color := Color(1.0, 0.3, 0.15) if hostile else Color(0.4, 0.9, 1.0)
	match kind:
		"flecha":
			color = Color(1.0, 0.25, 0.16) if hostile else Color(0.45, 0.82, 1.0)
			var mat := Body.material(color, 1.5)
			Body.box(self, Vector3(0.035, 0.035, 1.0), Vector3.ZERO, mat)
			var arrowhead := _cone(0.08, 0.22)
			var point := MeshInstance3D.new()
			point.mesh = arrowhead
			point.material_override = mat
			point.position.z = -0.55
			point.rotation_degrees.x = -90
			add_child(point)
			Body.box(self, Vector3(0.16, 0.025, 0.22), Vector3(-0.11, 0, 0.42), mat, Vector3(0, 0, -25))
			Body.box(self, Vector3(0.16, 0.025, 0.22), Vector3(0.11, 0, 0.42), mat, Vector3(0, 0, 25))
		"brasa":
			color = Color(1.0, 0.2, 0.035)
			_sphere(0.2, color, 2.6)
			_particles(color, 18, 0.65, 1.4)
		"jabalina":
			color = Color(1.0, 0.3, 0.14) if hostile else Color(0.65, 0.83, 0.72)
			var mat := Body.material(color, 1.2)
			Body.box(self, Vector3(0.09, 0.09, 1.45), Vector3.ZERO, mat)
			Body.box(self, Vector3(0.2, 0.12, 0.26), Vector3(0, 0, -0.8), mat)
			var spearhead := _cone(0.12, 0.38)
			var point := MeshInstance3D.new()
			point.mesh = spearhead
			point.material_override = mat
			point.position.z = -0.95
			point.rotation_degrees.x = -90
			add_child(point)
		"sol":
			color = Color(1.0, 0.72, 0.12)
			_sphere(0.42, color, 3.5)
			_particles(Color(1.0, 0.86, 0.3), 20, 0.75, 1.8)
		"red":
			color = Color(0.83, 0.86, 0.88)
			_net()
			_particles(color, 10, 0.7, 0.55)
		"roca":
			color = Color(0.43, 0.45, 0.48)
			_sphere(0.3, color, 0.4)
		_:
			var mat := Body.material(color, 2.5)
			Body.box(self, Vector3(0.1, 0.1, 1.1), Vector3.ZERO, mat)
			Body.box(self, Vector3(0.28, 0.28, 0.28), Vector3(0, 0, -0.55), mat)
	rotation.y = atan2(-direction.x, -direction.z)


func _cone(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	return mesh


func _sphere(radius: float, color: Color, glow: float) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Body.material(color, glow)
	add_child(node)


func _net() -> void:
	var mat := Body.material(Color(0.86, 0.89, 0.92), 0.35)
	for i in 4:
		var angle := TAU * float(i) / 4.0
		Body.box(self, Vector3(0.035, 0.035, 0.95), Vector3.ZERO, mat, Vector3(0, rad_to_deg(angle), 0))
	for i in 3:
		var angle := TAU * float(i) / 3.0
		Body.box(self, Vector3(0.025, 0.025, 0.78), Vector3.ZERO, mat, Vector3(0, rad_to_deg(angle), 0.45))


func _particles(color: Color, count: int, life: float, velocity: float) -> void:
	var particles := CPUParticles3D.new()
	particles.amount = count
	particles.lifetime = life
	particles.emitting = true
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 180.0
	particles.initial_velocity_min = velocity * 0.35
	particles.initial_velocity_max = velocity
	particles.gravity = Vector3.ZERO
	particles.color = color
	var particle_mesh := SphereMesh.new()
	particle_mesh.radius = 0.055
	particle_mesh.height = 0.11
	particle_mesh.material = Body.material(color, 1.2)
	particles.mesh = particle_mesh
	add_child(particles)


## Sin dueño (en el PC del invitado) solo vuela y se ve: no hiere a nadie.
func _physics_process(delta: float) -> void:
	var live: bool = is_instance_valid(owner_fighter) and is_instance_valid(owner_fighter.world)
	var from := global_position
	var speed := _speed()
	var to := from + direction.normalized() * speed * delta
	var wall := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, to, 1))
	var actual_to: Vector3 = wall["position"] if not wall.is_empty() else to
	global_position = actual_to
	travelled += from.distance_to(actual_to)
	for f in (owner_fighter.world.fighters if live else []):
		if not is_instance_valid(f) or f.team == owner_fighter.team or not f.is_alive():
			continue
		if hit_fighters.has(f):
			continue
		var closest := Geometry3D.get_closest_point_to_segment(f.global_position,
			Vector3(from.x, 0, from.z), Vector3(actual_to.x, 0, actual_to.z))
		var gap: Vector3 = f.global_position - closest
		gap.y = 0
		if gap.length() >= (0.6 if hostile else 0.8):
			continue
		hit_fighters[f] = true
		if kind in ["brasa", "sol", "roca"]:
			if _direct_explosive_hit(f):
				_explode(f)
				queue_free()
				return
			continue
		if not _direct_hit(f):
			continue
		if kind != "jabalina":
			queue_free()
			return
	if not wall.is_empty():
		if kind in ["brasa", "sol", "roca"]:
			_explode()
		queue_free()
		return
	if travelled >= _range():
		queue_free()


func _speed() -> float:
	match kind:
		"flecha":
			return 32.0 * (0.75 if hostile else 1.0)
		"brasa":
			return 21.0
		"jabalina":
			return 28.0
		"sol":
			return 18.0
		"red":
			return 14.0
		"roca":
			return 16.0
		_:
			return SPEED * (0.65 if hostile else 1.0)


func _range() -> float:
	match kind:
		"flecha":
			return 26.0
		"jabalina":
			return 20.0
		_:
			return 18.0


func _opts(push: float) -> Dictionary:
	var out := {"arma": weapon_id if from_weapon else "habilidad", "empuje": push}
	if strong:
		out["fuerte"] = true
	return out


func _direct_hit(f) -> bool:
	var opts := _opts(3.0 if hostile else 4.0)
	var result: String = _take_red_hit(f, opts) if kind == "red" else f.take_hit(owner_fighter, damage, opts)
	if result != "esquivado":
		match kind:
			"saeta", "flecha", "jabalina":
				if not hostile and not from_weapon:
					f.stun(0.5)
			"red":
				f.slow_t = maxf(f.slow_t, 3.0)
	_emit_hit(f, result)
	if hostile and result == "esquivado":
		return false
	return true


func _take_red_hit(f, opts: Dictionary) -> String:
	var state: String = f.state
	var state_t: float = f.state_t
	var stun_time: float = f.stun_time
	var move: Dictionary = f.move.duplicate()
	var queued_heavy: bool = f.queued_heavy
	var combo_step: int = f.combo_step
	var blocking: bool = f.blocking
	var collision_mask: int = f.collision_mask
	var result: String = f.take_hit(owner_fighter, damage, opts)
	if state != "aturdido" and f.state == "aturdido":
		f.state = state
		f.state_t = state_t
		f.stun_time = stun_time
		f.move = move
		f.queued_heavy = queued_heavy
		f.combo_step = combo_step
		f.blocking = blocking
		f.collision_mask = collision_mask
	return result


func _direct_explosive_hit(f) -> bool:
	var result: String = f.take_hit(owner_fighter, damage, _opts(5.0))
	if result != "esquivado":
		if kind == "brasa":
			f.burn(damage * 0.15, 3.0, owner_fighter)
		elif kind == "roca":
			f.stun(0.8)
	_emit_hit(f, result)
	return not hostile or result != "esquivado"


func _emit_hit(f, result: String) -> void:
	var has_no_fury := false
	for property in owner_fighter.get_property_list():
		if property.name == "no_fury":
			has_no_fury = true
			break
	var muted: bool = has_no_fury and not hostile and not from_weapon  # las habilidades no llenan Furia
	if muted:
		owner_fighter.no_fury = true
	if owner_fighter.has_signal("hit_landed"):
		owner_fighter.hit_landed.emit(owner_fighter, f, result, damage)
	if muted:
		owner_fighter.no_fury = false


func _explode(excluded = null) -> void:
	var radius := 2.2
	match kind:
		"sol":
			radius = 3.0
		"roca":
			radius = 2.4
	SwingFx.ring(get_parent(), global_position, radius)
	if not is_instance_valid(owner_fighter):
		return
	for f in owner_fighter.world.fighters:
		if f == excluded or not is_instance_valid(f) or f.team == owner_fighter.team or not f.is_alive():
			continue
		var gap: Vector3 = f.global_position - global_position
		gap.y = 0
		if gap.length() > radius:
			continue
		var result: String = f.take_hit(owner_fighter, damage, _opts(5.0))
		_emit_hit(f, result)
		if result == "esquivado":
			continue
		if kind == "brasa":
			f.burn(damage * 0.15, 3.0, owner_fighter)
		elif kind == "roca":
			f.stun(0.8)
