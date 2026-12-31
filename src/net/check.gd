## Comprueba lo que llega del otro PC antes de usarlo.
extends RefCounted

const Chronicle = preload("res://src/core/chronicle.gd")
const EnemyGen = preload("res://src/core/enemy_gen.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Abilities = preload("res://src/actors/abilities.gd")
const Boons = preload("res://src/core/boons.gd")
const Hero = preload("res://src/core/hero.gd")
const Profile = preload("res://src/core/profile.gd")
const Foes = preload("res://src/core/foes.gd")
const NetTables = preload("res://src/core/net_tables.gd")

const STATES := NetTables.STATES
const SPECIALS := NetTables.SPECIALS
const BANNERS := ["carmesí", "esmeralda", "turquesa", "violeta", "ocre", "óxido", "hueso", "ceniza"]


static func number(v) -> bool:
	return (v is float or v is int) and is_finite(float(v))


static func point(v) -> bool:
	return v is Vector3 and v.is_finite() and absf(v.x) <= 500.0 and absf(v.y) <= 500.0 and absf(v.z) <= 500.0


static func _strings(v, max_length := 128) -> bool:
	return v is Array and v.size() <= 200 and v.all(func(x): return x is String and x.length() <= max_length)


static func enemy(d) -> bool:
	if not d is Dictionary:
		return false
	var template := EnemyGen.make("x", "x")
	for key in template:
		if not d.has(key):
			return false
		var want = template[key]
		var got = d[key]
		var ok: bool = number(got) if (want is int or want is float) else typeof(got) == typeof(want)
		if not ok:
			return false
	if not (d["id"] is String and d["id"].length() <= 24 and d["nombre"] is String and d["nombre"].length() <= 64 \
			and d["afijos"].size() <= Foes.AFFIXES.size() and d["heridas"].size() <= 3):
		return false
	return Foes.DATA.has(d["tipo"]) and d["afijos"].all(func(id): return id is String and Foes.AFFIXES.has(id)) \
		and EnemyGen.COLORS.has(d["color"]) and d["arma"] in Weapons.ORDER and d["cuerpo"] in EnemyGen.BODIES \
		and EnemyGen.PERSONALITIES.has(d["personalidad"]) and EnemyGen.STRENGTHS.has(d["fortaleza"]) \
		and EnemyGen.WEAKNESSES.has(d["debilidad"]) and _strings(d["heridas"], 32)


static func entry(e) -> bool:
	if not (e is Dictionary and enemy(e.get("datos")) and e.get("jefe") is bool and point(e.get("pos"))):
		return false
	var t = e.get("tacticas")
	if not (t is Dictionary and _strings(t.get("notas"), 128)):
		return false
	for key in ["agresion", "bloqueo", "esquiva", "distancia", "dano", "vida", "velocidad", "huye"]:
		if not number(t.get(key)):
			return false
	return number(e.get("vida")) and number(e.get("vida_max")) and e["vida_max"] > 0.0


## Devuelve el mundo saneado, o {} si no tiene la forma esperada.
static func world(w) -> Dictionary:
	if not (w is Dictionary and w.get("semilla") is String and w["semilla"].length() <= 24):
		return {}
	if JSON.stringify(w).to_utf8_buffer().size() > 262144:
		return {}
	if not (number(w.get("nivel")) and int(w["nivel"]) >= 1 and int(w["nivel"]) <= 9999):
		return {}
	var enemies = w.get("enemigos")
	var players = w.get("jugadores")
	var opened = w.get("abiertos")
	if not (enemies is Array and enemies.size() <= 200 and enemies.all(entry)):
		return {}
	if not (opened is Array and opened.size() <= 200 and opened.all(func(x): return x is String and x.length() <= 64)):
		return {}
	if not (players is Array and players.size() >= 2 and players.size() <= 4):
		return {}
	var slots: Array[int] = []
	var clean_players: Array = []
	for p in players:
		if not (p is Dictionary and p.get("slot") is int and p["slot"] >= 0 and p["slot"] <= 3 \
				and p.get("heroe") is Dictionary and p.get("perfil") is Dictionary):
			return {}
		if p["slot"] in slots:
			return {}
		slots.append(p["slot"])
		clean_players.append({"slot": p["slot"], "heroe": Hero.clean(p["heroe"]), "perfil": Profile.clean(p["perfil"])})
	if not (0 in slots and w.get("yo") is int and w["yo"] in slots and w["yo"] != 0):
		return {}
	var raw_chronicle = w.get("cronica")
	if not raw_chronicle is Dictionary:
		return {}
	var chronicle = JSON.parse_string(JSON.stringify(raw_chronicle))
	if not (chronicle is Dictionary and Chronicle.new()._valid(chronicle)):
		return {}
	if not (chronicle.get("enemigos") is Dictionary and chronicle["enemigos"].values().all(enemy)):
		return {}
	var fort: Dictionary = chronicle["fortaleza"]
	if not (fort.get("color") in BANNERS and fort.get("nombre") is String and fort["nombre"].length() <= 64 \
			and number(fort.get("nivel")) and _strings(fort.get("rasgos"), 32)):
		return {}
	var out: Dictionary = w.duplicate(true)
	out["nivel"] = int(w["nivel"])
	out["jugadores"] = clean_players
	out["enemigos"] = enemies.duplicate(true)
	out["abiertos"] = opened.duplicate()
	out["cronica"] = chronicle
	return out


static func _finite_numbers(d: Dictionary) -> bool:
	for key in d:
		if not (key is String and key.length() <= 32 and number(d[key])):
			return false
	return true


static func event(name: String, a: Array) -> bool:
	var shapes := {
		"sonido": ["s"], "mensaje": ["s"], "habla": ["s", "s"], "texto": ["p", "s", "c"],
		"chispas": ["p", "c", "n", "n"], "onda": ["p", "n"], "saeta": ["p", "p", "b"],
		"altar": [], "brasa": [], "letrero": ["s", "c"], "rejas": ["cell"], "marca": ["s", "p", "n"],
		"sin_marca": [], "aparece": ["entry"], "fuera": ["s"], "sabe": ["s", "s"], "cicatriz": ["s", "s"],
		"fin": ["b", "largo", "d"], "zona": ["p", "radio", "duracion", "b"], "abrir": ["corto"], "saber": ["s", "s"]
	}
	if not shapes.has(name) or a.size() != shapes[name].size():
		return false
	for i in a.size():
		var value = a[i]
		var ok := false
		match shapes[name][i]:
			"s": ok = value is String and value.length() < 2000
			"largo": ok = value is String and value.length() < 8000  # el resumen de cuatro jugadores
			"corto": ok = value is String and value.length() <= 40
			"p": ok = point(value)
			"c": ok = value is Color
			"n": ok = number(value) and absf(float(value)) <= 500.0
			"radio": ok = number(value) and float(value) >= 0.0 and float(value) <= 40.0
			"duracion": ok = number(value) and float(value) >= 0.0 and float(value) <= 30.0
			"b": ok = value is bool
			"cell": ok = value is Vector2i
			"entry": ok = entry(value)
			"d": ok = value is Dictionary and _finite_numbers(value)
		if not ok:
			return false
	match name:
		"marca": return a[0] != "" and a[0] in SPECIALS
		"sabe": return a[1] in ["sabe_debilidad", "sabe_fortaleza"]
		"cicatriz": return a[1] in Weapons.ORDER
		"fin": return a[2].size() <= 4
		"saber": return a[0] in ["fortaleza", "jefe"]
	return true


static func fighter(a, boss: bool) -> bool:
	if not (a is Array and a.size() == (17 if boss else 16)):
		return false
	if not (a[5] is int and a[6] is int):
		return false
	for i in [1, 3, 8, 9, 10, 11, 14, 15]:
		if not number(a[i]):
			return false
	return point(a[0]) and a[2] is String and a[2] in STATES and a[4] is String and a[4] in Weapons.ORDER \
		and a[7] is bool and point(a[12]) and a[13] is String and a[13].length() <= 48 and a[9] > 0.0 \
		and (not boss or (a[16] is String and a[16] in SPECIALS))


static func extra(a) -> bool:
	if not (a is Array and a.size() == 9 and number(a[0]) and a[1] is Dictionary and a[2] is int \
			and a[2] >= 0 and a[2] <= 255 and a[3] is String and (a[3] == "" or Abilities.DATA.has(a[3])) \
			and a[4] is String and a[4].length() <= 32 and _strings(a[5], 32) and a[6] is int \
			and a[6] >= 0 and number(a[7]) and number(a[8])):
		return false
	for id in a[5]:
		if not Boons.DATA.has(id):
			return false
	return a[1].size() <= 32 and _finite_numbers(a[1])
