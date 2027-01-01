## Duelista: se pone en guardia; si le pegas entonces, te lo devuelve. Espera a que ataque él.
extends "res://src/actors/enemy.gd"

const GUARD := 1.3
const STRIKE := 0.4  # aviso del contragolpe


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist < 4.5:
		start_special("guardia")
	else:
		_decide(to, dist, delta)


func take_hit(attacker, amount: float, opts := {}) -> String:
	if special == "guardia" and attacker != null and state != "muerto":
		_riposte()
		return "bloqueado"
	return super(attacker, amount, opts)


## El contragolpe es otro movimiento: así el invitado también lo ve venir.
func _riposte() -> void:
	special = "contragolpe"
	special_done = false
	state_t = 0.0
	world.sound("aviso")


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	if special == "contragolpe":
		if t and state_t < STRIKE * 0.6:
			face(t.global_position - global_position)
		if not special_done and state_t >= STRIKE:
			special_done = true
			smite(global_position + forward() * 1.6, 1.8, 28.0 * damage_mult / 0.55, 12.0)
		if state_t >= STRIKE + 0.5:
			end_special(rng.randf_range(3.0, 4.5))
	elif state_t >= GUARD:
		# Si nadie pica, avanza y ataca él.
		if t and global_position.distance_to(t.global_position) < 3.2:
			_riposte()
		else:
			end_special(rng.randf_range(2.0, 3.0))
	return Vector3.ZERO


func _special_animation() -> void:
	var striking := special == "contragolpe"
	model.play("2H_Melee_Attack_Stab" if striking else "Blocking", 1.0)
	model.overlay(flash_t > 0.0, striking and state_t < STRIKE, false, _overlay_extra())
	if striking and state_t < STRIKE:
		show_mark("disco", 1.8)
