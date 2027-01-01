## Zapador: se mete bajo tierra y sale donde estás. Muévete cuando veas la marca.
extends "res://src/actors/enemy.gd"

const DIG := 0.6
const RISE := 1.1
const RADIUS := 2.6


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist > 2.0 and dist < 14.0 and world.may_attack(self):
		start_special("tunel")
	else:
		_decide(to, dist, delta)


func untouchable() -> bool:
	return (special == "tunel" and state_t > DIG and state_t < DIG + RISE) or super()


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	var rise := DIG + RISE * Levels.warning(stage)
	if t and not special_done and state_t >= DIG:
		special_done = true
		var at: Vector3 = world.safe_point(global_position, t.global_position)
		world.zone(at, RADIUS, rise - DIG, 26.0 * damage_mult / 0.55, false, net_id)
		global_position = at
		reset_physics_interpolation()
	if state_t >= rise + 0.7:
		end_special(rng.randf_range(3.5, 5.0))
	return Vector3.ZERO


func _special_animation() -> void:
	model.play("Lie_Down" if state_t < DIG else "Lie_StandUp", 1.0)
	model.position.y = -1.6 if state_t > DIG * 0.7 and state_t < DIG + RISE * Levels.warning(stage) else 0.0
	model.overlay(flash_t > 0.0, state_t < DIG, false, _overlay_extra())


## También en el PC del invitado: si no está cavando, vuelve a la superficie.
func _process(_delta: float) -> void:
	if special != "tunel" and model.position.y < 0.0:
		model.position.y = 0.0
