## Crea enemigos "por partes" a partir de una semilla. Lógica pura y determinista.
extends RefCounted

const SeedUtil = preload("res://src/core/seed_util.gd")

const FIRST := ["Bru", "Kar", "Mor", "Vel", "Gor", "Ysa", "Dra", "Tho", "Ur", "Zel", "Fen", "Hal", "Ox", "Ner", "Sil",
	"Ag", "Bel", "Cae", "Dun", "Eri", "Fal", "Grim", "Hel", "Ilv", "Jor", "Kru", "Lor", "Mal", "Nyx", "Or", "Pax", "Rag",
	"Sko", "Tar", "Ulm", "Var", "Wul", "Xan", "Ym", "Zor"]
const LAST := ["ga", "mund", "ric", "da", "vok", "lin", "grim", "ra", "us", "wen", "dor", "ka", "eth", "ón", "az",
	"ak", "bor", "cha", "drin", "fang", "gar", "heim", "ior", "jar", "kul", "lach", "moth", "nir", "oth", "rek", "sha",
	"thar", "vald", "wyn", "zak"]
const EPITHETS := ["el Sepulturero", "Mano Fría", "el Mudo", "Rompecampanas", "la Vigía", "Tres Llaves", "el Insomne",
	"Lengua de Hierro", "el Cartógrafo", "la Polilla", "Sal y Ceniza", "el Último Guardia", "Boca Cosida", "el Relojero",
	"Colmillo Roto", "la Cuerva", "el Desollador", "Ojo de Vidrio", "el Pregonero", "Cadenas", "la Viuda", "el Sin Sombra",
	"Huesos Verdes", "el Cerrajero", "la Partera", "Diente de Lobo", "el Penitente", "la Hoguera", "Siete Dedos",
	"el Barquero", "Garganta Negra", "la Ahorcada", "el Contador", "Puño de Sal", "el Heredero", "la Sorda",
	"Martillo Viejo", "el Coleccionista", "Voz de Pozo", "la Sin Rostro", "el Deshollinador", "Ceniza Fría"]
const BODIES := ["enjuto", "fornido", "mole"]
const BODY_NAMES := {"enjuto": "enjuto", "fornido": "fornido", "mole": "mole"}
const COLORS := {"carmesí": "d63b45", "ocre": "d89a2b", "esmeralda": "2fae6b", "violeta": "8a55d6", "hueso": "d9d3c0",
	"turquesa": "27b3b8", "óxido": "b8622e", "ceniza": "7d828f"}
const WEAPONS := ["espada", "martillo", "lanza"]
const PERSONALITIES := {
	"temerario": "ataca sin pensar", "cauto": "se cubre y espera", "rencoroso": "no olvida una herida",
	"cobarde": "huye si va perdiendo", "astuto": "esquiva mucho", "orgulloso": "jamás huye",
	"fanatico": "no le teme a morir", "sadico": "disfruta haciéndote daño", "paciente": "espera su momento",
}
const STRENGTHS := {
	"coraza": "Coraza: la espada le hace poco", "cuero": "Cuero duro: la lanza le hace poco",
	"inquebrantable": "Inquebrantable: el martillo no lo frena", "veloz": "Muy veloz",
	"guardian": "Guardia de hierro", "vigoroso": "Vigoroso: aguanta mucho",
	"antimagia": "Marcas rúnicas: las habilidades le hacen poco", "correoso": "Correoso: las dagas y el sable le hacen poco",
}
const WEAKNESSES := {
	"teme_martillo": "Huesos frágiles: el martillo lo destroza", "teme_lanza": "Junturas abiertas: la lanza entra",
	"teme_espada": "Sin armadura: la espada corta", "espalda": "Espalda descubierta",
	"lento": "Lento al girar", "guardia_rota": "Guardia floja: se le rompe fácil",
	"teme_hacha": "Corteza blanda: el hacha lo parte", "teme_dagas": "Nervios a flor: las dagas lo desangran",
	"teme_habilidad": "Alma frágil: las habilidades lo queman", "teme_disparo": "Lento de reflejos: flechas y fuego lo castigan",
}
## Pares que se contradicen y no pueden salir juntos.
const CLASH := {"coraza": "teme_espada", "cuero": "teme_lanza", "inquebrantable": "teme_martillo",
	"guardian": "guardia_rota", "veloz": "lento", "antimagia": "teme_habilidad", "correoso": "teme_dagas"}
## Dones de capitán: [nombre, qué hace, nivel desde el que aparecen].
const DONES := {
	"llamador": ["Llamador", "pide refuerzos cuando se ve en apuros", 3],
	"tenaz": ["Tenaz", "no cae al primer golpe mortal", 5],
	"iracundo": ["Iracundo", "enfurece con poca vida", 7],
	"escoltado": ["Escoltado", "nunca va solo", 9],
	"incansable": ["Incansable", "se cura si lo dejas respirar", 12],
	"arengador": ["Arengador", "enardece a los suyos", 14],
	"escurridizo": ["Escurridizo", "esquiva casi todo", 17],
	"nigromante": ["Señor de los huesos", "levanta esqueletos", 19],
	"portallama": ["Portallama", "deja fuego a su paso", 23],
}


static func dones_at(level: int) -> Array:
	return DONES.keys().filter(func(id): return DONES[id][2] <= level)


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
		"tipo": "soldado", "afijos": [], "don": "",
	}
