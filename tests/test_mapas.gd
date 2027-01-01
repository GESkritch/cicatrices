## Etapa 2: 2000 semillas. Camino al jefe, puertas coherentes, 8+ piezas y determinismo.
extends SceneTree

const MapGen = preload("res://src/core/map_gen.gd")


func _init() -> void:
	var errors := 0
	var types := {}
	var secrets := 0
	for i in 2000:
		var map := MapGen.generate("S%d" % i)
		if not MapGen.reachable(map, map["start"], map["boss"]):
			errors += 1
		for c in map["rooms"]:
			types[map["rooms"][c]["type"]] = true
			for d in map["rooms"][c]["doors"]:
				if not map["rooms"].has(c + d) or not map["rooms"][c + d]["doors"].has(-d):
					errors += 1
		if map.has("secret"):  # la sala oculta queda fuera del mapa normal y pegada a una sala de verdad
			secrets += 1
			var hidden: Dictionary = map["secret"]
			if map["rooms"].has(hidden["cell"]) or not map["rooms"].has(hidden["from"]) or hidden["from"] + hidden["dir"] != hidden["cell"]:
				errors += 1
		if str(map) != str(MapGen.generate("S%d" % i)):
			errors += 1
	print("piezas usadas: ", types.size(), "  errores: ", errors)
	print("mapas con sala oculta: ", secrets)
	quit(0 if errors == 0 and types.size() >= 8 and secrets > 400 and secrets < 1200 else 1)
