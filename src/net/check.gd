## Comprueba lo que llega del otro PC antes de usarlo: si algo no cuadra, se ignora.
extends RefCounted

const Chronicle = preload("res://src/core/chronicle.gd")
const EnemyGen = preload("res://src/core/enemy_gen.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Abilities = preload("res://src/actors/abilities.gd")
const Boons = preload("res://src/core/boons.gd")

const STATES := ["libre", "ataque", "esquiva", "aturdido", "especial", "muerto"]
const SPECIALS := ["", "barrido", "salto", "embestida", "lluvia"]
const BANNERS := ["carmesí", "esmeralda", "turquesa", "violeta", "ocre", "óxido", "hueso", "ceniza"]


static func number(v) -> bool:
	return (v is float or v is int) and is_finite(v)


static func point(v) -> bool:
	return v is Vector3 and v.is_finite()


static func _strings(v) -> bool:
	return v is Array and v.all(func(x): return x is String)


static func enemy(d) -> bool:
	if not d is Dictionary:
		return false
	var template := EnemyGen.make("x", "x")
	for key in template:
		var want = template[key]
		var got = d.get(key)
		var ok: bool = number(got) if (want is int or want is float) else typeof(got) == typeof(want)
		if not ok:
			return false
	return EnemyGen.COLORS.has(d["color"]) and d["arma"] in Weapons.ORDER and d["cuerpo"] in EnemyGen.BODIES \
		and EnemyGen.PERSONALITIES.has(d["personalidad"]) and EnemyGen.STRENGTHS.has(d["fortaleza"]) \
		and EnemyGen.WEAKNESSES.has(d["debilidad"]) and _strings(d["heridas"])


static func entry(e) -> bool:
	if not (e is Dictionary and enemy(e.get("datos")) and e.get("jefe") is bool and point(e.get("pos"))):
		return false
	var t = e.get("tacticas")
	if not (t is Dictionary and _strings(t.get("notas"))):
		return false
	for key in ["agresion", "bloqueo", "esquiva", "distancia", "dano", "vida", "velocidad", "huye"]:
		if not number(t.get(key)):
			return false
	return number(e.get("vida")) and number(e.get("vida_max")) and e["vida_max"] > 0


## Devuelve el mundo listo para usar, o {} si no es válido.
static func world(w) -> Dictionary:
	if not (w is Dictionary and w.get("semilla") is String and w["semilla"].length() <= 24):
		return {}
	var list = w.get("enemigos")
	var heroes = w.get("heroes")
	if not (list is Array and list.size() <= 200 and list.all(entry)):
		return {}
	if not (heroes is Array and heroes.size() == 2 and heroes[0] is Dictionary and heroes[1] is Dictionary):
		return {}
	if not w.get("cronica") is Dictionary:
		return {}
	# Pasar por JSON deja los números como al cargar una partida, y sirve la misma comprobación.
	var chronicle = JSON.parse_string(JSON.stringify(w["cronica"]))
	if not Chronicle.new()._valid(chronicle) or not chronicle["enemigos"].values().all(enemy):
		return {}
	var fort: Dictionary = chronicle["fortaleza"]
	if not (fort["color"] in BANNERS and fort["nombre"] is String and number(fort["nivel"]) and _strings(fort["rasgos"])):
		return {}
	var out: Dictionary = w.duplicate()
	out["cronica"] = chronicle
	return out


static func event(name: String, a: Array) -> bool:
	var shapes := {
		"sonido": ["s"], "mensaje": ["s"], "habla": ["s", "s"], "texto": ["p", "s", "c"], "chispas": ["p", "c", "n", "n"],
		"onda": ["p", "n"], "saeta": ["p", "p", "b"], "altar": [], "brasa": [], "letrero": ["s", "c"], "rejas": ["cell"], "marca": ["s", "p", "n"], "sin_marca": [],
		"aparece": ["entry"], "fuera": ["s"], "sabe": ["s", "s"], "cicatriz": ["s", "s"], "fin": ["b", "s"],
	}
	if not shapes.has(name) or a.size() != shapes[name].size():
		return false
	for i in a.size():
		var v = a[i]
		var ok := false
		match shapes[name][i]:
			"s": ok = v is String and v.length() < 2000
			"p": ok = point(v)
			"c": ok = v is Color
			"n": ok = number(v) and absf(v) <= 500.0
			"b": ok = v is bool
			"cell": ok = v is Vector2i
			"entry": ok = entry(v)
		if not ok:
			return false
	match name:
		"marca":
			return a[0] != "" and a[0] in SPECIALS
		"sabe":
			return a[1] in ["sabe_debilidad", "sabe_fortaleza"]
		"cicatriz":
			return a[1] in Weapons.ORDER
	return true


static func fighter(a, boss: bool) -> bool:
	if not (a is Array and a.size() == (17 if boss else 16)):
		return false
	for i in [1, 3, 5, 6, 8, 9, 10, 11, 14, 15]:
		if not number(a[i]):
			return false
	return point(a[0]) and a[2] is String and a[2] in STATES and a[4] is String and a[4] in Weapons.ORDER \
		and a[7] is bool and point(a[12]) and a[13] is String and a[9] > 0 \
		and (not boss or (a[16] is String and a[16] in SPECIALS))


static func extra(a) -> bool:
	if not (a is Array and a.size() == 6 and number(a[0]) and a[1] is Dictionary and number(a[2])):
		return false
	return a[1].values().all(number) and a[3] is String and (a[3] == "" or Abilities.DATA.has(a[3])) and a[4] is String and a[5] is Array and a[5].all(func(x): return x is String and Boons.DATA.has(x))
