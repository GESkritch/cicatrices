## Jabalí: embiste en línea recta. Si se estrella contra una pared, queda aturdido.
extends "res://src/actors/enemy.gd"

const WARN := 0.75
const SPEED := 16.0
const RUN := 0.65  # segundos de carrera (unos 10 m)

var course := Vector3.FORWARD


func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	super(enemy_data, enemy_tactics.merged({"bloqueo": 0.0, "esquiva": 0.0}, true), campaign)
	informer = false
	flee_decided = true


func turn_speed() -> float:
	return 4.5


func warn_time() -> float:
	return WARN * Levels.warning(stage)


## Lanzado, solo un golpe fuerte lo detiene.
func _unflinching(amount: float) -> bool:
	return (special != "" and state_t >= warn_time()) or super(amount)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	if state != "libre":
		return
	if special_cd <= 0.0 and dist > 3.5 and dist < 11.0 and world.clear_line(self, t):
		start_special("embiste")
	else:
		_decide(to, dist, delta)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	var warn := warn_time()
	if state_t < warn:
		if t and state_t < warn * 0.65:
			face(t.global_position - global_position)
		course = forward()
		return Vector3.ZERO
	if state_t < warn + RUN:
		if state_t > warn + 0.05 and _hit_wall():
			end_special(rng.randf_range(3.5, 5.0))
			world.shockwave(global_position + course * 0.8, 1.6)
			super.stun(2.0)
			return Vector3.ZERO
		if not special_done:  # hiere una sola vez por carga
			special_done = smite(global_position + course * 0.7, 1.1, 24.0 * damage_mult / 0.55, 14.0, false)
		return course * SPEED
	if state_t >= warn + RUN + 0.55:
		end_special(rng.randf_range(3.5, 5.5))
	return Vector3.ZERO


## Una pared o un mueble de frente (chocar con alguien no cuenta).
func _hit_wall() -> bool:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if not hit.get_collider() is CharacterBody3D and hit.get_normal().dot(course) < -0.5:
			return true
	return false


func _special_animation() -> void:
	var warn := warn_time()
	if model.has_method("special_pose"):
		model.set("special_warn", warn)
		model.special_pose(special, state_t)
	model.overlay(flash_t > 0.0, state_t < warn, false, _overlay_extra())
	if state_t < warn:
		show_mark("franja", 10.0)
