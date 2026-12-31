## Gárgola: se agazapa y salta sobre ti. La marca del suelo dice dónde caerá.
extends "res://src/actors/enemy.gd"

const CROUCH := 0.55
const AIR := 0.5
const RADIUS := 2.2

var dest := Vector3.ZERO


func crouch_time() -> float:
	return CROUCH * Levels.warning(stage)


## Es de piedra: en pleno salto no hay golpe que la corte.
func stun(time: float) -> void:
	if special != "brinco":
		super(time)


func _unflinching(amount: float) -> bool:
	return special == "brinco" or super(amount)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	set_block(block_hold > 0.0)
	if special_cd <= 0.0 and dist > 4.0 and dist < 10.0 and world.clear_line(self, t):
		_leap(t)
	else:
		_decide(to, dist, delta)


## La marca del destino es a la vez el aviso y el golpe.
func _leap(t) -> void:
	start_special("brinco")
	dest = world.safe_point(global_position, t.global_position)
	face(dest - global_position)
	world.zone(dest, RADIUS, crouch_time() + AIR, 26.0 * damage_mult / 0.55, false, net_id)


func _special(delta: float) -> Vector3:
	var crouch := crouch_time()
	if state_t < crouch:
		return Vector3.ZERO
	var air := state_t - crouch
	if air < AIR:
		collision_mask = 1  # por encima de los demás
		model.position.y = sin(PI * air / AIR) * 3.2
		var to := dest - global_position
		to.y = 0
		return to / maxf(AIR - air, delta)
	if not special_done:
		special_done = true
		collision_mask = 3
		model.position.y = 0.0
	if air >= AIR + 0.6:  # posada un momento: es cuando hay que pegarle
		end_special(rng.randf_range(4.0, 6.0))
		cooldown = 0.6
	return Vector3.ZERO


func end_special(wait: float) -> void:
	if state != "muerto":
		collision_mask = 3
	super(wait)


func _special_animation() -> void:
	var crouch := crouch_time()
	if state_t < crouch:
		model.play("2H_Melee_Idle", 1.0)
		model.position.y = -0.35
	elif state_t < crouch + AIR:
		model.play("Jump_Full_Short", 1.3)
	else:
		model.play("2H_Melee_Attack_Chop", 1.0)
	model.overlay(flash_t > 0.0, state_t < crouch + AIR, state_t < crouch + AIR, _overlay_extra())
