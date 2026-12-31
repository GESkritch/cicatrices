## Hechicero: marca el suelo bajo tus pies y parpadea si te acercas.
extends "res://src/actors/enemy.gd"

const PURPLE := Color(0.55, 0.4, 1.0)

var blink_cd := 3.0


func _behave(_t, to: Vector3, dist: float, delta: float) -> void:
	blink_cd -= delta
	if state != "libre":
		return
	face(to, delta, turn_speed())
	keep_distance(to, dist, 6.0, 11.0)
	if dist < 3.5 and blink_cd <= 0.0:
		start_special("parpadeo")
	elif special_cd <= 0.0 and dist < 14.0 and world.may_shoot(self):
		start_special("hechizo")


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	if not t:
		end_special(1.0)
		return Vector3.ZERO
	if special == "parpadeo":
		if not special_done and state_t >= 0.45:
			special_done = true
			var away: Vector3 = (global_position - t.global_position).normalized().rotated(Vector3.UP, rng.randf_range(-1.0, 1.0))
			world.sparks(global_position + Vector3(0, 1.2, 0), PURPLE, 30, 6.0)
			global_position = world.safe_point(global_position, global_position + away * 8.0)
			world.sparks(global_position + Vector3(0, 1.2, 0), PURPLE, 30, 6.0)
			blink_cd = 6.0
		if state_t >= 0.7:
			end_special(0.8)
		return Vector3.ZERO
	face(t.global_position - global_position)
	if not special_done and state_t >= 0.6:
		special_done = true
		var amount := 1 if stage < 9 else 3
		for i in amount:
			var at: Vector3 = t.global_position + (Vector3.ZERO if i == 0 else Vector3(3.4, 0, 0).rotated(Vector3.UP, rng.randf() * TAU))
			world.zone(at, 2.2, 1.0 + i * 0.3, 20.0 * damage_mult / 0.55, false, net_id)
	if state_t >= 1.3:
		end_special(rng.randf_range(3.0, 4.5))
	return Vector3.ZERO


func _special_animation() -> void:
	model.play("Spellcast_Shoot" if special == "hechizo" else "Spellcast_Raise")
	model.overlay(flash_t > 0.0, state_t < 0.6)
