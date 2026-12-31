## Desangrador: te ata con un hilo rojo y se cura con tu vida.
## Se rompe si te alejas, te escondes, esquivas o lo aturdes.
extends "res://src/actors/enemy.gd"

const CAST := 0.6
const DRAIN := 2.5
const BEAT := 0.5
const REACH := 9.0
const RED := Color(0.95, 0.05, 0.15)
const FAINT := Color(0.45, 0.05, 0.1)

var victim
var beats := 0
var beam_t := 0.0


func cast_time() -> float:
	return CAST * Levels.warning(stage)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and t in world.players and dist < REACH - 1.0 and world.clear_line(self, t):
		victim = t
		beats = 0
		beam_t = 0.0
		start_special("drenar")
	elif dist < 2.5:
		_decide(to, dist, delta)
	else:
		keep_distance(to, dist, 5.0, 7.0)


func _special(delta: float) -> Vector3:
	if not is_instance_valid(victim) or not victim.is_alive():
		end_special(2.0)
		return Vector3.ZERO
	face(victim.global_position - global_position)
	var cast := cast_time()
	var draining := state_t >= cast
	if global_position.distance_to(victim.global_position) > REACH or not world.clear_line(self, victim) \
			or (draining and victim.state == "esquiva"):
		_cut()
		return Vector3.ZERO
	beam_t -= delta
	if beam_t <= 0.0:
		beam_t = 0.08
		world.beam(global_position + Vector3(0, 1.4, 0), victim.global_position + Vector3(0, 1.2, 0), RED if draining else FAINT)
	if draining and beats < int(round(DRAIN / BEAT)) and state_t - cast >= (beats + 1) * BEAT:
		beats += 1
		_sip()
	if special == "drenar" and state_t >= cast + DRAIN:
		end_special(rng.randf_range(5.0, 7.0))
	return Vector3.ZERO


## No te frena (si no, no habría forma de escapar), pero tampoco se bloquea.
func _sip() -> void:
	var amount := 6.0 * damage_mult / 0.55
	var was: bool = victim.sturdy
	victim.sturdy = true
	var result: String = victim.take_hit(self, amount, {"sin_bloqueo": true, "empuje": 0.0, "imparable": true})
	victim.sturdy = was
	hit_landed.emit(self, victim, result, amount)
	if not result in ["esquivado", "nada"] and is_alive():
		heal(amount * 3.0)
		world.sparks(global_position + Vector3(0, 1.4, 0), RED, 10, 2.5)


func _cut() -> void:
	world.float_text(global_position + Vector3(0, 2.8, 0), "¡Hilo roto!", Color(0.85, 0.85, 0.9))
	end_special(3.0)


func _special_animation() -> void:
	var cast := cast_time()
	model.play("Spellcast_Shoot" if state_t >= cast else "Spellcast_Raise", 1.0)
	model.overlay(flash_t > 0.0, state_t < cast, state_t < cast, _overlay_extra())
