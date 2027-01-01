## Artillero: tres bombas en fila hacia donde corres. Cambia de dirección.
extends "res://src/actors/enemy.gd"

const RELEASE := 0.5
const FUSE := 1.0


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist < 16.0 and world.may_shoot(self) and world.clear_line(self, t):
		start_special("salva")
	elif dist < 3.0:
		_decide(to, dist, delta)
	else:
		keep_distance(to, dist, 8.0, 12.0)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	if t and not special_done:
		face(t.global_position - global_position)
		if state_t >= RELEASE:
			special_done = true
			var going: Vector3 = t.motion
			going.y = 0
			var way: Vector3 = going.normalized() if going.length() > 1.0 else forward()
			for i in 3:
				world.zone(t.global_position + way * 3.4 * i, 2.1, (FUSE + i * 0.35) * Levels.warning(stage),
					20.0 * damage_mult / 0.55, true, net_id, "fuego")
			world.sound("tajo")
	if state_t >= RELEASE + 0.8:
		end_special(rng.randf_range(3.2, 4.4))
	return Vector3.ZERO


func _special_animation() -> void:
	model.play("Throw", 1.0)
	model.overlay(flash_t > 0.0, state_t < RELEASE, false, _overlay_extra())
