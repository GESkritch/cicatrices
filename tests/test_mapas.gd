## Etapa 2: 2000 semillas. Camino al jefe, puertas coherentes, 8+ piezas y determinismo.
extends SceneTree

const MapGen = preload("res://src/core/map_gen.gd")


func _init() -> void:
	var errors := 0
	var types := {}
	for i in 2000:
		var map := MapGen.generate("S%d" % i)
		if not MapGen.reachable(map, map["start"], map["boss"]):
			errors += 1
		for c in map["rooms"]:
			types[map["rooms"][c]["type"]] = true
			for d in map["rooms"][c]["doors"]:
				if not map["rooms"].has(c + d) or not map["rooms"][c + d]["doors"].has(-d):
					errors += 1
		if str(map) != str(MapGen.generate("S%d" % i)):
			errors += 1
	print("piezas usadas: ", types.size(), "  errores: ", errors)
	quit(0 if errors == 0 and types.size() >= 8 else 1)
