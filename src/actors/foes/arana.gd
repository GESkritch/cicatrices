## Araña: escupe telarañas que frenan y muerde con veneno.
extends "res://src/actors/enemy.gd"

const WARN := 0.6

var biting := false


func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	super(enemy_data, enemy_tactics.merged({"bloqueo": 0.0}, true), campaign)
	informer = false
	flee_decided = true
	hit_landed.connect(_on_bite)


func warn_time() -> float:
	return WARN * Levels.warning(stage)


func _strike() -> void:
	biting = true
	super()
	biting = false


func _on_bite(_attacker, victim, result: String, _amount: float) -> void:
	if biting and result in ["golpe", "roto"]:
		victim.poison(4.0, 3.0, self)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist > 3.0 and dist < 12.0 and world.may_shoot(self) and world.clear_line(self, t):
		start_special("telarana")
	else:
		_decide(to, dist, delta)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	var warn := warn_time()
	if t and state_t < warn * 0.8:
		face(t.global_position - global_position)
	if not special_done and state_t >= warn:
		special_done = true
		world.shoot(self, 9.0 * damage_mult / 0.55, 0.0, "red")
	if state_t >= warn + 0.45:
		end_special(rng.randf_range(3.5, 5.0))
		cooldown = minf(cooldown, 0.2)  # va a por la presa enredada
	return Vector3.ZERO


func _special_animation() -> void:
	var warn := warn_time()
	if model.has_method("special_pose"):
		model.set("special_warn", warn)
		model.special_pose(special, state_t)
	model.overlay(flash_t > 0.0, state_t < warn, false, _overlay_extra())
	if state_t < warn:
		show_mark("franja", 9.0)
