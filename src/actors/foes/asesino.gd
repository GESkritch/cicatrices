## Asesino: se agazapa, aparece a tu espalda y ataca.
extends "res://src/actors/enemy.gd"

const CROUCH := 0.7


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, 12.0)
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist > 2.5 and dist < 10.0 and world.may_attack(self):
		start_special("acecho")
	else:
		_decide(to, dist, delta)


func windup_time() -> float:
	return maxf(super(), 0.42)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	if state_t >= CROUCH and t:
		var behind: Vector3 = t.global_position - t.forward() * 1.5
		world.sparks(global_position + Vector3(0, 1.0, 0), Color(0.35, 0.3, 0.45), 26, 4.0)
		global_position = world.safe_point(t.global_position, behind)
		world.sparks(global_position + Vector3(0, 1.0, 0), Color(0.35, 0.3, 0.45), 26, 4.0)
		end_special(rng.randf_range(4.0, 6.0))
		face(t.global_position - global_position)
		try_attack()
		queued = true
		cooldown = 1.6
	return Vector3.ZERO


func _special_animation() -> void:
	model.play("2H_Melee_Idle")
	model.position.y = -0.5
	model.overlay(flash_t > 0.0, true)
