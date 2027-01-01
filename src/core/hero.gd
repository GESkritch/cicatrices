## El aspecto del personaje del jugador: piezas, colores y nombre. Se guarda aparte de la crónica.
extends RefCounted

const PATH := "user://personaje.json"

const SOURCES := ["caballero", "barbaro", "picaro", "mago", "encapuchado"]
const SOURCE_NAMES := {"caballero": "Caballero", "barbaro": "Bárbaro", "picaro": "Pícaro", "mago": "Mago", "encapuchado": "Encapuchado"}
const COLORS := {
	"original": Color.WHITE, "azul": Color(0.35, 0.55, 1.0), "rojo": Color(1.0, 0.35, 0.3), "verde": Color(0.45, 0.85, 0.45),
	"oro": Color(1.0, 0.8, 0.3), "morado": Color(0.7, 0.45, 1.0), "negro": Color(0.3, 0.3, 0.34), "rosa": Color(1.0, 0.6, 0.75),
	"turquesa": Color(0.35, 0.9, 0.85), "pardo": Color(0.65, 0.45, 0.3), "plata": Color(0.78, 0.82, 0.9),
	"marfil": Color(0.95, 0.88, 0.7), "granate": Color(0.48, 0.08, 0.16), "cian": Color(0.2, 0.8, 1.0),
}
const HAIR_COLORS := {
	"negro": Color(0.08, 0.07, 0.07), "castaño": Color(0.32, 0.18, 0.08), "rubio": Color(0.95, 0.75, 0.3),
	"pelirrojo": Color(0.75, 0.24, 0.07), "blanco": Color(0.92, 0.92, 0.9), "azul": Color(0.15, 0.4, 0.95),
	"verde": Color(0.15, 0.7, 0.3), "morado": Color(0.55, 0.2, 0.8), "gris": Color(0.4, 0.4, 0.42),
	"plateado": Color(0.72, 0.78, 0.82), "cobre": Color(0.65, 0.32, 0.16), "rosa": Color(0.9, 0.25, 0.55),
}

## [clave, título, opciones]
const OPTIONS := [
	["cabeza", "Cabeza", SOURCES],
	["marca", "Marca facial", ["ninguna", "tajo", "pintura de guerra", "parche"]],
	["ojos", "Color de ojos", ["original", "azul brillante", "rojo brillante", "verde brillante", "oro brillante", "cian brillante", "violeta brillante"]],
	["pelo", "Peinado", ["ninguno", "calvo", "corto", "cresta", "melena", "coleta", "moño", "puntas", "trenza", "rapado", "dos coletas"]],
	["color_pelo", "Color de pelo", ["original", "castaño", "negro", "rubio", "pelirrojo", "blanco", "azul", "verde", "morado", "gris", "plateado", "cobre", "rosa"]],
	["barba", "Barba", ["sin barba", "corta", "larga", "bigote", "trenzada", "perilla"]],
	["casco", "Casco", ["yelmo", "ninguno", "gorro de piel", "sombrero de mago"]],
	["tocado", "Tocado", ["ninguno", "cuernos", "corona", "capucha"]],
	["torso", "Pechera", SOURCES],
	["brazos", "Brazos", SOURCES],
	["piernas", "Piernas y botas", SOURCES],
	["hombreras", "Hombreras", ["ninguna", "redondas", "de púas", "de piel"]],
	["guantes", "Guantes", ["ninguno", "cuero", "metal", "piel"]],
	["fajin", "Cinturón o fajín", ["ninguno", "cuero", "rojo", "azul", "oro", "morado"]],
	["emblema", "Emblema del pecho", ["ninguno", "sol", "runa", "cráneo", "estrella"]],
	["capa", "Capa", ["caballero", "barbaro", "picaro", "mago", "ninguna"]],
	["color_armadura", "Color de armadura", ["original", "azul", "rojo", "verde", "oro", "morado", "negro", "rosa", "turquesa", "pardo", "plata", "marfil", "granate", "cian"]],
	["color_capa", "Color de capa", ["original", "azul", "rojo", "verde", "oro", "morado", "negro", "rosa", "turquesa", "pardo", "plata", "marfil", "granate", "cian"]],
	["color_botas", "Color de piernas y botas", ["original", "azul", "rojo", "verde", "oro", "morado", "negro", "rosa", "turquesa", "pardo", "plata", "marfil", "granate", "cian"]],
	["color_detalles", "Color de detalles", ["original", "oro", "plata", "rojo", "azul", "verde", "negro", "cian", "granate", "marfil"]],
	["escudo", "Escudo", ["redondo", "insignia", "rectangular", "de pinchos", "ninguno"]],
	["color_escudo", "Color del escudo", ["original", "azul", "rojo", "verde", "oro", "morado", "negro", "rosa", "turquesa", "pardo", "plata"]],
	["espalda", "Accesorio de espalda", ["ninguno", "carcaj", "antorcha", "estandarte"]],
	["talla", "Complexión", ["normal", "menuda", "robusta", "alta"]],
	["altura", "Altura", ["original", "baja", "alta", "muy alta"]],
	["anchura", "Anchura", ["original", "delgada", "ancha", "musculosa"]],
]


