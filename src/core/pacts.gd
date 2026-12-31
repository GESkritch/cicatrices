## Pactos de ceniza: se eligen antes de asaltar; hacen todo más duro y pagan más.
extends RefCounted

const UNLOCK := 3  # nivel de campaña desde el que se ofrecen

## id: [nombre, qué hace, ceniza extra]
const DATA := {
	"furia": ["Pacto de la furia", "Los enemigos hacen un 25% más de daño", 0.2],
	"hierro": ["Pacto de hierro", "Los enemigos tienen un 35% más de vida", 0.2],
	"sequia": ["Pacto de sequía", "Un frasco menos y las fuentes no curan", 0.2],
	"rarezas": ["Pacto de las rarezas", "El doble de enemigos con rarezas", 0.25],
	"prisa": ["Pacto de la prisa", "Los enemigos corren y atacan más rápido", 0.2],
	"horda": ["Pacto de la horda", "Dos guardias más en cada sala", 0.3],
	"caza": ["Pacto de la caza", "Una bestia legendaria en cada nivel", 0.25],
	"memoria": ["Pacto de la memoria", "La fortaleza te conoce desde el primer paso", 0.15],
}


static func clean(list) -> Array:
	var out: Array = []
	if list is Array:
		for id in list:
			if id is String and DATA.has(id) and not id in out:
				out.append(id)
	return out


static func bonus(list: Array) -> float:
	var out := 0.0
	for id in list:
		if DATA.has(id):
			out += DATA[id][2]
	return out
