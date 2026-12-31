## Coloso: lento y enorme. Pisa la tierra si te acercas y lanza rocas si te alejas. Pega y aléjate.
extends "res://src/actors/enemy.gd"

const STOMP_WARN := 1.0
const ROCK_WARN := 0.9
const STOMP := 4.5


func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	super(enemy_data, enemy_tactics, campaign)
	sturdy = true


func turn_speed() -> float:
	return 3.5


## Cuando ya ha tomado impulso, nada lo detiene.
func stun(time: float) -> void:
	if special == "":
		super(time * 0.7)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	if state != "libre":
		return
	if special_cd <= 0.0 and dist < STOMP - 0.5:
		start_special("pisoton")
	elif special_cd <= 0.0 and dist > 6.0 and dist < 18.0 and world.may_shoot(self) and world.clear_line(self, t):
		start_special("roca")
	else:
		_decide(to, dist, delta)


func _warn_time() -> float:
	return (STOMP_WARN if special == "pisoton" else ROCK_WARN) * Levels.warning(stage)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	var warn := _warn_time()
	if special == "pisoton":
		if not special_done and state_t >= warn:
			special_done = true
			world.shockwave(global_position, STOMP)
			smite(global_position, STOMP, 30.0 * damage_mult / 0.55, 14.0)
	else:
		if t and state_t < warn * 0.7:
			face(t.global_position - global_position)
		if not special_done and state_t >= warn:
			special_done = true
			world.shoot(self, 26.0 * damage_mult / 0.55, 0.0, "roca")
	if state_t >= warn + 0.8:
		end_special(rng.randf_range(3.5, 5.5))
	return Vector3.ZERO


func _special_animation() -> void:
	var warn := _warn_time()
	if special == "pisoton":
		model.play("1H_Melee_Attack_Jump_Chop" if state_t > warn - 0.55 else "2H_Melee_Idle", 1.0)
		if state_t < warn:
			show_mark("disco", STOMP)
	else:
		model.play("Throw" if state_t > warn - 0.35 else "2H_Melee_Idle", 1.0)
		if state_t < warn:
			show_mark("franja", 12.0)
	model.overlay(flash_t > 0.0, state_t < warn, special == "pisoton" and state_t < warn, _overlay_extra())
