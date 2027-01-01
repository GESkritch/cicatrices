## Lo que la fortaleza aprende de tu forma de pelear. Lógica pura.
## Los enemigos que escapan (o que te matan) cuentan lo que vieron, y los demás se preparan.
## Cambiar de estilo los descoloca: lo viejo se va olvidando.
extends RefCounted

const Weapons = preload("res://src/core/weapons.gd")
const Abilities = preload("res://src/actors/abilities.gd")
const NetTables = preload("res://src/core/net_tables.gd")

const FULL := 2.5  # informes para que te conozcan del todo
const FADE := 0.55  # cuánto pesa lo que ya sabían cuando llega un informe nuevo
const COUNTS := ["esquiva", "bloqueo", "desvio", "fuerte", "golpe", "frasco"]


static func empty() -> Dictionary:
	return {"armas": {}, "habilidades": {}, "elementos": {}, "esquiva": 0.0, "bloqueo": 0.0, "desvio": 0.0, "fuerte": 0.0, "golpe": 0.0,
		"frasco": 0.0}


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


static func _favorite(counts: Dictionary, share: float, least: float) -> String:
	var total := 0.0
	var best := ""
	for id in counts:
		total += float(counts[id])
		if best == "" or counts[id] > counts[best]:
			best = id
	return best if total >= least and float(counts.get(best, 0.0)) >= total * share else ""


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
		"habilidad": _favorite(h["habilidades"], 0.45, 8.0),
		"pesado": h["fuerte"] >= 8.0 and h["fuerte"] >= h["golpe"] * 0.3,
		"bebedor": h["frasco"] >= 3.0,
		"arma": _favorite(h["armas"], 0.6, 20.0),
		"esquivador": h["esquiva"] >= 14.0 and h["esquiva"] >= defense * 0.65,
		"muralla": h["bloqueo"] >= 10.0 and h["bloqueo"] >= defense * 0.45,
		"desviador": h["desvio"] >= 7.0,
		"tirador": shots >= 6.0 and shots >= skills * 0.35,
		"elemento": _favorite(h["elementos"], 0.55, 14.0),
	}


## Lo que saben y con cuánta seguridad ("k" de 0 a 1).
static func lore(habits: Dictionary, reports: float) -> Dictionary:
	var out := traits(habits)
	out["k"] = clampf(reports / FULL, 0.0, 1.0)
	if out["k"] <= 0.0:
		return blank()
	return out


## Cuando todavía no saben nada.
static func blank() -> Dictionary:
	return {"arma": "", "esquivador": false, "muralla": false, "desviador": false, "tirador": false, "habilidad": "",
		"pesado": false, "bebedor": false, "elemento": "", "k": 0.0}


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
	var element: String = lore_data.get("elemento", "")
	if element != "":
		out.append("le temen a tu %s: lo esquivan más" % element)
	return out
