## Lo que conservas entre asaltos: ceniza, mejoras de La Forja, equipo elegido y mejor nivel.
## Va aparte de la crónica: borrar la crónica no borra lo que has desbloqueado.
extends RefCounted

const Weapons = preload("res://src/core/weapons.gd")
const Abilities = preload("res://src/actors/abilities.gd")

const PATH := "user://perfil.json"

## id: [nombre, qué hace cada rango, rangos, precio del primero, dibujo]
const UPGRADES := {
	"vigor": ["Vigor", "+12 de vida máxima", 5, 70, "corazon"],
	"filo": ["Filo templado", "+6% de daño", 5, 90, "filo"],
	"coraza": ["Coraza", "-4% de daño recibido", 5, 80, "manto"],
	"aguante": ["Aguante", "+7% de resistencia y recuperación", 4, 60, "aliento"],
	"furia": ["Sed de batalla", "+12% de Furia ganada", 3, 80, "ira"],
	"frascos": ["Alforja grande", "+1 frasco de cura", 2, 220, "frasco"],
	"alquimia": ["Alquimia", "El frasco cura un 8% más", 3, 90, "sangre"],
	"presteza": ["Presteza", "Habilidades un 6% más rápidas", 3, 110, "memoria"],
	"ejecutor": ["Ejecutor", "+10% al golpe final del combo", 3, 90, "remate"],
	"codicia": ["Codicia", "+12% de ceniza", 3, 100, "ceniza"],
}
const DEFAULT_ABILITIES := ["onda", "remate", "embate", "saeta"]

var path := PATH
var data := defaults()


static func defaults() -> Dictionary:
	return {"ceniza": 0, "total": 0, "nivel": 1, "forja": {}, "armas": Weapons.BASIC.duplicate(),
		"habilidades": DEFAULT_ABILITIES.duplicate()}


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


## Lo que se manda al anfitrión en una partida con un amigo.
func summary() -> Dictionary:
	return {"nivel": level(), "forja": data["forja"].duplicate(), "armas": data["armas"].duplicate(),
		"habilidades": data["habilidades"].duplicate()}


## Aplica La Forja y el equipo a un jugador recién creado.
static func apply(p, profile: Dictionary) -> void:
	var d := clean(profile)
	var forge: Dictionary = d["forja"]
	p.max_hp += 12.0 * forge.get("vigor", 0)
	p.hp = p.max_hp
	p.max_st += 7.0 * forge.get("aguante", 0)
	p.st = p.max_st
	p.st_regen *= 1.0 + 0.07 * forge.get("aguante", 0)
	p.damage_mult += 0.06 * forge.get("filo", 0)
	p.armor = 1.0 - 0.04 * forge.get("coraza", 0)
	p.fury_mult *= 1.0 + 0.12 * forge.get("furia", 0)
	p.abilities.max_flasks += int(forge.get("frascos", 0))
	p.abilities.flasks = p.abilities.max_flasks
	p.abilities.flask_heal += 0.08 * forge.get("alquimia", 0)
	p.abilities.cooldown_mult *= 1.0 - 0.06 * forge.get("presteza", 0)
	p.finisher_mult += 0.1 * forge.get("ejecutor", 0)
	p.ash_mult += 0.12 * forge.get("codicia", 0)
	p.weapons = d["armas"].duplicate()
	p.slots = d["habilidades"].duplicate()
