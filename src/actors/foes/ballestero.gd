## Ballestero: mantiene la distancia, apunta y dispara.
extends "res://src/actors/enemy.gd"

var shot_cd := 1.5


func aim_time() -> float:
	return maxf(1.05 - 0.03 * stage, 0.75)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	shot_cd -= delta
	if state != "libre":
		return
	face(to, delta, turn_speed())
	keep_distance(to, dist, 5.0, 10.0)
	if shot_cd <= 0.0 and dist > 2.5 and dist < 12.0 and world.may_shoot(self) and world.clear_line(self, t):
		start_special("disparo")


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	# Deja de corregir la puntería poco antes de soltar: moverse a un lado lo esquiva.
	if state_t < aim_time() * 0.7 and t:
		face(t.global_position - global_position)
	elif not special_done and state_t >= aim_time():
		special_done = true
		world.shoot(self, 20.0 * damage_mult)
	if state_t >= aim_time() + 0.5:
		end_special(0.0)
		shot_cd = rng.randf_range(2.2, 3.6)
	return Vector3.ZERO


func _special_animation() -> void:
	model.play("2H_Ranged_Aiming" if state_t < aim_time() else "2H_Ranged_Shoot")
	model.overlay(flash_t > 0.0, state_t < aim_time())
