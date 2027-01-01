## Lo que sueltan algunos enemigos: un orbe verde (vida) o naranja (Furia) que va hacia quien esté cerca.
## En los PC de los invitados solo se ve; lo que da lo aplica el anfitrión.
extends Node3D

const Body = preload("res://src/actors/body.gd")

var run
var fury := false
var life := 0.0


func _ready() -> void:
	var color := Color(1.0, 0.6, 0.1) if fury else Color(0.25, 1.0, 0.45)
	var mesh := SphereMesh.new()
	mesh.radius = 0.17
	mesh.height = 0.34
	var ball := MeshInstance3D.new()
	ball.mesh = mesh
	ball.material_override = Body.material(color, 2.2)
	add_child(ball)


func _physics_process(delta: float) -> void:
	life += delta
	if life > 12.0:
		queue_free()
		return
	var taker = null
	var best := 9.0 if life < 6.0 else 99.0  # al rato, van solos
	for p in run.players:
		var far: float = global_position.distance_to(p.global_position)
		if p.is_alive() and far < best:
			best = far
			taker = p
	if life < 0.5 or not taker:
		position.y = 0.9 + sin(life * 5.0) * 0.15
		return
	var to: Vector3 = taker.global_position + Vector3(0, 1.0, 0) - global_position
	if to.length() < 0.6:
		if not run.client:
			if fury:
				taker.abilities.gain(18.0)
			else:
				taker.heal(taker.max_hp * 0.07)
		queue_free()
		return
	global_position += to.normalized() * minf(to.length(), (5.0 + life * 7.0) * delta)
