## Serpiente: se mantiene a unos pasos y ataca con un latigazo que envenena.
extends "res://src/actors/enemy.gd"

const WARN := 0.6
const LENGTH := 5.0
const HALF := 0.9  # medio ancho de la franja


func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	super(enemy_data, enemy_tactics.merged({"bloqueo": 0.0}, true), campaign)
	informer = false
	flee_decided = true


func warn_time() -> float:
	return WARN * Levels.warning(stage)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist < LENGTH and world.may_attack(self) and world.clear_line(self, t):
		start_special("latigazo")
	elif dist < 2.0 and cooldown <= 0.0:  # acorralada, muerde
		_decide(to, dist, delta)
	else:
		keep_distance(to, dist, 3.0, 5.0)
		if dist >= 3.0 and dist <= 5.0:
			wish *= 1.7


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	var warn := warn_time()
	if t and state_t < warn * 0.7:
		face(t.global_position - global_position)
	if not special_done and state_t >= warn + 0.08:
		special_done = true
		_lash()
	if state_t >= warn + 0.7:
		end_special(rng.randf_range(2.2, 3.4))
	return Vector3.ZERO


## Golpea todo lo que haya en la franja de delante; se puede bloquear y desviar.
func _lash() -> void:
	var ahead := forward()
	var amount := 16.0 * damage_mult / 0.55
	for p in world.players:
		var to: Vector3 = p.global_position - global_position
		to.y = 0
		var along := ahead.dot(to)
		if not p.is_alive() or along < -0.3 or along > LENGTH + 0.3 or (to - ahead * along).length() > HALF + 0.3:
			continue
		var result: String = p.take_hit(self, amount, {"empuje": 4.0})
		hit_landed.emit(self, p, result, amount)
		if result in ["golpe", "roto"]:
			p.poison(4.0, 3.0, self)


func _special_animation() -> void:
	var warn := warn_time()
	if model.has_method("special_pose"):
		model.set("special_warn", warn)
		model.special_pose(special, state_t)
	model.overlay(flash_t > 0.0, state_t < warn, false, _overlay_extra())
	if state_t < warn:
		show_mark("franja", LENGTH)
