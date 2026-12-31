## Cofre mímico: despierta, da mordiscos enormes y brinca sobre ti.
extends "res://src/actors/enemy.gd"

const WAKE_TIME := 0.9
const WARN := 0.65
const LEAP := 5.5
const FLIGHT := 0.45
const LAND_RADIUS := 1.7

## El nombre del despertar tiene que ser de los que viajan por la red.
var wake_move := "despertar" if "despertar" in NetTables.SPECIALS else "aullido"
var woke := false
var course := Vector3.FORWARD


func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	super(enemy_data, enemy_tactics.merged({"bloqueo": 0.0, "esquiva": 0.0}, true), campaign)
	informer = false
	flee_decided = true


func warn_time() -> float:
	return WAKE_TIME if special == wake_move else WARN * Levels.warning(stage)


## La boca tarda en abrirse, pero cuando muerde, duele.
func windup_time() -> float:
	return maxf(super(), 0.5)


func outgoing(_other, amount: float) -> float:
	return amount * 1.9


func _unflinching(amount: float) -> bool:
	return special == wake_move or (special == "brinco" and state_t >= warn_time()) or super(amount)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	if state != "libre":
		return
	if not woke:
		woke = true
		start_special(wake_move)
		world.sparks(global_position + Vector3(0, 1.0, 0), Color(1.0, 0.8, 0.3), 34, 6.0)
		world.sound("golpazo")
	elif special_cd <= 0.0 and dist > 3.0 and dist < 8.0 and world.may_attack(self) and world.clear_line(self, t):
		start_special("brinco")
	else:
		_decide(to, dist, delta)
		cooldown = minf(cooldown, 1.5)


func _special(_delta: float) -> Vector3:
	if special == wake_move:
		if state_t >= WAKE_TIME:
			end_special(1.5)
			cooldown = 0.3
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
		model.position.y = sin(PI * k) * 1.8
		if not special_done and k > 0.6:
			special_done = smite(global_position + course * 0.6, 1.2, 21.0 * damage_mult / 0.55, 10.0, false)
		return course * (LEAP / FLIGHT)
	model.position.y = 0.0
	if not special_done:
		special_done = true
		world.shockwave(global_position, LAND_RADIUS)
		smite(global_position, LAND_RADIUS, 21.0 * damage_mult / 0.55, 10.0, false)
	if state_t >= warn + FLIGHT + 0.6:
		end_special(rng.randf_range(3.5, 5.0))
		cooldown = 0.5
	return Vector3.ZERO


func _special_animation() -> void:
	var warn := warn_time()
	if model.has_method("special_pose"):
		model.set("special_warn", warn)
		model.special_pose(special, state_t)
	var leaping := special == "brinco" and state_t < warn
	model.overlay(flash_t > 0.0, leaping, false, _overlay_extra())
	if leaping:
		show_mark("franja", LEAP + LAND_RADIUS)
