## Verdugo: embiste en línea recta y da mazazos en el suelo. Si choca, queda aturdido.
extends "res://src/actors/enemy.gd"

const WARN := 0.95
const SLAM := 3.3

var course := Vector3.FORWARD


func turn_speed() -> float:
	return 4.0


func _unflinching(amount: float) -> bool:
	return special != "" or amount < max_hp * 0.18


func stun(time: float) -> void:
	if special == "":
		super(time * 0.7)


func interrupt() -> void:
	if special != "":
		end_special(2.0)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist > 4.0 and dist < 14.0 and world.clear_line(self, t):
		start_special("carga")
	elif special_cd <= 0.0 and dist < 2.8:
		start_special("golpazo")
	else:
		_decide(to, dist, delta)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	if special == "golpazo":
		if not special_done and state_t >= WARN:
			special_done = true
			world.shockwave(global_position, SLAM)
			smite(global_position, SLAM, 26.0 * damage_mult / 0.55)
		if state_t >= WARN + 0.7:
			end_special(rng.randf_range(4.0, 6.0))
		return Vector3.ZERO
	if state_t < WARN:
		if state_t < WARN * 0.65 and t:
			face(t.global_position - global_position)
		course = forward()
		return Vector3.ZERO
	# Contra una pared: se queda viendo estrellas.
	if state_t > WARN + 0.15 and Vector2(motion.x, motion.z).length() < 3.0:
		end_special(rng.randf_range(4.0, 6.0))
		world.shockwave(global_position + course, 1.5)
		super.stun(2.0)
		return Vector3.ZERO
	if not special_done:
		special_done = smite(global_position, 1.3, 24.0 * damage_mult / 0.55, 14.0, false)
	if state_t >= WARN + 0.75:
		end_special(rng.randf_range(4.0, 6.0))
		return Vector3.ZERO
	return course * 16.0


func _special_animation() -> void:
	if special == "golpazo":
		model.play("2H_Melee_Attack_Chop" if state_t > WARN - 0.45 else "2H_Melee_Idle")
		if state_t < WARN:
			show_mark("disco", SLAM)
	else:
		model.play("2H_Melee_Attack_Stab" if state_t > WARN else "2H_Melee_Idle", 0.6)
		if state_t < WARN:
			show_mark("franja", 11.0)
	model.overlay(flash_t > 0.0, state_t < WARN)
