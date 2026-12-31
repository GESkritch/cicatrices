## Crea enemigos "por partes" a partir de una semilla. Lógica pura y determinista.
extends RefCounted

const SeedUtil = preload("res://src/core/seed_util.gd")

const FIRST := ["Bru", "Kar", "Mor", "Vel", "Gor", "Ysa", "Dra", "Tho", "Ur", "Zel", "Fen", "Hal", "Ox", "Ner", "Sil"]
const LAST := ["ga", "mund", "ric", "da", "vok", "lin", "grim", "ra", "us", "wen", "dor", "ka", "eth", "ón", "az"]
const EPITHETS := ["el Sepulturero", "Mano Fría", "el Mudo", "Rompecampanas", "la Vigía", "Tres Llaves", "el Insomne",
	"Lengua de Hierro", "el Cartógrafo", "la Polilla", "Sal y Ceniza", "el Último Guardia", "Boca Cosida", "el Relojero"]
const BODIES := ["enjuto", "fornido", "mole"]
const BODY_NAMES := {"enjuto": "enjuto", "fornido": "fornido", "mole": "mole"}
const COLORS := {"carmesí": "d63b45", "ocre": "d89a2b", "esmeralda": "2fae6b", "violeta": "8a55d6", "hueso": "d9d3c0",
	"turquesa": "27b3b8", "óxido": "b8622e", "ceniza": "7d828f"}
const WEAPONS := ["espada", "martillo", "lanza"]
const PERSONALITIES := {
	"temerario": "ataca sin pensar", "cauto": "se cubre y espera", "rencoroso": "no olvida una herida",
	"cobarde": "huye si va perdiendo", "astuto": "esquiva mucho", "orgulloso": "jamás huye",
}
const STRENGTHS := {
	"coraza": "Coraza: la espada le hace poco", "cuero": "Cuero duro: la lanza le hace poco",
	"inquebrantable": "Inquebrantable: el martillo no lo frena", "veloz": "Muy veloz",
	"guardian": "Guardia de hierro", "vigoroso": "Vigoroso: aguanta mucho",
}
const WEAKNESSES := {
	"teme_martillo": "Huesos frágiles: el martillo lo destroza", "teme_lanza": "Junturas abiertas: la lanza entra",
	"teme_espada": "Sin armadura: la espada corta", "espalda": "Espalda descubierta",
	"lento": "Lento al girar", "guardia_rota": "Guardia floja: se le rompe fácil",
}
## Pares que se contradicen y no pueden salir juntos.
const CLASH := {"coraza": "teme_espada", "cuero": "teme_lanza", "inquebrantable": "teme_martillo",
	"guardian": "guardia_rota", "veloz": "lento"}


static func make(seed_text: String, id: String, captain := false, level := 0) -> Dictionary:
	var r := SeedUtil.rng(seed_text, "enemigo " + id)
	var name: String = SeedUtil.pick(r, FIRST) + SeedUtil.pick(r, LAST)
	if captain:
		name += " " + SeedUtil.pick(r, EPITHETS)
	var color: String = SeedUtil.pick(r, COLORS.keys())
	var strength: String = SeedUtil.pick(r, STRENGTHS.keys())
	var weaknesses: Array = WEAKNESSES.keys().filter(func(w): return w != CLASH.get(strength, ""))
	return {
		"id": id, "nombre": name, "cuerpo": SeedUtil.pick(r, BODIES), "color": color,
		"arma": SeedUtil.pick(r, WEAPONS), "personalidad": SeedUtil.pick(r, PERSONALITIES.keys()),
		"fortaleza": strength, "debilidad": SeedUtil.pick(r, weaknesses),
		"capitan": captain, "nivel": level, "vivo": true, "azar": r.randi(),
		"victorias": 0, "heridas": [], "huidas": 0, "sabe_debilidad": false, "sabe_fortaleza": false,
		"tipo": "soldado", "afijos": [],
	}
