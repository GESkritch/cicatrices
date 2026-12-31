## Oso: zarpazos al frente y un rugido que aturde. Los golpes flojos no lo frenan.
extends "res://src/actors/enemy.gd"

const CLAW_WARN := 0.7
const CLAW_AT := 1.7  # a qué distancia cae el zarpazo
const CLAW_RADIUS := 1.9
const ROAR_WARN := 0.9
const ROAR_RADIUS := 6.0

var roar_cd := 3.0


func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	super(enemy_data, enemy_tactics.merged({"bloqueo": 0.0, "esquiva": 0.0}, true), campaign)
	sturdy = true
	informer = false
	flee_decided = true


func turn_speed() -> float:
	return 5.0


func warn_time() -> float:
	return (ROAR_WARN if special == "rugido" else CLAW_WARN) * Levels.warning(stage)


func _unflinching(amount: float) -> bool:
	return special != "" or amount < max_hp * 0.2


func stun(time: float) -> void:
	super(time * 0.7)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	roar_cd -= delta
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	if state != "libre":
		return
	if roar_cd <= 0.0 and dist < ROAR_RADIUS - 0.5 and world.clear_line(self, t):
		roar_cd = rng.randf_range(9.0, 11.0)
		start_special("rugido")
	elif special_cd <= 0.0 and dist < CLAW_AT + CLAW_RADIUS - 0.4 and world.may_attack(self):
		start_special("zarpazo")
	else:
		_decide(to, dist, delta)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	var warn := warn_time()
	if special == "rugido":
		if not special_done and state_t >= warn:
			special_done = true
			_roar()
		if state_t >= warn + 0.7:
			end_special(1.0)
			cooldown = 0.8
		return Vector3.ZERO
	if t and state_t < warn * 0.65:
		face(t.global_position - global_position)
	if not special_done and state_t >= warn:
		special_done = true
		var at := global_position + forward() * CLAW_AT
		world.sparks(at + Vector3(0, 0.3, 0), Color(0.6, 0.45, 0.3), 24, 5.0)
		smite(at, CLAW_RADIUS, 22.0 * damage_mult / 0.55, 11.0, false)
	if state_t >= warn + 0.65:
		end_special(rng.randf_range(2.5, 4.0))
	return Vector3.ZERO


## El rugido hace poco daño, pero aturde a quien no lo esquive.
func _roar() -> void:
	world.shockwave(global_position, ROAR_RADIUS)
	var amount := 6.0 * damage_mult / 0.55
	for p in world.players:
		var to: Vector3 = p.global_position - global_position
		to.y = 0
		if not p.is_alive() or to.length() > ROAR_RADIUS + 0.3:
			continue
		var result: String = p.take_hit(self, amount, {"sin_bloqueo": true, "imparable": true, "empuje": 3.0})
		hit_landed.emit(self, p, result, amount)
		if not result in ["esquivado", "nada"]:
			p.stun(0.8)


func _special_animation() -> void:
	var warn := warn_time()
	if model.has_method("special_pose"):
		model.set("special_warn", warn)
		model.special_pose(special, state_t)
	model.overlay(flash_t > 0.0, state_t < warn, false, _overlay_extra())
	if state_t < warn:
		if special == "rugido":
			show_mark("disco", ROAR_RADIUS)
		else:
			show_mark("disco", CLAW_RADIUS)
			warning_mark.position.z = -CLAW_AT
