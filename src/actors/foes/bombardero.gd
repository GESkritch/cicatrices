## Bombardero: se queda lejos y lanza bombas donde estás. También hieren a los suyos.
extends "res://src/actors/enemy.gd"

const RADIUS := 2.6
const FUSE := 1.1  # desde que la suelta hasta que estalla
const RELEASE := 0.35


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist < 15.0 and world.may_shoot(self) and world.clear_line(self, t):
		start_special("bomba")
	elif dist < 3.0:  # acorralado, se defiende como puede
		_decide(to, dist, delta)
	else:
		keep_distance(to, dist, 8.0, 12.0)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	var release := RELEASE * Levels.warning(stage)
	if t and not special_done:
		face(t.global_position - global_position)
		if state_t >= release:
			special_done = true
			world.zone(t.global_position, RADIUS, FUSE * Levels.warning(stage), 24.0 * damage_mult / 0.55, true,
				net_id, "fuego")
			world.sound("tajo")
	if state_t >= release + 0.6:
		end_special(rng.randf_range(2.6, 3.8))
	return Vector3.ZERO


func _special_animation() -> void:
	model.play("Throw", 1.0)
	model.overlay(flash_t > 0.0, state_t < RELEASE * Levels.warning(stage), false, _overlay_extra())
