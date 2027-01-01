## Cada nivel cambia de zona y el elemento que ahí hace falta es distinto del que resisten.
extends SceneTree

const Levels = preload("res://src/core/levels.gd")

var errors := 0


func _initialize() -> void:
	var names := {}
	for level in range(1, Levels.THEMES.size() + 1):
		var zone: Dictionary = Levels.theme(level)
		names[zone["nombre"]] = true
		_check(zone["estilo"] >= 0 and zone["estilo"] < 6, "estilo fuera de rango en " + str(zone["nombre"]))
		_check((zone["resiste"] == "") == (zone["teme"] == ""), "zona a medias: " + str(zone["nombre"]))
		_check(zone["resiste"] == "" or zone["resiste"] != zone["teme"], "resiste y teme lo mismo: " + str(zone["nombre"]))
	_check(names.size() == Levels.THEMES.size(), "zonas repetidas antes de dar la vuelta")
	_check(names.size() >= 50, "faltan niveles únicos")
	var looks := {}
	for zone in Levels.THEMES:
		looks["%s %s %s" % [zone["adorno"], zone["aire"], zone["suelo"]]] = true
		_check(zone["peligro"] in ["", "rayos", "fuego", "escarcha", "veneno"], "peligro desconocido en " + str(zone["nombre"]))
	_check(looks.size() == Levels.THEMES.size(), "dos niveles se ven igual")
	print("zonas: %d errores (%d zonas)" % [errors, names.size()])
	quit(1 if errors else 0)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)
