## Datos de las armas. Cambiar aquí los números para ajustar cómo se sienten.
## Los golpes fuertes y cargados de cada una están en moves.gd.
extends RefCounted

const ORDER := ["espada", "martillo", "lanza", "dagas", "mandoble", "hacha", "ballesta", "guadana",
	"mayal", "estoque", "guanteletes", "alabarda", "baculo", "sable"]
const BASIC := ["espada", "martillo", "lanza"]  # las que llevan los soldados
## Bajas con un arma para cada rango de maestría; cada rango da +2,5% de daño con ella.
const MASTERY := [15, 40, 90, 180, 320]

## nivel: en qué nivel de campaña se desbloquea para el jugador.
## espalda: multiplicador al golpear por detrás. robo: vida que devuelve cada golpe.
## proyectil: "" = cuerpo a cuerpo; "saeta" o "brasa" = dispara. salta_escudo: ignora el escudo.
const DATA := {
	"espada": {
		"nombre": "Espada", "nivel": 1, "desc": "Espada y escudo. Tras bloquear o desviar, tu siguiente golpe es un escudazo que aturde y pega un 70% más.",
		"dano": 16.0, "coste": 13.0, "alcance": 2.3, "arco": 110.0,
		"preparar": 0.20, "golpe": 0.10, "recuperar": 0.26, "combo": 3,
		"rompe_guardia": false, "firme": false, "empuje": 2.0, "velocidad": 1.0,
		"bloqueo": 0.9, "paso": 3.0, "minimo": 0.0, "espalda": 1.0, "robo": 0.0,
	},
	"martillo": {
		"nombre": "Martillo", "nivel": 1, "desc": "Lento y brutal, rompe guardias. Cada golpe marea: al tercero dejas al enemigo aturdido.",
		"dano": 40.0, "coste": 30.0, "alcance": 2.6, "arco": 150.0,
		"preparar": 0.62, "golpe": 0.14, "recuperar": 0.55, "combo": 1,
		"rompe_guardia": true, "firme": true, "empuje": 8.0, "velocidad": 0.82,
		"bloqueo": 0.60, "paso": 2.0, "minimo": 0.0, "espalda": 1.0, "robo": 0.0,
	},
	"lanza": {
		"nombre": "Lanza", "nivel": 1, "desc": "Punta certera: pinchando desde lejos pegas un 35% más. Floja si el enemigo está encima.",
		"dano": 19.0, "coste": 17.0, "alcance": 3.7, "arco": 34.0,
		"preparar": 0.28, "golpe": 0.12, "recuperar": 0.42, "combo": 2,
		"rompe_guardia": false, "firme": false, "empuje": 4.0, "velocidad": 0.94,
		"bloqueo": 0.65, "paso": 5.0, "minimo": 1.5, "espalda": 1.0, "robo": 0.0,
	},
	"dagas": {
		"nombre": "Dagas gemelas", "nivel": 3, "desc": "Frenesí: cada corte suma daño (hasta +40%). Se pierde si te golpean. Letales por la espalda.",
		"dano": 9.3, "coste": 8.0, "alcance": 1.9, "arco": 100.0,
		"preparar": 0.11, "golpe": 0.08, "recuperar": 0.18, "combo": 4,
		"rompe_guardia": false, "firme": false, "empuje": 1.0, "velocidad": 1.14,
		"bloqueo": 0.50, "paso": 3.6, "minimo": 0.0, "espalda": 1.8, "robo": 0.0,
	},
	"mandoble": {
		"nombre": "Mandoble", "nivel": 4, "desc": "Peso demoledor: tajos enormes que lanzan lejos; el remate y los golpes fuertes derriban.",
		"dano": 27.0, "coste": 23.0, "alcance": 3.1, "arco": 170.0,
		"preparar": 0.40, "golpe": 0.14, "recuperar": 0.40, "combo": 2,
		"rompe_guardia": false, "firme": true, "empuje": 10.0, "velocidad": 0.9,
		"bloqueo": 0.85, "paso": 3.0, "minimo": 0.0, "espalda": 1.0, "robo": 0.0,
	},
	"hacha": {
		"nombre": "Hacha de verdugo", "nivel": 6, "desc": "Verdugo: cuanta menos vida le quede, más duele (hasta +50%). Rompe guardias.",
		"dano": 28.0, "coste": 25.0, "alcance": 2.8, "arco": 210.0,
		"preparar": 0.44, "golpe": 0.15, "recuperar": 0.46, "combo": 2,
		"rompe_guardia": true, "firme": true, "empuje": 6.0, "velocidad": 0.88,
		"bloqueo": 0.55, "paso": 2.6, "minimo": 0.0, "espalda": 1.0, "robo": 0.0,
	},
	"ballesta": {
		"nombre": "Ballesta", "nivel": 7, "desc": "Tiro largo: cuanto más lejos esté el blanco, más daño (hasta +50%).",
		"dano": 17.0, "coste": 15.0, "alcance": 14.0, "arco": 30.0,
		"preparar": 0.34, "golpe": 0.05, "recuperar": 0.46, "combo": 1,
		"rompe_guardia": false, "firme": false, "empuje": 3.0, "velocidad": 0.95,
		"bloqueo": 0.30, "paso": 0.0, "minimo": 0.0, "espalda": 1.3, "robo": 0.0, "proyectil": "saeta",
	},
	"guadana": {
		"nombre": "Guadaña", "nivel": 8, "desc": "Segadora: cada golpe te devuelve vida, y rematar devuelve más.",
		"dano": 21.0, "coste": 18.0, "alcance": 3.1, "arco": 180.0,
		"preparar": 0.32, "golpe": 0.14, "recuperar": 0.36, "combo": 3,
		"rompe_guardia": false, "firme": false, "empuje": 2.5, "velocidad": 0.96,
		"bloqueo": 0.55, "paso": 2.8, "minimo": 0.0, "espalda": 1.0, "robo": 2.5,
	},
	"mayal": {
		"nombre": "Mayal", "nivel": 10, "desc": "Cadena: la bola salta los escudos y alcanza a un segundo enemigo cercano.",
		"dano": 27.0, "coste": 21.0, "alcance": 2.9, "arco": 140.0,
		"preparar": 0.42, "golpe": 0.16, "recuperar": 0.40, "combo": 2,
		"rompe_guardia": true, "firme": false, "empuje": 5.0, "velocidad": 0.94,
		"bloqueo": 0.55, "paso": 2.4, "minimo": 0.0, "espalda": 1.0, "robo": 0.0, "salta_escudo": true,
	},
	"estoque": {
		"nombre": "Estoque", "nivel": 12, "desc": "Riposta: el golpe tras un desvío pega dos veces y media. Desviar con él es más fácil.",
		"dano": 11.5, "coste": 9.0, "alcance": 3.0, "arco": 40.0,
		"preparar": 0.13, "golpe": 0.08, "recuperar": 0.20, "combo": 3,
		"rompe_guardia": false, "firme": false, "empuje": 1.5, "velocidad": 1.08,
		"bloqueo": 0.55, "paso": 4.5, "minimo": 0.0, "espalda": 1.2, "robo": 0.0, "desvio": 0.24,
	},
	"guanteletes": {
		"nombre": "Guanteletes", "nivel": 14, "desc": "Ritmo: cada golpe te devuelve resistencia y el quinto aturde.",
		"dano": 8.8, "coste": 6.0, "alcance": 1.8, "arco": 100.0,
		"preparar": 0.09, "golpe": 0.07, "recuperar": 0.14, "combo": 5,
		"rompe_guardia": false, "firme": false, "empuje": 1.0, "velocidad": 1.16,
		"bloqueo": 0.55, "paso": 4.0, "minimo": 0.0, "espalda": 1.0, "robo": 0.0,
	},
	"alabarda": {
		"nombre": "Alabarda", "nivel": 16, "desc": "Muralla: largo alcance; empuja y frena a quien toca para que no se acerque.",
		"dano": 25.0, "coste": 20.0, "alcance": 3.8, "arco": 150.0,
		"preparar": 0.38, "golpe": 0.14, "recuperar": 0.42, "combo": 3,
		"rompe_guardia": false, "firme": true, "empuje": 7.0, "velocidad": 0.9,
		"bloqueo": 0.70, "paso": 2.6, "minimo": 1.2, "espalda": 1.0, "robo": 0.0,
	},
	"baculo": {
		"nombre": "Báculo de brasas", "nivel": 18, "desc": "Bolas de fuego que estallan en área y dejan al enemigo ardiendo.",
		"dano": 21.0, "coste": 20.0, "alcance": 13.0, "arco": 30.0,
		"preparar": 0.40, "golpe": 0.05, "recuperar": 0.52, "combo": 1,
		"rompe_guardia": false, "firme": false, "empuje": 4.0, "velocidad": 0.94,
		"bloqueo": 0.35, "paso": 0.0, "minimo": 0.0, "espalda": 1.0, "robo": 0.0, "proyectil": "brasa",
	},
	"sable": {
		"nombre": "Sable curvo", "nivel": 21, "desc": "Danza: el golpe justo después de esquivar pega un 70% más. Avanza con cada tajo.",
		"dano": 12.5, "coste": 12.0, "alcance": 2.4, "arco": 130.0,
		"preparar": 0.15, "golpe": 0.10, "recuperar": 0.22, "combo": 4,
		"rompe_guardia": false, "firme": false, "empuje": 2.0, "velocidad": 1.08,
		"bloqueo": 0.65, "paso": 7.0, "minimo": 0.0, "espalda": 1.3, "robo": 0.0,
	},
}


static func get_data(id: String) -> Dictionary:
	return DATA.get(id, DATA["espada"])


static func unlocked(level: int) -> Array:
	return ORDER.filter(func(id): return DATA[id]["nivel"] <= level)


static func mastery_rank(kills: int) -> int:
	var rank := 0
	for need in MASTERY:
		if kills >= need:
			rank += 1
	return rank
