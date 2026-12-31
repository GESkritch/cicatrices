## Escudero: su escudo para casi todo lo que llega de frente. Gira despacio.
extends "res://src/actors/enemy.gd"

var lowered := 0.0  # le han abierto la guardia


func turn_speed() -> float:
	return 3.0


func _covers(attacker, opts: Dictionary) -> bool:
	if not attacker or attacker.team != 0 or lowered > 0.0 or opts.get("sin_bloqueo", false) or not state in ["libre", "especial"]:
		return false
	var from: Vector3 = attacker.global_position - global_position
	from.y = 0
	return forward().dot(from.normalized()) > 0.25


func take_hit(attacker, amount: float, opts := {}) -> String:
	if state == "muerto" or not _covers(attacker, opts):
		return super(attacker, amount, opts)
	if opts.get("rompe_guardia", false):  # un golpe pesado le abre la guardia
		lowered = 3.5
		super(attacker, amount * 0.6, opts)
		if is_alive():
			stun(1.2)
		return "roto"
	wake()
	hp = maxf(hp - amount * 0.1, 1.0)
	_react_with("Block_Hit", 0.25)
	return "bloqueado"


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	lowered -= delta
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	if state != "libre":
		return
	if special_cd <= 0.0 and dist < 2.3:
		start_special("escudazo")
	else:
		_decide(to, dist, delta)


func _special(_delta: float) -> Vector3:
	var move := Vector3.ZERO
	if state_t > 0.6 and state_t < 0.75:
		move = forward() * 7.0
	if not special_done and state_t >= 0.65:
		special_done = true
		smite(global_position + forward() * 1.2, 1.2, 14.0 * damage_mult / 0.55, 16.0, false)
	if state_t >= 1.15:
		end_special(rng.randf_range(3.5, 5.5))
	return move


func _special_animation() -> void:
	model.play("Block_Attack" if state_t > 0.55 else "Blocking")
	model.overlay(flash_t > 0.0, state_t < 0.65)
	if state_t < 0.65:
		show_mark("franja", 2.4)
