## Datos raros llegados de la red: se rechazan sin romper nada.
extends SceneTree

const Check = preload("res://src/net/check.gd")
const Run = preload("res://src/world/run.gd")

var run
var frames := 0


func _initialize() -> void:
	run = Run.new()
	root.add_child(run)


func _physics_process(_delta: float) -> bool:
	frames += 1
	if frames < 3:
		return false
	var errors := 0
	if not Check.world({"semilla": "X", "cronica": {}, "enemigos": [], "heroes": []}).is_empty():
		errors += 1
		print("FALLO: acepta un mundo incompleto")
	var good: Dictionary = run._world()
	good["heroes"] = [{}, {}]
	if Check.world(good).is_empty():
		errors += 1
		print("FALLO: rechaza un mundo correcto")
	var states: Dictionary = run.snapshot()
	for f in run.fighters:
		if not Check.fighter(states["f"][f.net_id], f == run.boss):
			errors += 1
			print("FALLO: rechaza un estado correcto de ", f.net_id)
			break
	for bad in [["sonido", []], ["saeta", [1, 2]], ["marca", ["x", Vector3.ZERO, 0.0]], ["aparece", [{}]], ["nada", []]]:
		run.on_event(bad[0], bad[1])
	run.apply_snapshot({"f": {"p0": [1, 2]}, "j": [[1]], "t": 0.0})
	run.apply_snapshot({})
	print("red: %d errores" % errors)
	quit(1 if errors else 0)
	return false
