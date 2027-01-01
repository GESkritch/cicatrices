## Centinela: gira lanzando un rayo en redondo. Pégate a él o aléjate del todo.
extends "res://src/actors/enemy.gd"

const WARN := 0.9
const TICKS := 10
const EVERY := 0.16

var tick := 0
var start := Vector3.FORWARD


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist < 9.0:
		start_special("faro")
	else:
		_decide(to, dist, delta)


func _special(_delta: float) -> Vector3:
	var warn := WARN * Levels.warning(stage)
	if state_t < warn:
		start = forward()
		tick = 0
		return Vector3.ZERO
	var step := int((state_t - warn) / EVERY)
	while tick <= step and tick < TICKS:
		var way := start.rotated(Vector3.UP, TAU * tick / TICKS)
		for reach in [2.8, 4.6, 6.4]:
			world.zone(global_position + way * reach, 1.15, 0.35, 16.0 * damage_mult / 0.55, false, net_id, "rayo")
		tick += 1
	if state_t >= warn + TICKS * EVERY + 1.0:
		end_special(rng.randf_range(3.5, 5.0))
	return Vector3.ZERO


func _special_animation() -> void:
	var warn := WARN * Levels.warning(stage)
	model.play("Spellcast_Long", 1.0)
	model.overlay(flash_t > 0.0, state_t < warn, false, _overlay_extra())
	if state_t < warn:
		show_mark("disco", 7.0)
