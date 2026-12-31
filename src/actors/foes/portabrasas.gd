## Portabrasas: corre hacia ti y estalla. Si muere antes, estalla igual, también entre los suyos.
extends "res://src/actors/enemy.gd"

const FUSE := 0.95
const RADIUS := 3.2

var exploded := false


func _behave(_t, to: Vector3, dist: float, delta: float) -> void:
	if state != "libre":
		return
	face(to, delta, 12.0)
	if dist < 2.2:
		start_special("explosion")
	else:
		wish = to.normalized()


func _blast_damage() -> float:
	return 34.0 * damage_mult / 0.55


func _special(_delta: float) -> Vector3:
	if state_t >= FUSE and not exploded:
		exploded = true
		world.zone(global_position, RADIUS, 0.0, _blast_damage(), true)
		hp = 0.0
		die(null)
	return Vector3.ZERO


func die(killer) -> void:
	if not puppet and not exploded:
		exploded = true
		world.zone(global_position, RADIUS - 0.2, 0.55, _blast_damage() * 0.8, true)
	if model:
		model.scale = Vector3.ONE
	super(killer)


func _special_animation() -> void:
	model.play("Cheer", 1.5)
	model.scale = Vector3.ONE * (1.0 + state_t * 0.3)
	model.overlay(flash_t > 0.0, fmod(state_t, 0.2) < 0.12)
	show_mark("disco", RADIUS)
