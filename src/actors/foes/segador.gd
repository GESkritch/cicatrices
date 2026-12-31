## Segador: marca un círculo y gira con la guadaña avanzando. Aléjate hasta que pare (o cúbrete).
extends "res://src/actors/enemy.gd"

const WARN := 0.7
const SPIN := 1.6
const BEAT := 0.4
const RADIUS := 3.0

var beats := 0


func warn_time() -> float:
	return WARN * Levels.warning(stage)


## Mientras gira, los golpes normales no lo frenan.
func _unflinching(amount: float) -> bool:
	return special == "giro" or super(amount)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	set_block(block_hold > 0.0)
	if special_cd <= 0.0 and dist < 4.5 and world.may_attack(self):
		beats = 0
		start_special("giro")
	else:
		_decide(to, dist, delta)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	var warn := warn_time()
	if state_t < warn:
		if t:
			face(t.global_position - global_position)
		return Vector3.ZERO
	var spun := state_t - warn
	if spun >= SPIN:
		if spun >= SPIN + 0.8:  # mareado: el momento de castigarlo
			end_special(rng.randf_range(5.0, 7.0))
			cooldown = 0.4
		return Vector3.ZERO
	if beats < int(round(SPIN / BEAT)) and spun >= beats * BEAT:
		beats += 1
		_reap()
	if not t or special != "giro":
		return Vector3.ZERO
	var to: Vector3 = t.global_position - global_position
	to.y = 0
	if to.length() < 0.9:
		return Vector3.ZERO
	return to.normalized() * base_speed * (0.6 if slow_t > 0.0 else 1.0) * 0.85


## Se puede bloquear. No hace retroceder del susto: un corte no asegura el siguiente.
func _reap() -> void:
	for p in world.players:
		var to: Vector3 = p.global_position - global_position
		to.y = 0
		if special != "giro" or not p.is_alive() or to.length() > RADIUS + 0.3:
			continue
		var amount := 11.0 * damage_mult / 0.55
		var was: bool = p.sturdy
		p.sturdy = true
		var result: String = p.take_hit(self, amount, {"empuje": 6.0})
		p.sturdy = was
		hit_landed.emit(self, p, result, amount)


func _special_animation() -> void:
	var warn := warn_time()
	var spinning := state_t >= warn and state_t < warn + SPIN
	model.play("2H_Melee_Attack_Spinning" if spinning else "2H_Melee_Idle", 1.0)
	model.overlay(flash_t > 0.0, state_t < warn + SPIN, false, _overlay_extra())
	if state_t < warn + SPIN:
		show_mark("disco", RADIUS)
