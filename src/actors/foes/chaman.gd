## Chamán: cura a los suyos. Hay que derribarlo primero.
extends "res://src/actors/enemy.gd"


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	if state != "libre":
		return
	if special_cd <= 0.0 and not world.hurt_allies(self, 11.0).is_empty():
		start_special("curar")
	elif dist < 3.0 or _alone():
		_react(t, dist)
		_decide(to, dist, delta)
	else:
		keep_distance(to, dist, 6.0, 10.0)


## Sin nadie a quien cuidar, pelea como cualquiera.
func _alone() -> bool:
	return not world.fighters.any(func(f): return f != self and f.team == team and f.is_alive() \
		and f.global_position.distance_to(global_position) < 14.0)


func _special(_delta: float) -> Vector3:
	if not special_done and state_t >= 0.9:
		special_done = true
		for ally in world.hurt_allies(self, 11.0):
			ally.heal(ally.max_hp * 0.25)
			world.float_text(ally.global_position + Vector3(0, 2.6, 0), "+", Color(0.4, 1.0, 0.5))
			world.sparks(ally.global_position + Vector3(0, 1.2, 0), Color(0.4, 1.0, 0.5), 18, 3.0)
		world.sound("desvio")
	if state_t >= 1.4:
		end_special(rng.randf_range(5.0, 7.0))
	return Vector3.ZERO


func _special_animation() -> void:
	model.play("Spellcast_Raise")
	model.overlay(flash_t > 0.0, false)
	show_mark("disco", 1.4)
