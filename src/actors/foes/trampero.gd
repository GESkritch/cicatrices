## Trampero: siembra cepos que frenan y revientan entre él y tú. Mira dónde pisas.
extends "res://src/actors/enemy.gd"

const RELEASE := 0.45


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist < 14.0 and world.clear_line(self, t):
		start_special("cepos")
	elif dist < 3.0:
		_decide(to, dist, delta)
	else:
		keep_distance(to, dist, 6.0, 10.0)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	if t and not special_done and state_t >= RELEASE:
		special_done = true
		var at: Vector3 = t.global_position
		var side: Vector3 = (at - global_position).cross(Vector3.UP).normalized()
		for spot in [at, at + side * 3.0, at - side * 3.0]:
			world.patch(spot, 1.5, 4.0, 5.0 * damage_mult / 0.55, "lento", 1)
			world.zone(spot, 1.5, 1.4 * Levels.warning(stage), 19.0 * damage_mult / 0.55, false, net_id)
		world.sound("aviso")
	if state_t >= RELEASE + 0.6:
		end_special(rng.randf_range(3.5, 5.0))
	return Vector3.ZERO


func _special_animation() -> void:
	model.play("Throw", 1.0)
	model.overlay(flash_t > 0.0, state_t < RELEASE, false, _overlay_extra())
