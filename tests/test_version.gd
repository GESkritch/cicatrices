## Comparación de versiones del actualizador.
extends SceneTree

const Updater = preload("res://src/ui/updater.gd")


func _initialize() -> void:
	var cases := [["v1.1", "1.0", true], ["v1.0", "1.0", false], ["v1.10", "1.9", true],
		["v1.0", "1.1", false], ["v2", "1.9.9", true], ["v1.1.1", "1.1", true]]
	var errors := 0
	for c in cases:
		if Updater.is_newer(c[0], c[1]) != c[2]:
			errors += 1
			print("FALLO: ", c)
	print("versiones: %d errores" % errors)
	quit(1 if errors else 0)
