## Alimaña: rapidísima. Muerde y se aparta un segundo: castígala cuando vuelva a entrar.
extends "res://src/actors/enemy.gd"

const RETREAT := 1.0

var retreat_t := 0.0


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "ataque":
		retreat_t = RETREAT
	elif retreat_t > 0.0 and state == "libre":
		retreat_t -= delta
		face(to, delta, 12.0)
		_react(t, dist)
		if state == "libre":
			var dir := to.normalized()
			var side := dir.cross(Vector3.UP) * strafe
			wish = (side * 0.4 - dir).normalized() * 1.2 if dist < 5.0 else side * 0.6
		return
	super(t, to, dist, delta)
