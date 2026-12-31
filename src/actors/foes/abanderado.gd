## Abanderado: se queda detrás de los suyos y los enardece (más daño). Derríbalo.
extends "res://src/actors/enemy.gd"

const AURA := 7.0
const RALLY := 10.0
const CAST := 0.9
const GOLD := Color(1.0, 0.75, 0.3)

var aura_t := 0.0


func think(delta: float) -> void:
	super(delta)
	if brain_off or not awake or not is_alive():
		return
	aura_t -= delta
	if aura_t <= 0.0:
		aura_t = 0.5
		for ally in world.allies_of(self, AURA):
			ally.buff_t = maxf(ally.buff_t, 1.0)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	set_block(block_hold > 0.0)
	var allies: Array = world.allies_of(self, 14.0)
	if special_cd <= 0.0 and not world.allies_of(self, RALLY).is_empty():
		start_special("estandarte")
	elif dist < 3.0 or allies.is_empty():
		_decide(to, dist, delta)
	else:
		_hide_behind(allies, t, to)


## Se coloca al otro lado de los suyos respecto al jugador.
func _hide_behind(allies: Array, t, to: Vector3) -> void:
	var middle := Vector3.ZERO
	for ally in allies:
		middle += ally.global_position
	middle /= float(allies.size())
	var back: Vector3 = middle - t.global_position
	back.y = 0
	var step: Vector3 = middle + back.normalized() * 2.5 - global_position
	step.y = 0
	wish = step.normalized() if step.length() > 1.0 else to.normalized().cross(Vector3.UP) * strafe * 0.25


func _special(_delta: float) -> Vector3:
	var cast := CAST * Levels.warning(stage)
	if not special_done and state_t >= cast:
		special_done = true
		for ally in world.allies_of(self, RALLY):
			ally.buff_t = maxf(ally.buff_t, 6.0)
			world.sparks(ally.global_position + Vector3(0, 1.8, 0), GOLD, 18, 3.0)
		world.float_text(global_position + Vector3(0, 3.6, 0), "¡Por el estandarte!", GOLD)
		world.sound("aviso")
	if state_t >= cast + 0.5:
		end_special(rng.randf_range(9.0, 11.0))
	return Vector3.ZERO


func _special_animation() -> void:
	model.play("Cheer", 1.0)
	model.overlay(flash_t > 0.0, state_t < CAST * Levels.warning(stage), false, _overlay_extra())
	show_mark("disco", 1.6)
