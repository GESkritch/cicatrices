## Lo que la fortaleza aprende de tu forma de pelear. Lógica pura.
## Los enemigos que escapan (o que te matan) cuentan lo que vieron, y los demás se preparan.
## Cambiar de estilo los descoloca: lo viejo se va olvidando.
extends RefCounted

const Weapons = preload("res://src/core/weapons.gd")
const Abilities = preload("res://src/actors/abilities.gd")
const NetTables = preload("res://src/core/net_tables.gd")

const FULL := 2.5  # informes para que te conozcan del todo
const FADE := 0.55  # cuánto pesa lo que ya sabían cuando llega un informe nuevo
const COUNTS := ["esquiva", "bloqueo", "desvio", "fuerte", "golpe", "frasco",
	# tu manera de pelear, lleves el arma que lleves
	"rueda_izq", "rueda_der", "rueda_atras", "rueda_encima", "combo_entero", "combo_corto", "lejos", "cerca",
	# dónde te pillan: lo que te hacen cuando de verdad te dan
	"herido", "cae_rodando", "cae_cansado", "cae_espalda",
	# tu actitud: cuánto atacas, cuánto te guardas y si bebes en plena pelea
	"ataca", "guarda", "bebe"]


static func empty() -> Dictionary:
	var out := {"armas": {}, "habilidades": {}, "elementos": {}}
	for key in COUNTS:
		out[key] = 0.0
	return out


static func note(habits: Dictionary, kind: String, key := "") -> void:
	match kind:
		"arma":
			habits["armas"][key] = float(habits["armas"].get(key, 0.0)) + 1.0
		"habilidad":
			habits["habilidades"][key] = float(habits["habilidades"].get(key, 0.0)) + 1.0
		"elemento":
			if key != "" and key in NetTables.ELEMENTS:
				habits["elementos"][key] = float(habits["elementos"].get(key, 0.0)) + 1.0
		_:
			if kind in COUNTS:
				habits[kind] = float(habits[kind]) + 1.0


static func _num(v) -> float:
	return clampf(float(v), 0.0, 100000.0) if v is float or v is int else 0.0


## Deja solo lo conocido: el archivo de la crónica puede venir tocado o incompleto.
static func clean(d) -> Dictionary:
	var out := empty()
	if not d is Dictionary:
		return out
	for key in COUNTS:
		out[key] = _num(d.get(key))
	for pair in [["armas", Weapons.ORDER], ["habilidades", Abilities.ORDER], ["elementos", NetTables.ELEMENTS.slice(1)]]:
		if d.get(pair[0]) is Dictionary:
			for id in pair[1]:
				var v := _num(d[pair[0]].get(id))
				if v > 0.0:
					out[pair[0]][id] = v
	return out


static func merge(known: Dictionary, seen: Dictionary) -> Dictionary:
	var out := clean(known)
	var new := clean(seen)
	for key in COUNTS:
		out[key] = out[key] * FADE + new[key]
	for group in ["armas", "habilidades", "elementos"]:
		for id in out[group]:
			out[group][id] *= FADE
		for id in new[group]:
			out[group][id] = float(out[group].get(id, 0.0)) + new[group][id]
	return out


static func favorite(counts: Dictionary, share: float, least: float) -> String:
	var total := 0.0
	var best := ""
	for id in counts:
		total += float(counts[id])
		if best == "" or counts[id] > counts[best]:
			best = id
	return best if total >= least and float(counts.get(best, 0.0)) >= total * share else ""


## Tu manera de pelear: hacia dónde ruedas, si cierras los combos y a qué distancia te quedas.
static func style(habits: Dictionary) -> Dictionary:
	var h := clean(habits)
	var rolls := {}
	for side in ["izq", "der", "atras", "encima"]:
		rolls[side] = h["rueda_" + side]
	var combos := {"entero": h["combo_entero"], "corto": h["combo_corto"]}
	var range_kept := {"lejos": h["lejos"], "cerca": h["cerca"]}
	return {"lado": favorite(rolls, 0.45, 6.0), "combo": favorite(combos, 0.65, 8.0), "rango": favorite(range_kept, 0.65, 16.0)}


