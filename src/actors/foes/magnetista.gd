## Magnetista: te arrastra hacia él y revienta. Sal del círculo en cuanto te suelte.
extends "res://src/actors/enemy.gd"

const PULL := 0.7
const BLAST := 1.7
const RADIUS := 3.6


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist < 11.0 and world.may_attack(self) and world.clear_line(self, t):
		start_special("iman")
	else:
		_decide(to, dist, delta)


func _special(_delta: float) -> Vector3:
	if not special_done and state_t >= PULL:
		special_done = true
		for p in world.players:
			var pull: Vector3 = global_position - p.global_position
			pull.y = 0
			if p.is_alive() and pull.length() < 11.0:
				world.beam(global_position + Vector3(0, 1.2, 0), p.global_position + Vector3(0, 1.0, 0), Color(0.5, 0.6, 1.0))
				p.knock = pull.limit_length(1.0) * 10.0
		world.zone(global_position, RADIUS, (BLAST - PULL) * Levels.warning(stage), 26.0 * damage_mult / 0.55, false, net_id, "rayo")
	if state_t >= BLAST + 0.6:
		end_special(rng.randf_range(4.0, 5.5))
	return Vector3.ZERO


func _special_animation() -> void:
	model.play("Spellcast_Raise" if state_t < PULL else "Spellcast_Shoot", 1.0)
	model.overlay(flash_t > 0.0, state_t < PULL, false, _overlay_extra())
