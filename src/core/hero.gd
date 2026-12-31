## El aspecto del personaje del jugador: piezas, colores y nombre. Se guarda aparte de la crónica.
extends RefCounted

const PATH := "user://personaje.json"

const SOURCES := ["caballero", "barbaro", "picaro", "mago", "encapuchado"]
const SOURCE_NAMES := {"caballero": "Caballero", "barbaro": "Bárbaro", "picaro": "Pícaro", "mago": "Mago", "encapuchado": "Encapuchado"}
const COLORS := {
	"original": Color.WHITE, "azul": Color(0.35, 0.55, 1.0), "rojo": Color(1.0, 0.35, 0.3), "verde": Color(0.45, 0.85, 0.45),
	"oro": Color(1.0, 0.8, 0.3), "morado": Color(0.7, 0.45, 1.0), "negro": Color(0.3, 0.3, 0.34), "rosa": Color(1.0, 0.6, 0.75),
	"turquesa": Color(0.35, 0.9, 0.85), "pardo": Color(0.65, 0.45, 0.3),
}
const HAIR_COLORS := {
	"negro": Color(0.08, 0.07, 0.07), "castaño": Color(0.32, 0.18, 0.08), "rubio": Color(0.95, 0.75, 0.3),
	"pelirrojo": Color(0.75, 0.24, 0.07), "blanco": Color(0.92, 0.92, 0.9), "azul": Color(0.15, 0.4, 0.95),
	"verde": Color(0.15, 0.7, 0.3), "morado": Color(0.55, 0.2, 0.8),
}

## [clave, título, opciones]
const OPTIONS := [
	["cabeza", "Cabeza", SOURCES],
	["pelo", "Peinado", ["ninguno", "corto", "cresta", "melena", "coleta", "moño", "puntas"]],
	["color_pelo", "Color de pelo", ["castaño", "negro", "rubio", "pelirrojo", "blanco", "azul", "verde", "morado"]],
	["barba", "Barba", ["sin barba", "corta", "larga", "bigote"]],
	["casco", "Casco", ["yelmo", "ninguno", "gorro de piel", "sombrero de mago"]],
	["torso", "Pechera", SOURCES],
	["brazos", "Brazos", SOURCES],
	["piernas", "Piernas y botas", SOURCES],
	["capa", "Capa", ["caballero", "barbaro", "picaro", "mago", "ninguna"]],
	["color_armadura", "Color de armadura", ["original", "azul", "rojo", "verde", "oro", "morado", "negro", "rosa", "turquesa", "pardo"]],
	["color_capa", "Color de capa", ["azul", "original", "rojo", "verde", "oro", "morado", "negro", "rosa", "turquesa", "pardo"]],
	["color_botas", "Color de botas", ["original", "azul", "rojo", "verde", "oro", "morado", "negro", "rosa", "turquesa", "pardo"]],
	["escudo", "Escudo", ["redondo", "insignia", "rectangular", "de pinchos", "ninguno"]],
	["talla", "Complexión", ["normal", "menuda", "robusta", "alta"]],
]


static func defaults() -> Dictionary:
	var out := {"nombre": "Viajero"}
	for o in OPTIONS:
		out[o[0]] = o[2][0]
	out["cabeza"] = "caballero"
	out["torso"] = "caballero"
	out["brazos"] = "caballero"
	out["piernas"] = "caballero"
	return out


## Deja solo valores conocidos: el archivo o el amigo pueden traer cualquier cosa.
static func clean(data) -> Dictionary:
	var out := defaults()
	if not data is Dictionary:
		return out
	for o in OPTIONS:
		if data.get(o[0]) in o[2]:
			out[o[0]] = data[o[0]]
	var name := str(data.get("nombre", "")).strip_edges().left(18)
	if name != "":
		out["nombre"] = name
	return out


static func label(value: String) -> String:
	return SOURCE_NAMES.get(value, value.capitalize())


static func random(rng: RandomNumberGenerator) -> Dictionary:
	var out := defaults()
	for o in OPTIONS:
		out[o[0]] = o[2][rng.randi_range(0, o[2].size() - 1)]
	return out


static func load_hero(path := PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return defaults()
	return clean(JSON.parse_string(FileAccess.get_file_as_string(path)))


static func save_hero(data: Dictionary, path := PATH) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))
