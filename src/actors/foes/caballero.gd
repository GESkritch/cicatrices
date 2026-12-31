## Caballero oscuro: se cubre, esquiva y acorta distancias de un salto.
extends "res://src/actors/enemy.gd"

const WARN := 0.65

var course := Vector3.FORWARD


func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	super(enemy_data, enemy_tactics.merged({
		"bloqueo": float(enemy_tactics["bloqueo"]) + 0.25, "esquiva": float(enemy_tactics["esquiva"]) + 0.15}, true), campaign)


func _unflinching(amount: float) -> bool:
	return special != "" or amount < max_hp * 0.12


func stun(time: float) -> void:
	interrupt()
	super(time * 0.7)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, 9.0)
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist > 3.5 and dist < 11.0 and world.clear_line(self, t):
		start_special("carga")
	else:
		set_block(block_hold > 0.0)
		_decide(to, dist, delta)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	if state_t < WARN:
		if t:
			face(t.global_position - global_position)
			course = forward()
		return Vector3.ZERO
	var close: bool = t and global_position.distance_to(t.global_position) < 2.2
	if close or state_t >= WARN + 0.5:
		end_special(rng.randf_range(4.0, 6.0))
		try_attack()
		queued = true
		cooldown = 1.4
		return Vector3.ZERO
	return course * 17.0


func _special_animation() -> void:
	model.play("2H_Melee_Attack_Stab" if state_t > WARN else "2H_Melee_Idle", 0.6)
	model.overlay(flash_t > 0.0, state_t < WARN)
	if state_t < WARN:
		show_mark("franja", 8.0)
