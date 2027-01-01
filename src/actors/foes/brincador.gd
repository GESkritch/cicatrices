## Brincador: tres saltos seguidos, cada vez donde estás. Esquiva los tres.
extends "res://src/actors/enemy.gd"

const HOP := 0.75
const RADIUS := 2.2

var hops := 0
var from := Vector3.ZERO
var land := Vector3.ZERO


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist < 12.0 and world.may_attack(self) and world.clear_line(self, t):
		start_special("brincos")
	else:
		_decide(to, dist, delta)


func _special(delta: float) -> Vector3:
	var t = target_fighter()
	var hop := HOP * maxf(Levels.warning(stage), 0.9)
	var step := int(state_t / hop)
	if t and step < 3 and (step >= hops or not special_done):
		special_done = true
		hops = step + 1
		land = world.safe_point(global_position, t.global_position)
		world.zone(land, RADIUS, hop * 0.9, 17.0 * damage_mult / 0.55, false, net_id)
	if state_t >= hop * 3.0 + 0.6:
		hops = 0
		end_special(rng.randf_range(3.5, 5.0))
	if step >= 3:
		return Vector3.ZERO
	var left := maxf(hop * (step + 1) - state_t, delta)
	var way := land - global_position
	way.y = 0
	return way / left


func _special_animation() -> void:
	model.play("Jump_Full_Short", 1.0)
	model.overlay(flash_t > 0.0, false, false, _overlay_extra())


func end_special(wait: float) -> void:
	hops = 0
	super(wait)
