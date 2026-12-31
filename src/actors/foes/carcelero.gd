## Carcelero: lanza una cadena en línea recta y te arrastra hasta él. Sal de la línea o esquiva.
extends "res://src/actors/enemy.gd"

const WARN := 0.85
const REACH := 9.0
const WIDTH := 1.15  # media anchura de la línea
const IRON := Color(0.72, 0.76, 0.85)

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
	if special_cd <= 0.0 and dist > 3.0 and dist < REACH - 0.5 and world.clear_line(self, t):
		start_special("cadena")
	else:
		_decide(to, dist, delta)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	var warn := warn_time()
	if state_t < warn:
		if t and state_t < warn * 0.65:
			face(t.global_position - global_position)
		course = forward()
		return Vector3.ZERO
	if not special_done:
		special_done = true
		_throw()
	if state_t >= warn + 0.45:
		end_special(rng.randf_range(4.5, 6.5))
	return Vector3.ZERO


func _throw() -> void:
	var hand := global_position + Vector3(0, 1.3, 0)
	var caught := false
	world.sound("bloqueo")
	for p in world.players:
		var rel: Vector3 = p.global_position - global_position
		rel.y = 0
		var along := rel.dot(course)
		if not p.is_alive() or along < 0.0 or along > REACH or (rel - course * along).length() > WIDTH \
				or not world.clear_line(self, p):
			continue
		var amount := 18.0 * damage_mult / 0.55
		var result: String = p.take_hit(self, amount, {"sin_bloqueo": true, "empuje": 0.0, "imparable": true})
		hit_landed.emit(self, p, result, amount)
		if result in ["esquivado", "nada"]:
			continue
		# El empujón se frena a 30 por segundo: con esta velocidad llega justo delante de él.
		p.knock = -rel.normalized() * sqrt(60.0 * maxf(rel.length() - 1.6, 0.0))
		p.stun(0.5)
		world.beam(hand, p.global_position + Vector3(0, 1.2, 0), IRON)
		caught = true
	if caught:
		cooldown = 0.35  # en cuanto llegas, pega
	else:
		world.beam(hand, hand + course * REACH, IRON)


func _special_animation() -> void:
	var warn := warn_time()
	model.play("Throw" if state_t > warn - 0.3 else "2H_Melee_Idle", 1.0)
	model.overlay(flash_t > 0.0, state_t < warn, state_t < warn, _overlay_extra())
	if state_t < warn:
		show_mark("franja", REACH)
