## Criomante: hiela el suelo bajo tus pies (y a veces hacia donde vas). Su escarcha frena.
extends "res://src/actors/enemy.gd"

const RADIUS := 3.0
const DELAY := 1.0
const RELEASE := 0.5


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist < 15.0 and world.may_shoot(self) and world.clear_line(self, t):
		start_special("escarcha")
	elif dist < 3.0:
		_decide(to, dist, delta)
	else:
		keep_distance(to, dist, 7.0, 11.0)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	if t and not special_done:
		face(t.global_position - global_position)
		if state_t >= RELEASE:
			special_done = true
			_freeze(t)
	if state_t >= RELEASE + 0.7:
		end_special(rng.randf_range(3.2, 4.6))
	return Vector3.ZERO


func _freeze(t) -> void:
	var delay := DELAY * Levels.warning(stage)
	var amount := 24.0 * damage_mult / 0.55 * 0.6
	world.zone(t.global_position, RADIUS, delay, amount, false, net_id, "lento")
	var going: Vector3 = t.motion
	going.y = 0
	# Si corres, a veces hiela también por donde ibas a escapar.
	if going.length() > 1.0 and rng.randf() < 0.6:
		world.zone(t.global_position + going.normalized() * 4.5, RADIUS, delay + 0.25, amount, false, net_id, "lento")
	world.sound("aviso")


func _special_animation() -> void:
	model.play("Spellcast_Shoot" if state_t >= RELEASE else "Spellcast_Raise", 1.0)
	model.overlay(flash_t > 0.0, state_t < RELEASE, false, _overlay_extra())
