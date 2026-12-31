## Datos de las 3 armas. Cambiar aquí los números para ajustar cómo se sienten.
extends RefCounted

const ORDER := ["espada", "martillo", "lanza"]

const DATA := {
	"espada": {
		"nombre": "Espada", "dano": 16.0, "coste": 13.0, "alcance": 2.3, "arco": 110.0,
		"preparar": 0.20, "golpe": 0.10, "recuperar": 0.26, "combo": 3,
		"rompe_guardia": false, "firme": false, "empuje": 2.0, "velocidad": 1.0,
		"bloqueo": 0.80, "paso": 3.0, "minimo": 0.0,
	},
	"martillo": {
		"nombre": "Martillo", "dano": 40.0, "coste": 30.0, "alcance": 2.6, "arco": 150.0,
		"preparar": 0.62, "golpe": 0.14, "recuperar": 0.55, "combo": 1,
		"rompe_guardia": true, "firme": true, "empuje": 8.0, "velocidad": 0.82,
		"bloqueo": 0.60, "paso": 2.0, "minimo": 0.0,
	},
	"lanza": {
		"nombre": "Lanza", "dano": 21.0, "coste": 17.0, "alcance": 3.7, "arco": 34.0,
		"preparar": 0.28, "golpe": 0.12, "recuperar": 0.34, "combo": 2,
		"rompe_guardia": false, "firme": false, "empuje": 4.0, "velocidad": 0.94,
		"bloqueo": 0.65, "paso": 5.0, "minimo": 1.5,
	},
}


static func get_data(id: String) -> Dictionary:
	return DATA.get(id, DATA["espada"])
