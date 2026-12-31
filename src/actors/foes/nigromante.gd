## Nigromante: levanta esqueletos, que caen con él.
extends "res://src/actors/enemy.gd"

const MAX_MINIONS := 3


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	if state != "libre":
		return
	if special_cd <= 0.0 and world.minions_of(self).size() < MAX_MINIONS:
		start_special("invocar")
	elif dist < 3.0:
		_react(t, dist)
		_decide(to, dist, delta)
	else:
		keep_distance(to, dist, 6.0, 11.0)


func _special(_delta: float) -> Vector3:
	if not special_done and state_t >= 1.0:
		special_done = true
		world.summon(self, mini(2, MAX_MINIONS - world.minions_of(self).size()))
	if state_t >= 1.6:
		end_special(rng.randf_range(8.0, 10.0))
	return Vector3.ZERO


func die(killer) -> void:
	super(killer)
	if not puppet:
		world.release_minions(self)


func _special_animation() -> void:
	model.play("Spellcast_Long")
	model.overlay(flash_t > 0.0, state_t < 1.0)
	show_mark("disco", 1.6)
