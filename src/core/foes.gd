## Los tipos de enemigo y sus rarezas ("afijos"). Lógica pura.
extends RefCounted

## nivel: desde cuándo aparece. vida/dano/vel: multiplicadores sobre un soldado. peso: cuánto sale.
const DATA := {
	"soldado": {"nombre": "Soldado", "nivel": 1, "vida": 1.0, "dano": 1.0, "vel": 1.0, "peso": 10, "cuerpo": "", "ceniza": 3,
		"consejo": "Brilla en rojo antes de pegar."},
	"ballestero": {"nombre": "Ballestero", "nivel": 2, "vida": 0.85, "dano": 1.0, "vel": 1.0, "peso": 5, "cuerpo": "enjuto", "ceniza": 4,
		"consejo": "Dispara desde lejos: muévete a un lado, esquiva o desvía la saeta."},
	"escudero": {"nombre": "Escudero", "nivel": 3, "vida": 1.4, "dano": 0.9, "vel": 0.85, "peso": 4, "cuerpo": "fornido", "ceniza": 6,
		"consejo": "Su escudo para casi todo: rodéalo, usa habilidades o rómpelo con un golpe pesado."},
	"asesino": {"nombre": "Asesino", "nivel": 4, "vida": 0.75, "dano": 1.1, "vel": 1.3, "peso": 4, "cuerpo": "enjuto", "ceniza": 6,
		"consejo": "Salta a tu espalda: cuando brille, esquiva."},
	"portabrasas": {"nombre": "Portabrasas", "nivel": 5, "vida": 0.55, "dano": 1.6, "vel": 1.25, "peso": 3, "cuerpo": "enjuto", "ceniza": 5,
		"consejo": "Explota al acercarse. Mátalo de lejos... o en medio de los suyos."},
	"bruto": {"nombre": "Verdugo", "nivel": 6, "vida": 2.6, "dano": 1.3, "vel": 0.85, "peso": 2, "cuerpo": "mole", "ceniza": 12,
		"consejo": "Embiste en línea recta: apártate y que choque con la pared."},
	"hechicero": {"nombre": "Hechicero", "nivel": 7, "vida": 0.85, "dano": 1.1, "vel": 0.9, "peso": 3, "cuerpo": "enjuto", "ceniza": 8,
		"consejo": "Marca el suelo bajo tus pies. Acércate antes de que vuelva a parpadear."},
	"chaman": {"nombre": "Chamán", "nivel": 8, "vida": 1.1, "dano": 0.8, "vel": 0.95, "peso": 2, "cuerpo": "fornido", "ceniza": 9,
		"consejo": "Cura a los suyos: derríbalo primero."},
	"nigromante": {"nombre": "Nigromante", "nivel": 9, "vida": 1.2, "dano": 0.9, "vel": 0.9, "peso": 2, "cuerpo": "enjuto", "ceniza": 12,
		"consejo": "Levanta esqueletos. Si él cae, ellos caen."},
	"caballero": {"nombre": "Caballero oscuro", "nivel": 10, "vida": 3.0, "dano": 1.2, "vel": 1.0, "peso": 2, "cuerpo": "fornido", "ceniza": 16,
		"consejo": "Sabe cubrirse, esquivar y embestir: desvía sus golpes."},
}

const AFFIXES := {
	"ardiente": {"nombre": "ardiente", "color": Color(1.0, 0.45, 0.08), "efecto": "estalla al morir"},
	"vampirico": {"nombre": "vampírico", "color": Color(0.85, 0.05, 0.25), "efecto": "se cura al herirte"},
	"acorazado": {"nombre": "acorazado", "color": Color(0.7, 0.75, 0.85), "efecto": "resiste y no retrocede"},
	"veloz": {"nombre": "veloz", "color": Color(0.35, 0.95, 0.9), "efecto": "se mueve y pega antes"},
	"gigante": {"nombre": "gigante", "color": Color(0.95, 0.8, 0.2), "efecto": "enorme y brutal"},
	"gelido": {"nombre": "gélido", "color": Color(0.35, 0.55, 1.0), "efecto": "sus golpes te frenan"},
}


static func unlocked(level: int) -> Array:
	return DATA.keys().filter(func(id): return DATA[id]["nivel"] <= level)


## El tipo que se estrena en este nivel (o "" si ninguno).
static func newest(level: int) -> String:
	for id in DATA:
		if DATA[id]["nivel"] == level and level > 1:
			return id
	return ""


## Elige un tipo según su peso; el recién estrenado sale el doble.
static func pick(r: RandomNumberGenerator, level: int) -> String:
	var pool := unlocked(level)
	var total := 0
	for id in pool:
		total += int(DATA[id]["peso"]) * (2 if id == newest(level) else 1)
	var roll := r.randi_range(1, total)
	for id in pool:
		roll -= int(DATA[id]["peso"]) * (2 if id == newest(level) else 1)
		if roll <= 0:
			return id
	return "soldado"


static func pick_affixes(r: RandomNumberGenerator, amount: int) -> Array:
	var pool: Array = AFFIXES.keys()
	var out: Array = []
	for i in mini(amount, pool.size()):
		out.append(pool.pop_at(r.randi_range(0, pool.size() - 1)))
	return out
