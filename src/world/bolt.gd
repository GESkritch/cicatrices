## Saeta: vuela recta hasta dar en un contrario o en una pared. La usan jugador y ballesteros.
extends Node3D

const Body = preload("res://src/actors/body.gd")
const SPEED := 24.0

var owner_fighter
var damage := 20.0
var direction := Vector3.FORWARD
var travelled := 0.0
var hostile := false  # disparada por un enemigo: roja y más lenta, se puede esquivar


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	var mat := Body.material(Color(1.0, 0.3, 0.15) if hostile else Color(0.4, 0.9, 1.0), 2.5)
	Body.box(self, Vector3(0.1, 0.1, 1.1), Vector3.ZERO, mat)
	Body.box(self, Vector3(0.28, 0.28, 0.28), Vector3(0, 0, -0.55), mat)
	rotation.y = atan2(-direction.x, -direction.z)


func _physics_process(delta: float) -> void:
	var from := global_position
	var speed := SPEED * (0.65 if hostile else 1.0)
	var to := from + direction * speed * delta
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	global_position = to
	travelled += speed * delta
	for f in (owner_fighter.world.fighters if is_instance_valid(owner_fighter) else []):
		if f.team == owner_fighter.team or not f.is_alive():
			continue
		var gap: Vector3 = f.global_position - Geometry3D.get_closest_point_to_segment(f.global_position,
			Vector3(from.x, 0, from.z), Vector3(to.x, 0, to.z))
		gap.y = 0
		if gap.length() < (0.6 if hostile else 0.8):
			var result: String = f.take_hit(owner_fighter, damage, {"arma": "habilidad", "empuje": 3.0 if hostile else 4.0})
			if result == "esquivado" and hostile:
				continue
			if not hostile:
				if result != "esquivado":
					f.stun(0.5)
				owner_fighter.no_fury = true
			owner_fighter.hit_landed.emit(owner_fighter, f, result, damage)
			if not hostile:
				owner_fighter.no_fury = false
			queue_free()
			return
	if not wall.is_empty() or travelled > 18.0:
		queue_free()
