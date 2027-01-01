## Lo que conservas entre asaltos: ceniza, mejoras de La Forja, equipo elegido, mejor nivel,
## maestría, logros y pactos. Va aparte de la crónica: borrar la crónica no borra lo desbloqueado.
extends RefCounted

const Luxury = preload("res://src/core/luxury.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Abilities = preload("res://src/actors/abilities.gd")
const Logros = preload("res://src/core/logros.gd")
const Pacts = preload("res://src/core/pacts.gd")

const PATH := "user://perfil.json"
const TEMPLE_TOP := 0.10

## id: [nombre, qué hace cada rango, rangos, precio del primero, dibujo]
const UPGRADES := {
	"vigor": ["Vigor", "+12 de vida máxima", 10, 70, "corazon"],
	"filo": ["Filo templado", "+3% de daño", 8, 90, "filo"],
	"coraza": ["Coraza", "-3% de daño recibido", 6, 80, "manto"],
	"aguante": ["Aguante", "+7% de resistencia y recuperación", 6, 60, "aliento"],
	"furia": ["Sed de batalla", "+10% de Furia ganada", 5, 80, "ira"],
	"frascos": ["Alforja grande", "+1 frasco de cura", 3, 220, "frasco"],
	"alquimia": ["Alquimia", "El frasco cura un 6% más", 5, 90, "sangre"],
	"presteza": ["Presteza", "Habilidades un 5% más rápidas", 5, 110, "memoria"],
	"ejecutor": ["Ejecutor", "+8% a los golpes fuertes y al final del combo", 5, 90, "remate"],
	"codicia": ["Codicia", "+10% de ceniza", 5, 100, "ceniza"],
	"reflejos_f": ["Reflejos", "Un poco más de margen para desviar", 4, 150, "reflejos"],
	"ligereza": ["Ligereza", "Esquivar cuesta un 10% menos", 3, 120, "sombra_veloz"],
	"fortuna": ["Fortuna", "+25% de ceniza en los cofres", 3, 130, "cofre"],
	"regateo": ["Regateo", "El mercader te cobra un 10% menos", 3, 110, "bolsa"],
	"herencia": ["Herencia", "Empiezas cada asalto eligiendo una mejora", 2, 450, "herencia"],
	"brasa": ["Brasa guardada", "Una vez por asalto, un golpe mortal no te mata", 1, 900, "fenix"],
	"temple": ["Temple sin fin", "Algo de daño y vida, cada vez menos (tope +10%)", 999, 600, "filo"],
}
const DEFAULT_ABILITIES := ["onda", "remate", "embate", "saeta"]

var path := PATH
var data := defaults()


static func defaults() -> Dictionary:
	return {"ceniza": 0, "total": 0, "nivel": 1, "forja": {}, "armas": Weapons.BASIC.duplicate(),
		"habilidades": DEFAULT_ABILITIES.duplicate(), "maestria": {}, "logros": [], "estadisticas": {},
		"pactos": [], "trofeos": [], "diario": {},
		"lujos": [], "puesto": {}, "bendiciones": []}


static func _int(v, top: int) -> int:
	return clampi(int(v), 0, top) if v is int or v is float else 0


## Deja solo valores conocidos y posibles: el archivo o el amigo pueden traer cualquier cosa.
static func clean(d) -> Dictionary:
	var out := defaults()
	if not d is Dictionary:
		return out
	out["ceniza"] = _int(d.get("ceniza"), 10000000)
	out["total"] = _int(d.get("total"), 100000000)
	out["nivel"] = maxi(1, _int(d.get("nivel"), 9999))
	if d.get("forja") is Dictionary:
		for id in UPGRADES:
			var rank := _int(d["forja"].get(id), UPGRADES[id][2])
			if rank > 0:
				out["forja"][id] = rank
	out["armas"] = _pick(d.get("armas"), Weapons.unlocked(out["nivel"]), Weapons.BASIC, 3)
	out["habilidades"] = _pick(d.get("habilidades"), Abilities.unlocked(out["nivel"]), DEFAULT_ABILITIES, 4)
	if d.get("maestria") is Dictionary:
		for id in Weapons.ORDER:
			var kills := _int(d["maestria"].get(id), 1000000)
			if kills > 0:
				out["maestria"][id] = kills
	if d.get("logros") is Array:
		for id in d["logros"]:
			if id is String and Logros.DATA.has(id) and not id in out["logros"]:
				out["logros"].append(id)
	if d.get("estadisticas") is Dictionary:
		for key in d["estadisticas"]:
			if key is String and key.length() <= 32 and out["estadisticas"].size() < 64:
				out["estadisticas"][key] = _int(d["estadisticas"][key], 100000000)
	out["pactos"] = Pacts.clean(d.get("pactos"))
	if d.get("lujos") is Array:
		for id in d["lujos"]:
			if id is String and Luxury.ITEMS.has(id) and not id in out["lujos"]:
				out["lujos"].append(id)
	if d.get("puesto") is Dictionary:
		for slot in Luxury.SLOTS:
			var id = d["puesto"].get(slot)
			if id is String and Luxury.ITEMS.has(id) and Luxury.ITEMS[id][0] == slot:
				out["puesto"][slot] = id
	if d.get("bendiciones") is Array:
		for id in d["bendiciones"]:
			if id is String and Luxury.BLESSINGS.has(id) and not id in out["bendiciones"]:
				out["bendiciones"].append(id)
	out["oleadas"] = _int(d.get("oleadas"), 100000)  # tu mejor marca
	if d.get("diario") is Dictionary:
		for day in d["diario"]:
			var run = d["diario"][day]
			if day is String and day.length() == 10 and run is Dictionary:
				out["diario"][day] = {"gana": run.get("gana") == true, "tiempo": _int(run.get("tiempo"), 360000),
					"bajas": _int(run.get("bajas"), 100000)}
	if d.get("trofeos") is Array:
		for id in d["trofeos"]:
			if id is String and id.length() <= 16 and out["trofeos"].size() < 32 and not id in out["trofeos"]:
				out["trofeos"].append(id)
	return out


## `amount` elecciones distintas y permitidas; los huecos se rellenan con las de partida.
static func _pick(chosen, allowed: Array, fallback: Array, amount: int) -> Array:
	var out: Array = []
	if chosen is Array:
		for id in chosen:
			if id is String and id in allowed and not id in out and out.size() < amount:
				out.append(id)
	for id in fallback + allowed:
		if out.size() < amount and not id in out:
			out.append(id)
	return out


## Guarda el mejor intento de cada día: ganar vale más; después, menos tiempo (o más bajas si no se ganó).
func record_daily(day: String, won: bool, seconds: int, kills: int) -> void:
	var best: Dictionary = data["diario"].get(day, {})
	var better: bool = best.is_empty() or (won and not best["gana"])
	if not better and won == best["gana"]:
		better = seconds < best["tiempo"] if won else kills > best["bajas"]
	if better:
		data["diario"][day] = {"gana": won, "tiempo": seconds, "bajas": kills}
	var days: Array = data["diario"].keys()
	days.sort()
	while days.size() > 30:
		data["diario"].erase(days.pop_front())


func exists() -> bool:
	return path != "" and FileAccess.file_exists(path)


func load_file() -> bool:
	if not exists():
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		DirAccess.copy_absolute(path, path + ".dañado")
		return false
	data = clean(parsed)
	return true


func save() -> void:
	if path == "":
		return
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		push_error("No se pudo guardar el perfil")
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	DirAccess.rename_absolute(path + ".tmp", path)


func level() -> int:
	return int(data["nivel"])


## Llegar a un nivel desbloquea lo suyo para siempre.
func reach(value: int) -> void:
	data["nivel"] = maxi(level(), value)


func ash() -> int:
	return int(data["ceniza"])


func earn(amount: int) -> void:
	data["ceniza"] = ash() + maxi(amount, 0)
	data["total"] = int(data["total"]) + maxi(amount, 0)


## Gasta ceniza del banco (el mercader del asalto).
func spend(amount: int) -> void:
	data["ceniza"] = maxi(ash() - maxi(amount, 0), 0)


func rank(id: String) -> int:
	return int(data["forja"].get(id, 0))


## Cada rango cuesta más que el anterior.
static func cost(id: String, owned: int) -> int:
	return int(snappedf(UPGRADES[id][3] * (1.0 + 0.75 * owned), 5.0))


func can_buy(id: String) -> bool:
	return UPGRADES.has(id) and rank(id) < UPGRADES[id][2] and ash() >= cost(id, rank(id))


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	data["ceniza"] = ash() - cost(id, rank(id))
	data["forja"][id] = rank(id) + 1
	save()
	return true


## Compra un lujo o, si ya es tuyo, te lo pones y te lo quitas.
func wear(id: String) -> bool:
	if not Luxury.ITEMS.has(id):
		return false
	var slot: String = Luxury.ITEMS[id][0]
	if not id in data["lujos"]:
		var price: int = Luxury.ITEMS[id][2]
		if price <= 0 or ash() < price:
			return false
		data["ceniza"] = ash() - price
		data["lujos"].append(id)
		data["puesto"][slot] = id
	elif data["puesto"].get(slot, "") == id:
		data["puesto"].erase(slot)
	else:
		data["puesto"][slot] = id
	save()
	return true


## Añade un trofeo de jefe. Devuelve si es nuevo.
func grant(id: String) -> bool:
	if not Luxury.ITEMS.has(id) or Luxury.ITEMS[id][2] > 0 or id in data["lujos"]:
		return false
	data["lujos"].append(id)
	save()
	return true


## Los comandantes que ya venciste antes de que hubiera trofeos también cuentan.
func claim_past(campaign: int) -> void:
	for level in range(1, mini(campaign, 51)):
		grant(Luxury.boss_drop(level))


## Una bendición de cada clase como mucho, para el próximo asalto.
func pray(id: String) -> bool:
	if not Luxury.BLESSINGS.has(id) or id in data["bendiciones"] or ash() < Luxury.BLESSINGS[id][2]:
		return false
	data["ceniza"] = ash() - Luxury.BLESSINGS[id][2]
	data["bendiciones"].append(id)
	save()
	return true


## Pone un arma o habilidad en una ranura; si ya estaba en otra, se intercambian.
func equip(kind: String, slot: int, id: String) -> void:
	var list: Array = data[kind]
	var allowed: Array = Weapons.unlocked(level()) if kind == "armas" else Abilities.unlocked(level())
	if slot < 0 or slot >= list.size() or not id in allowed:
		return
	var other := list.find(id)
	if other >= 0:
		list[other] = list[slot]
	list[slot] = id


# --- maestría, estadísticas y logros ---

func mastery(weapon_id: String) -> int:
	return int(data["maestria"].get(weapon_id, 0))


func mastery_rank(weapon_id: String) -> int:
	return Weapons.mastery_rank(mastery(weapon_id))


func stat(key: String) -> int:
	return int(data["estadisticas"].get(key, 0))


## Suma estadísticas (las de `high` son récords: se queda la mayor) y devuelve los logros nuevos,
## ya pagados. Las bajas por arma ("arma_<id>") suben su maestría.
func record(added: Dictionary, high := {}) -> Array:
	var stats: Dictionary = data["estadisticas"]
	for key in added:
		if key.begins_with("arma_"):
			var weapon: String = key.substr(5)
			if weapon in Weapons.ORDER:
				data["maestria"][weapon] = mastery(weapon) + maxi(int(added[key]), 0)
		else:
			stats[key] = stat(key) + maxi(int(added[key]), 0)
	for key in high:
		stats[key] = maxi(stat(key), int(high[key]))
	var maxed: int = Weapons.ORDER.filter(func(id): return mastery_rank(id) >= Weapons.MASTERY.size()).size()
	stats["maestrias"] = maxi(stat("maestrias"), maxed)
	var fresh: Array = Logros.fresh(stats, data["logros"])
	for id in fresh:
		data["logros"].append(id)
		earn(Logros.DATA[id][4])
	return fresh


## Lo que se manda al anfitrión en una partida con un amigo.
func summary() -> Dictionary:
	return {"nivel": level(), "forja": data["forja"].duplicate(), "armas": data["armas"].duplicate(),
		"habilidades": data["habilidades"].duplicate(), "maestria": data["maestria"].duplicate(),
		"puesto": data["puesto"].duplicate(), "bendiciones": data["bendiciones"].duplicate()}


## Mejoras de La Forja que cuentan al pelear (no las de ceniza ni las de compras).
const COMBAT := ["vigor", "aguante", "filo", "coraza", "furia", "frascos", "alquimia", "presteza", "ejecutor",
	"reflejos_f", "ligereza", "brasa", "herencia", "temple"]


## Refuerzo de sala: para ese asalto, el invitado pelea como mínimo con las mejoras de combate
## del anfitrión. No se guarda en su perfil.
static func lift(guest: Dictionary, host: Dictionary) -> Dictionary:
	var out := clean(guest)
	var theirs: Dictionary = clean(host)["forja"]
	for id in COMBAT:
		if int(theirs.get(id, 0)) > int(out["forja"].get(id, 0)):
			out["forja"][id] = theirs[id]
	return out


## Con amigos se avanza como mucho un nivel por victoria, aunque el anfitrión vaya muy por delante.
func guest_reach(won_level: int) -> int:
	return mini(won_level, level()) + 1


## El rango sin límite rinde cada vez menos y nunca llega al +10%: así no rompe el equilibrio.
static func temple_bonus(ranks: int) -> float:
	return TEMPLE_TOP * ranks / (ranks + 15.0)


## Aplica La Forja y el equipo a un jugador recién creado.
static func apply(p, profile: Dictionary) -> void:
	var d := clean(profile)
	var forge: Dictionary = d["forja"]
	p.max_hp += 12.0 * forge.get("vigor", 0)
	p.hp = p.max_hp
	p.max_st += 7.0 * forge.get("aguante", 0)
	p.st = p.max_st
	p.st_regen *= 1.0 + 0.07 * forge.get("aguante", 0)
	p.damage_mult += 0.03 * forge.get("filo", 0)
	p.armor = 1.0 - 0.03 * forge.get("coraza", 0)
	p.fury_mult *= 1.0 + 0.10 * forge.get("furia", 0)
	p.abilities.max_flasks += int(forge.get("frascos", 0))
	p.abilities.flasks = p.abilities.max_flasks
	p.abilities.flask_heal += 0.06 * forge.get("alquimia", 0)
	p.abilities.cooldown_mult *= 1.0 - 0.05 * forge.get("presteza", 0)
	p.finisher_mult += 0.08 * forge.get("ejecutor", 0)
	p.ash_mult += 0.10 * forge.get("codicia", 0)
	p.parry_window += 0.015 * forge.get("reflejos_f", 0)
	p.dodge_cost *= 1.0 - 0.1 * forge.get("ligereza", 0)
	p.chest_mult = 1.0 + 0.25 * forge.get("fortuna", 0)
	p.discount = 0.1 * forge.get("regateo", 0)
	p.rebirth += int(forge.get("brasa", 0))
	p.inheritance = int(forge.get("herencia", 0))
	var temple := temple_bonus(int(forge.get("temple", 0)))
	p.damage_mult += temple
	p.max_hp *= 1.0 + temple
	p.hp = p.max_hp
	p.mastery = d["maestria"].duplicate()
	p.weapons = d["armas"].duplicate()
	p.slots = d["habilidades"].duplicate()