## Tu actitud: agresivo o defensivo, y si te curas mucho.
static func attitude(habits: Dictionary) -> Dictionary:
	var h := clean(habits)
	var moods := {"agresivo": h["ataca"], "defensivo": h["guarda"]}
	return {"actitud": favorite(moods, 0.65, 20.0), "curandero": h["bebe"] >= 3.0}


const MOOD_TEXT := {"agresivo": "eres de atacar sin parar: van a esperarte y devolver el golpe",
	"defensivo": "eres de cubrirte y esperar: van a apretarte y a romperte la guardia"}


## Tus puntos débiles: en qué situación te dan una y otra vez.
const WEAK := ["rodando", "cansado", "espalda"]


static func weaknesses(habits: Dictionary) -> Dictionary:
	var h := clean(habits)
	var out := {}
	for id in WEAK:
		out["debil_" + id] = h["cae_" + id] >= 4.0 and h["cae_" + id] >= h["herido"] * 0.22
	return out


const WEAK_TEXT := {
	"debil_rodando": "esquivas antes de tiempo: van a amagar",
	"debil_cansado": "te quedas sin resistencia: te aprietan cuando jadeas",
	"debil_espalda": "descuidas la espalda: van a rodearte",
}


## En palabras, lo que han notado de tu manera de pelear.
const STYLE_TEXT := {
	"lado": {"izq": "sueles rodar a la izquierda", "der": "sueles rodar a la derecha", "atras": "sueles rodar hacia atrás",
		"encima": "sueles rodar hacia ellos"},
	"combo": {"entero": "siempre cierras los combos", "corto": "pegas una vez y sales"},
	"rango": {"lejos": "prefieres pelear de lejos", "cerca": "te gusta pelear pegado"},
}


## Lo que salta a la vista de tu estilo.
static func traits(habits: Dictionary) -> Dictionary:
	var h := clean(habits)
	var defense: float = h["esquiva"] + h["bloqueo"] + h["desvio"]
	var shots := 0.0
	var skills := 0.0
	for id in h["habilidades"]:
		skills += h["habilidades"][id]
		if id in ["saeta", "meteoro"]:
			shots += h["habilidades"][id]
	return {
		"habilidad": favorite(h["habilidades"], 0.45, 8.0),
		"pesado": h["fuerte"] >= 8.0 and h["fuerte"] >= h["golpe"] * 0.3,
		"bebedor": h["frasco"] >= 3.0,
		"arma": favorite(h["armas"], 0.6, 20.0),
		"esquivador": h["esquiva"] >= 14.0 and h["esquiva"] >= defense * 0.65,
		"muralla": h["bloqueo"] >= 10.0 and h["bloqueo"] >= defense * 0.45,
		"desviador": h["desvio"] >= 7.0,
		"tirador": shots >= 6.0 and shots >= skills * 0.35,
		"elemento": favorite(h["elementos"], 0.55, 14.0),
	}


## Lo que saben y con cuánta seguridad ("k" de 0 a 1).
static func lore(habits: Dictionary, reports: float) -> Dictionary:
	var out := traits(habits)
	out.merge(style(habits))
	out.merge(weaknesses(habits))
	out.merge(attitude(habits))
	out["k"] = clampf(reports / FULL, 0.0, 1.0)
	if out["k"] <= 0.0:
		return blank()
	return out


## Cuando todavía no saben nada.
static func blank() -> Dictionary:
	return {"arma": "", "esquivador": false, "muralla": false, "desviador": false, "tirador": false, "habilidad": "",
		"pesado": false, "bebedor": false, "elemento": "", "lado": "", "combo": "", "rango": "",
		"debil_rodando": false, "debil_cansado": false, "debil_espalda": false,
		"actitud": "", "curandero": false, "k": 0.0}


