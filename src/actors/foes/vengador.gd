## Vengador: cada compañero que cae a su lado lo cura y lo vuelve más fuerte. Mátalo primero.
extends "res://src/actors/enemy.gd"

const NEAR := 11.0

var fallen := {}
var avenged := 0


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	for f in world.fighters:
		if f != self and f.team == team and not f.is_alive() and not fallen.has(f) and avenged < 4 \
				and f.global_position.distance_to(global_position) < NEAR:
			fallen[f] = true
			avenged += 1
			hp = minf(max_hp, hp + max_hp * 0.25)
			damage_mult *= 1.18
			base_speed *= 1.07
			model.scale *= 1.08
			world.sparks(global_position + Vector3(0, 1.4, 0), Color(1.0, 0.1, 0.1), 30, 5.0)
	super(t, to, dist, delta)
