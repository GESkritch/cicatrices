## Lobo: rodea, aúlla para enardecer a la manada y salta sobre ti.
extends "res://src/actors/enemy.gd"

const HOWL := 0.45
const WARN := 0.55
const LEAP := 6.0  # largo del brinco
const FLIGHT := 0.4

var howled := false  # la manada ya aulló
var course := Vector3.FORWARD


func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	super(enemy_data, enemy_tactics.merged({"bloqueo": 0.0}, true), campaign)
	informer = false  # un animal no huye ni va con chismes
	flee_decided = true


func warn_time() -> float:
	return (HOWL if special == "aullido" else WARN * Levels.warning(stage))


func _unflinching(amount: float) -> bool:
	return (special == "brinco" and state_t >= warn_time()) or super(amount)


func _pack(radius: float) -> Array:
	return world.allies_of(self, radius).filter(func(f): return f.kind() == "lobo")


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, 11.0)
	_react(t, dist)
	if state != "libre":
		return
	if not howled and not _pack(12.0).is_empty():
		howled = true
		start_special("aullido")
	elif special_cd <= 0.0 and dist > 3.0 and dist < 7.0 and world.may_attack(self) and world.clear_line(self, t):
		start_special("brinco")
	elif cooldown > 0.35:
		_circle(to, dist)
	else:
		_decide(to, dist, delta)


## Ronda a la presa esperando su turno.
func _circle(to: Vector3, dist: float) -> void:
	if strafe_t <= 0.0 or (global_position.distance_to(last_pos) < 0.012 and strafe_t < 0.8):
		strafe_t = rng.randf_range(1.0, 2.2)
		strafe = -strafe if rng.randf() < 0.6 else strafe
	last_pos = global_position
	var dir := to.normalized()
	wish = (dir.cross(Vector3.UP) * strafe + dir * clampf((dist - 3.4) * 0.7, -0.8, 1.0)).limit_length(1.0)


func _special(_delta: float) -> Vector3:
	if special == "aullido":
		if not special_done and state_t >= HOWL:
			special_done = true
			for wolf in _pack(14.0) + [self]:
				wolf.buff_t = 6.0
				wolf.set("howled", true)
				world.sparks(wolf.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.3, 0.1), 14, 3.0)
			world.float_text(global_position + Vector3(0, 2.4, 0), "¡Auuu!", Color(1.0, 0.55, 0.3))
		if state_t >= 1.1:
			end_special(1.0)
		return Vector3.ZERO
	var t = target_fighter()
	var warn := warn_time()
	if state_t < warn:
		if t and state_t < warn * 0.7:
			face(t.global_position - global_position)
		course = forward()
		return Vector3.ZERO
	var k := (state_t - warn) / FLIGHT
	if k < 1.0:
		model.position.y = sin(PI * k) * 1.1
		if not special_done:
			special_done = smite(global_position + course * 0.5, 0.9, 13.0 * damage_mult / 0.55, 7.0, false)
		return course * (LEAP / FLIGHT)
	model.position.y = 0.0
	if state_t >= warn + FLIGHT + 0.45:
		end_special(rng.randf_range(3.5, 5.5))
		cooldown = 0.6
	return Vector3.ZERO


func _special_animation() -> void:
	var warn := warn_time()
	if model.has_method("special_pose"):
		model.set("special_warn", warn)
		model.special_pose(special, state_t)
	model.overlay(flash_t > 0.0, special == "brinco" and state_t < warn, false, _overlay_extra())
	if special == "brinco" and state_t < warn:
		show_mark("franja", LEAP + 0.5)
