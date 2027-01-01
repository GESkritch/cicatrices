## Lanzallamas: barre un abanico de fuego. Rodéalo por la espalda.
extends "res://src/actors/enemy.gd"

const WARN := 0.8
const STEPS := 5
const EVERY := 0.18

var burst := 0
var aimed := Vector3.FORWARD


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist < 7.0 and world.clear_line(self, t):
		start_special("llamarada")
	else:
		_decide(to, dist, delta)


func turn_speed() -> float:
	return 4.0


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	var warn := WARN * Levels.warning(stage)
	if state_t < warn:
		if t and state_t < warn * 0.6:
			face(t.global_position - global_position)
		aimed = forward()
		burst = 0
		return Vector3.ZERO
	var step := int((state_t - warn) / EVERY)
	while burst <= step and burst < STEPS:
		var way := aimed.rotated(Vector3.UP, (burst - 2) * 0.32)
		for reach in [2.0, 3.8, 5.6]:
			world.zone(global_position + way * reach, 1.0, 0.25, 12.0 * damage_mult / 0.55, false, net_id, "fuego")
		burst += 1
	if state_t >= warn + STEPS * EVERY + 0.9:
		end_special(rng.randf_range(3.0, 4.2))
	return Vector3.ZERO


func _special_animation() -> void:
	var warn := WARN * Levels.warning(stage)
	model.play("Spellcast_Shoot" if state_t >= warn else "Spellcast_Raise", 1.0)
	model.overlay(flash_t > 0.0, state_t < warn, false, _overlay_extra())
	if state_t < warn:
		show_mark("franja", 6.0)
