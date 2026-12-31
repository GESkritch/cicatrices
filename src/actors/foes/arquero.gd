## Arquero negro: te sigue con una línea roja, la fija un instante y suelta una flecha rapidísima.
extends "res://src/actors/enemy.gd"

const AIM := 0.9  # siguiéndote
const LOCK := 0.35  # línea fija: ahora o nunca
const LINE := 14.0
const AIMING := Color(1.0, 0.12, 0.08)
const LOCKED := Color(1.0, 0.85, 0.3)

var beam_t := 0.0


func aim_time() -> float:
	return AIM * Levels.warning(stage)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	if state != "libre":
		return
	if special_cd <= 0.0 and dist > 2.5 and dist < 18.0 and world.may_shoot(self) and world.clear_line(self, t):
		beam_t = 0.0
		start_special("apunte")
	elif dist < 2.5:
		_react(t, dist)
		_decide(to, dist, delta)
	else:
		keep_distance(to, dist, 9.0, 14.0)


func _special(delta: float) -> Vector3:
	var t = target_fighter()
	var aim := aim_time()
	if t and state_t < aim:
		face(t.global_position - global_position)
	if state_t < aim + LOCK:
		beam_t -= delta
		if beam_t <= 0.0:
			beam_t = 0.07
			var from := global_position + Vector3(0, 1.2, 0) + forward() * 0.4
			var length := LINE
			if t and state_t < aim:
				length = global_position.distance_to(t.global_position)
			world.beam(from, from + forward() * length, AIMING if state_t < aim else LOCKED)
	elif not special_done:
		special_done = true
		world.shoot(self, 20.0 * damage_mult / 0.55, 0.0, "flecha")
	if state_t >= aim + LOCK + 0.5:
		end_special(rng.randf_range(2.2, 3.4))
	return Vector3.ZERO


func _special_animation() -> void:
	var fired := aim_time() + LOCK
	model.play("2H_Ranged_Aiming" if state_t < fired else "2H_Ranged_Shoot", 1.0)
	model.overlay(flash_t > 0.0, state_t < fired, false, _overlay_extra())
