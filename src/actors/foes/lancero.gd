## Lancero: guarda media distancia, marca una línea y la atraviesa. Apártate de lado.
extends "res://src/actors/enemy.gd"

const WARN := 0.75
const DASH := 0.36  # segundos de embestida: unos 6,5 m
const REACH := 6.5
const SPEED := 18.0

var course := Vector3.FORWARD


func warn_time() -> float:
	return WARN * Levels.warning(stage)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	set_block(block_hold > 0.0)
	if special_cd <= 0.0 and dist > 2.5 and dist < REACH and world.clear_line(self, t) and world.may_attack(self):
		start_special("estocada")
	elif cooldown > 0.0 and dist < 7.0:
		keep_distance(to, dist, 3.5, 5.5)  # vuelve a tomar carrerilla
	else:
		_decide(to, dist, delta)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	var warn := warn_time()
	if state_t < warn:
		# Al final ya no corrige: la línea queda fija y se puede salir de ella.
		if t and state_t < warn * 0.65:
			face(t.global_position - global_position)
		course = forward()
		return Vector3.ZERO
	if state_t < warn + DASH:
		if not special_done:
			special_done = smite(global_position + course * 0.7, 0.9, 24.0 * damage_mult / 0.55, 12.0)
		return course * SPEED
	if state_t >= warn + DASH + 0.6:  # se queda expuesto un momento
		end_special(rng.randf_range(3.5, 5.0))
		cooldown = 0.6
	return Vector3.ZERO


func _special_animation() -> void:
	var warn := warn_time()
	var thrust := state_t >= warn and state_t < warn + DASH + 0.2
	model.play("2H_Melee_Attack_Stab" if thrust else "2H_Melee_Idle", 1.0)
	model.overlay(flash_t > 0.0, state_t < warn, state_t < warn, _overlay_extra())  # violeta: no se bloquea
	if state_t < warn:
		show_mark("franja", REACH)
