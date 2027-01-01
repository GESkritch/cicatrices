## Eco: repite tus pasos. Estalla donde estuviste hace un momento: no vuelvas atrás.
extends "res://src/actors/enemy.gd"

const EVERY := 0.4

var trail: Array = []
var sample := 0.0
var echoes := 0


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	sample -= delta
	if sample <= 0.0:
		sample = EVERY
		trail.append(t.global_position)
		if trail.size() > 5:
			trail.pop_front()
	if special_cd <= 0.0 and dist < 16.0 and trail.size() >= 4 and world.may_shoot(self):
		start_special("ecos")
	elif dist < 3.0:
		_decide(to, dist, delta)
	else:
		keep_distance(to, dist, 6.0, 10.0)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	var step := int(state_t / 0.28)
	while t and echoes <= step and echoes < 4:
		var at: Vector3 = trail[trail.size() - 1 - echoes] if echoes < trail.size() else t.global_position
		if echoes == 0:
			at = t.global_position
		world.zone(at, 1.8, 0.95 * Levels.warning(stage), 17.0 * damage_mult / 0.55, false, net_id, "rayo")
		echoes += 1
	if state_t >= 1.7:
		echoes = 0
		end_special(rng.randf_range(2.8, 4.0))
	return Vector3.ZERO


func _special_animation() -> void:
	model.play("Spellcast_Shoot", 1.0)
	model.overlay(flash_t > 0.0, state_t < 0.4, false, _overlay_extra())


func end_special(wait: float) -> void:
	echoes = 0
	super(wait)