const BRIEF_STYLE := {
	"lado": {"izq": "ruedas a la izquierda", "der": "ruedas a la derecha", "atras": "ruedas atrás", "encima": "ruedas encima"},
	"combo": {"entero": "cierras los combos", "corto": "pegas y sales"},
	"rango": {"lejos": "peleas de lejos", "cerca": "peleas pegado"},
}


## Lo mismo que `describe`, en pocas palabras y en una línea, para leerlo en plena pelea.
static func brief(lore_data: Dictionary, most := 4) -> String:
	var out: Array = []
	var weapon: String = lore_data.get("arma", "")
	if Weapons.DATA.has(weapon):
		out.append("tu %s" % Weapons.DATA[weapon]["nombre"].to_lower())
	var skill: String = lore_data.get("habilidad", "")
	if Abilities.DATA.has(skill):
		out.append("tu %s" % Abilities.DATA[skill]["nombre"])
	for pair in [["esquivador", "tus esquivas"], ["desviador", "tus desvíos"], ["muralla", "tu bloqueo"],
			["tirador", "tus disparos"], ["pesado", "tus golpes fuertes"]]:
		if lore_data.get(pair[0], false):
			out.append(pair[1])
	if lore_data.get("bebedor", false) or lore_data.get("curandero", false):
		out.append("tus curas")
	for key in BRIEF_STYLE:
		var found: String = lore_data.get(key, "")
		if BRIEF_STYLE[key].has(found):
			out.append(BRIEF_STYLE[key][found])
	for pair in [["agresivo", "atacas sin parar"], ["defensivo", "te cubres y esperas"]]:
		if lore_data.get("actitud", "") == pair[0]:
			out.append(pair[1])
	for pair in [["debil_rodando", "esquivas pronto"], ["debil_cansado", "te cansas"], ["debil_espalda", "tu espalda"]]:
		if lore_data.get(pair[0], false):
			out.append(pair[1])
	var element: String = lore_data.get("elemento", "")
	if element != "":
		out.append("tu %s" % element)
	var text := " · ".join(out.slice(0, most))
	return text + (" · +%d" % (out.size() - most) if out.size() > most else "")


## En palabras, para avisar al jugador.
static func describe(lore_data: Dictionary) -> Array:
	var out: Array = []
	if lore_data.get("arma", "") != "" and Weapons.DATA.has(lore_data["arma"]):
		out.append("conocen tu %s: saben cubrirse, esquivarte y ponerse a la distancia que te incomoda" % Weapons.DATA[lore_data["arma"]]["nombre"].to_lower())
	if lore_data.get("esquivador", false) or lore_data.get("desviador", false):
		out.append("saben que te adelantas: fintan antes de pegar")
	if lore_data.get("muralla", false):
		out.append("saben que te cubres: a veces brillan en violeta, y eso no se bloquea")
	if lore_data.get("tirador", false):
		out.append("saben que disparas: se te echan encima")
	var skill: String = lore_data.get("habilidad", "")
	if skill != "" and Abilities.DATA.has(skill):
		out.append("conocen tu %s: se apartan cuando la lanzas" % Abilities.DATA[skill]["nombre"])
	if lore_data.get("pesado", false):
		out.append("ven venir tus golpes fuertes y se apartan")
	if lore_data.get("bebedor", false):
		out.append("saben que bebes cuando apuras: se te lanzan encima")
	for key in STYLE_TEXT:
		var found: String = lore_data.get(key, "")
		if STYLE_TEXT[key].has(found):
			out.append("saben que %s" % STYLE_TEXT[key][found])
	var mood: String = lore_data.get("actitud", "")
	if MOOD_TEXT.has(mood):
		out.append("saben que %s" % MOOD_TEXT[mood])
	if lore_data.get("curandero", false):
		out.append("saben que te curas a menudo: irán por ti cuando bebas")
	for key in WEAK_TEXT:
		if lore_data.get(key, false):
			out.append("saben que %s" % WEAK_TEXT[key])
	var element: String = lore_data.get("elemento", "")
	if element != "":
		out.append("le temen a tu %s: lo esquivan más" % element)
	return out
