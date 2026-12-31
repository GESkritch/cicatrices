## Berserker: a media vida enloquece (más rápido, más fuerte y pega más seguido). Acábalo pronto.
extends "res://src/actors/enemy.gd"

const RED := Color(1.0, 0.25, 0.1)

var raged := false


func think(delta: float) -> void:
	super(delta)
	if brain_off or not awake or not is_alive():
		return
	if not raged and hp < max_hp * 0.5:
		_enrage()
	if raged:
		cooldown -= delta * 0.4  # pega todavía más seguido


## No huye: pelea hasta caer.
func _wants_to_flee() -> bool:
	return false


func _enrage() -> void:
	raged = true
	frenzied = true
	base_speed *= 1.3
	damage_mult *= 1.3
	world.float_text(global_position + Vector3(0, 3.0, 0), "¡Enloquece!", RED)
	world.sparks(global_position + Vector3(0, 1.4, 0), RED, 34, 6.0)
	world.sound("aviso")
