## Cada oficio y cada rareza, solo contra el jugador quieto, llega a herirlo.
extends "res://tests/test_niveles.gd"


func _go() -> void:
	await _jobs()
	DirAccess.remove_absolute("user://prueba_niveles.json")
	print("duelos: %d errores" % errors)
	quit(1 if errors else 0)