## Aspectos ya armados: se eligen de un toque y después se cambia lo que se quiera.
## Solo se apunta lo que difiere del aspecto de fábrica.
const PRESETS := {
	"Caballero": {},
	"Asesino": {"cabeza": "encapuchado", "casco": "ninguno", "torso": "encapuchado", "brazos": "picaro", "piernas": "picaro",
		"capa": "picaro", "color_capa": "negro", "color_armadura": "negro", "color_botas": "negro", "ojos": "rojo brillante",
		"tocado": "capucha", "guantes": "cuero", "fajin": "rojo", "escudo": "ninguno", "anchura": "delgada"},
	"Brujo": {"cabeza": "mago", "casco": "sombrero de mago", "color_detalles": "negro", "torso": "mago", "brazos": "mago",
		"piernas": "mago", "capa": "mago", "color_capa": "morado", "color_armadura": "morado", "color_botas": "negro",
		"barba": "larga", "color_pelo": "plateado", "ojos": "violeta brillante", "emblema": "runa", "escudo": "ninguno"},
	"Bárbaro": {"cabeza": "barbaro", "casco": "gorro de piel", "torso": "barbaro", "brazos": "barbaro", "piernas": "barbaro",
		"capa": "ninguna", "barba": "trenzada", "color_pelo": "pelirrojo", "marca": "pintura de guerra", "hombreras": "de piel",
		"escudo": "redondo", "talla": "robusta", "anchura": "musculosa"},
	"Paladín": {"casco": "yelmo", "color_detalles": "oro", "color_armadura": "marfil", "color_botas": "oro",
		"color_capa": "azul", "color_escudo": "oro", "escudo": "insignia", "emblema": "sol", "hombreras": "redondas",
		"fajin": "oro", "guantes": "metal"},
	"Cazador": {"cabeza": "picaro", "casco": "ninguno", "torso": "picaro", "brazos": "picaro", "piernas": "picaro",
		"capa": "picaro", "color_capa": "verde", "color_armadura": "pardo", "color_botas": "pardo", "pelo": "coleta",
		"color_pelo": "castaño", "tocado": "capucha", "espalda": "carcaj", "guantes": "cuero", "fajin": "cuero",
		"escudo": "ninguno"},
	"Caballero negro": {"casco": "yelmo", "color_detalles": "negro", "color_armadura": "negro", "color_botas": "negro",
		"color_capa": "granate", "color_escudo": "negro", "escudo": "de pinchos", "hombreras": "de púas",
		"ojos": "rojo brillante", "emblema": "cráneo", "talla": "robusta"},
	"Rey": {"casco": "ninguno", "tocado": "corona", "color_detalles": "oro", "barba": "larga", "color_pelo": "blanco",
		"color_armadura": "granate", "color_capa": "rojo", "color_botas": "oro", "color_escudo": "oro", "escudo": "insignia",
		"emblema": "estrella", "fajin": "oro", "hombreras": "de piel", "anchura": "ancha"},
	"Pirata": {"cabeza": "picaro", "casco": "ninguno", "pelo": "melena", "color_pelo": "negro", "marca": "parche",
		"barba": "bigote", "torso": "picaro", "brazos": "barbaro", "piernas": "mago", "capa": "ninguna",
		"color_armadura": "granate", "color_botas": "negro", "fajin": "rojo", "escudo": "ninguno", "guantes": "cuero"},
	"Nigromante": {"cabeza": "mago", "casco": "ninguno", "pelo": "calvo", "tocado": "capucha", "torso": "mago",
		"brazos": "mago", "piernas": "mago", "capa": "mago", "color_capa": "negro", "color_armadura": "negro",
		"color_botas": "negro", "ojos": "verde brillante", "emblema": "cráneo", "escudo": "ninguno", "anchura": "delgada",
		"altura": "alta"},
	"Guerrera": {"cabeza": "picaro", "casco": "ninguno", "pelo": "trenza", "color_pelo": "rubio", "marca": "pintura de guerra",
		"torso": "caballero", "brazos": "barbaro", "piernas": "caballero", "color_armadura": "turquesa",
		"color_capa": "turquesa", "color_escudo": "turquesa", "escudo": "rectangular", "hombreras": "redondas"},
}


## El aspecto predeterminado completo, conservando el nombre.
static func preset(id: String, current_name := "Viajero") -> Dictionary:
	var out := defaults()
	out.merge(PRESETS.get(id, {}), true)
	out["nombre"] = current_name
	return clean(out)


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
