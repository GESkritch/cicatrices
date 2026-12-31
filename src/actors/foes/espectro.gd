## Espectro: se desvanece (nada lo toca), reaparece a tu espalda y ataca. Gírate y golpéalo.
extends "res://src/actors/enemy.gd"

const VANISH := 1.2
const VIOLET := Color(0.6, 0.45, 1.0)

var spot := Vector3.ZERO
var found := false
var wisp_t := 0.0


## Al volver siempre da tiempo a reaccionar.
func windup_time() -> float:
	return maxf(super(), 0.5)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, 10.0)
	_react(t, dist)
	if state != "libre":
		return
	set_block(block_hold > 0.0)
	if special_cd <= 0.0 and dist < 14.0 and world.may_attack(self):
		_fade()
	else:
		_decide(to, dist, delta)


func _fade() -> void:
	start_special("desvanecer")
	ghost = true
	found = false
	wisp_t = 0.0
	collision_layer = 0  # tampoco estorba
	collision_mask = 1
	world.sparks(global_position + Vector3(0, 1.2, 0), VIOLET, 30, 4.0)


func _special(delta: float) -> Vector3:
	var t = target_fighter()
	if not t:
		end_special(1.0)
		return Vector3.ZERO
	# Antes de volver, un remolino enseña dónde va a salir.
	if state_t >= VANISH * 0.55:
		if not found:
			found = true
			spot = world.safe_point(t.global_position, t.global_position - t.forward() * 1.6)
		wisp_t -= delta
		if wisp_t <= 0.0:
			wisp_t = 0.1
			world.sparks(spot + Vector3(0, 0.6, 0), VIOLET, 9, 2.0)
	if state_t >= VANISH:
		global_position = spot
		reset_physics_interpolation()
		knock = Vector3.ZERO
		end_special(rng.randf_range(5.0, 6.0))
		face(t.global_position - global_position)
		try_attack()
		cooldown = 1.6
	return Vector3.ZERO


func end_special(wait: float) -> void:
	ghost = false
	if state != "muerto":
		collision_layer = 2
		collision_mask = 3
	super(wait)


func die(killer) -> void:
	ghost = false
	super(killer)


func _special_animation() -> void:
	model.play("2H_Melee_Idle", 1.0)
	model.overlay(false, false)
