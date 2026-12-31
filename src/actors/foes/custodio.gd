## Custodio rúnico: pone escudos mágicos a los suyos. Rómpelos o derríbalo antes.
extends "res://src/actors/enemy.gd"

const CAST := 0.9
const REACH := 12.0
const WARDS := 3
const GOLD := Color(1.0, 0.82, 0.35)


## Los que aún no tienen escudo, del más cercano al más lejano.
func _unwarded() -> Array:
	var out: Array = world.allies_of(self, REACH).filter(func(a): return a.shield <= 0.0)
	out.sort_custom(func(a, b): return global_position.distance_to(a.global_position) < global_position.distance_to(b.global_position))
	return out


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	if state != "libre":
		return
	if special_cd <= 0.0 and not _unwarded().is_empty():
		start_special("escudar")
	elif dist < 3.0 or world.allies_of(self, REACH).is_empty():  # sin nadie a quien guardar, pelea
		_react(t, dist)
		set_block(block_hold > 0.0)
		_decide(to, dist, delta)
	else:
		keep_distance(to, dist, 6.0, 10.0)


func _special(_delta: float) -> Vector3:
	var cast := CAST * Levels.warning(stage)
	if not special_done and state_t >= cast:
		special_done = true
		for ally in _unwarded().slice(0, WARDS):
			ally.shield = ally.max_hp * 0.3
			ally.shield_t = 8.0
			world.beam(global_position + Vector3(0, 1.6, 0), ally.global_position + Vector3(0, 1.2, 0), GOLD)
			world.sparks(ally.global_position + Vector3(0, 1.2, 0), GOLD, 18, 3.0)
		world.sound("desvio")
	if state_t >= cast + 0.5:
		end_special(rng.randf_range(7.0, 9.0))
	return Vector3.ZERO


func _special_animation() -> void:
	model.play("Spellcast_Raise", 1.0)
	model.overlay(flash_t > 0.0, false, false, _overlay_extra())
	show_mark("disco", 1.6)
