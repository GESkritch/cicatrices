## Datos de las armas. Cambiar aquí los números para ajustar cómo se sienten.
extends RefCounted

const ORDER := ["espada", "martillo", "lanza", "dagas", "hacha", "guadana"]
const BASIC := ["espada", "martillo", "lanza"]  # las que llevan los soldados

## nivel: en qué nivel de campaña se desbloquea para el jugador.
## espalda: multiplicador al golpear por detrás. robo: vida que devuelve cada golpe.
const DATA := {
	"espada": {
		"nombre": "Espada", "nivel": 1, "desc": "Rápida y equilibrada. Tres golpes y buen bloqueo.",
		"dano": 16.0, "coste": 13.0, "alcance": 2.3, "arco": 110.0,
		"preparar": 0.20, "golpe": 0.10, "recuperar": 0.26, "combo": 3,
		"rompe_guardia": false, "firme": false, "empuje": 2.0, "velocidad": 1.0,
		"bloqueo": 0.80, "paso": 3.0, "minimo": 0.0, "espalda": 1.0, "robo": 0.0,
	},
	"martillo": {
		"nombre": "Martillo", "nivel": 1, "desc": "Lento y brutal. Rompe guardias y no se interrumpe.",
		"dano": 40.0, "coste": 30.0, "alcance": 2.6, "arco": 150.0,
		"preparar": 0.62, "golpe": 0.14, "recuperar": 0.55, "combo": 1,
		"rompe_guardia": true, "firme": true, "empuje": 8.0, "velocidad": 0.82,
		"bloqueo": 0.60, "paso": 2.0, "minimo": 0.0, "espalda": 1.0, "robo": 0.0,
	},
	"lanza": {
		"nombre": "Lanza", "nivel": 1, "desc": "Larga y estrecha. Floja si el enemigo está encima.",
		"dano": 19.5, "coste": 17.0, "alcance": 3.7, "arco": 34.0,
		"preparar": 0.28, "golpe": 0.12, "recuperar": 0.42, "combo": 2,
		"rompe_guardia": false, "firme": false, "empuje": 4.0, "velocidad": 0.94,
		"bloqueo": 0.65, "paso": 5.0, "minimo": 1.5, "espalda": 1.0, "robo": 0.0,
	},
	"dagas": {
		"nombre": "Dagas gemelas", "nivel": 3, "desc": "Cuatro cortes veloces. Por la espalda, mucho más daño.",
		"dano": 10.0, "coste": 8.0, "alcance": 1.9, "arco": 100.0,
		"preparar": 0.11, "golpe": 0.08, "recuperar": 0.18, "combo": 4,
		"rompe_guardia": false, "firme": false, "empuje": 1.0, "velocidad": 1.14,
		"bloqueo": 0.50, "paso": 3.6, "minimo": 0.0, "espalda": 1.8, "robo": 0.0,
	},
	"hacha": {
		"nombre": "Hacha de verdugo", "nivel": 6, "desc": "Tajos enormes que barren todo lo de delante. Rompe guardias.",
		"dano": 31.0, "coste": 25.0, "alcance": 2.8, "arco": 210.0,
		"preparar": 0.44, "golpe": 0.15, "recuperar": 0.46, "combo": 2,
		"rompe_guardia": true, "firme": true, "empuje": 6.0, "velocidad": 0.88,
		"bloqueo": 0.55, "paso": 2.6, "minimo": 0.0, "espalda": 1.0, "robo": 0.0,
	},
	"guadana": {
		"nombre": "Guadaña", "nivel": 8, "desc": "Arcos amplios. Cada golpe te devuelve vida.",
		"dano": 21.0, "coste": 18.0, "alcance": 3.1, "arco": 180.0,
		"preparar": 0.32, "golpe": 0.14, "recuperar": 0.36, "combo": 3,
		"rompe_guardia": false, "firme": false, "empuje": 2.5, "velocidad": 0.96,
		"bloqueo": 0.55, "paso": 2.8, "minimo": 0.0, "espalda": 1.0, "robo": 2.5,
	},
}


static func get_data(id: String) -> Dictionary:
	return DATA.get(id, DATA["espada"])


static func unlocked(level: int) -> Array:
	return ORDER.filter(func(id): return DATA[id]["nivel"] <= level)
