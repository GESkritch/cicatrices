## Cómo cambia la fortaleza con el nivel de campaña: más dura, enemigos nuevos y más por desbloquear.
## Lógica pura (sin 3D), fácil de probar y de ajustar.
extends RefCounted

const Foes = preload("res://src/core/foes.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Boons = preload("res://src/core/boons.gd")
const Abilities = preload("res://src/actors/abilities.gd")

const FINAL := 10  # hasta aquí cada nivel trae algo nuevo; después sigue subiendo

## Cada tres niveles cambia el ambiente.
const THEMES := [
	{"nombre": "Las Murallas", "niebla": Color(0.1, 0.085, 0.075), "ambiente": Color(0.5, 0.47, 0.5), "antorcha": Color(1.0, 0.6, 0.25), "luna": Color(0.82, 0.8, 0.82)},
	{"nombre": "Las Catacumbas", "niebla": Color(0.04, 0.11, 0.08), "ambiente": Color(0.4, 0.55, 0.47), "antorcha": Color(0.45, 0.95, 0.6), "luna": Color(0.65, 0.9, 0.75)},
	{"nombre": "La Forja Negra", "niebla": Color(0.17, 0.05, 0.02), "ambiente": Color(0.62, 0.42, 0.36), "antorcha": Color(1.0, 0.36, 0.1), "luna": Color(1.0, 0.68, 0.55)},
	{"nombre": "El Trono de Ceniza", "niebla": Color(0.09, 0.07, 0.14), "ambiente": Color(0.55, 0.52, 0.7), "antorcha": Color(0.75, 0.6, 1.0), "luna": Color(0.82, 0.8, 1.0)},
]

## Ataques del comandante y desde qué nivel los conoce.
const BOSS_ATTACKS := {"barrido": 1, "salto": 1, "embestida": 2, "lluvia": 3, "ola": 5, "mazazos": 7}
const BOSS_NAMES := {"embestida": "Embestida", "lluvia": "Lluvia de ceniza", "ola": "Ola de ceniza", "mazazos": "Tres mazazos"}


static func hp(level: int) -> float:
	return 1.0 + 0.11 * (level - 1)


static func damage(level: int) -> float:
	return 1.0 + 0.075 * (level - 1)


static func speed(level: int) -> float:
	return 1.0 + minf(0.015 * (level - 1), 0.16)


static func aggression(level: int) -> float:
	return 1.0 + minf(0.045 * (level - 1), 0.5)


## Cuánto avisa en rojo un soldado antes de pegar (cada vez menos).
static func warning(level: int) -> float:
	return maxf(1.45 - 0.035 * (level - 1), 1.1)


## Cuántos enemigos pueden atacar a la vez, además de uno por jugador.
static func attackers(level: int) -> int:
	return 1 if level < 5 else 2


## Guardias por sala: [mínimo, máximo].
static func guards(level: int) -> Array:
	if level <= 1:
		return [1, 2]
	if level <= 3:
		return [2, 2]
	if level <= 5:
		return [2, 3]
	return [2, 3] if level <= 8 else [3, 4]


static func captains(level: int) -> int:
	return clampi(2 + level / 2, 2, 4)


static func affix_chance(level: int) -> float:
	return 0.0 if level < 3 else minf(0.1 + 0.04 * (level - 3), 0.45)


static func affix_count(level: int) -> int:
	return 2 if level >= 9 else 1


## Salas del camino principal: [mínimo, máximo].
static func path_rooms(level: int) -> Array:
	if level <= 1:
		return [5, 6]
	if level <= 3:
		return [6, 7]
	return [7, 8] if level <= 6 else [8, 9]


static func branches(level: int) -> Array:
	if level <= 1:
		return [2, 3]
	return [3, 4] if level <= 4 else [4, 5]


static func theme(level: int) -> Dictionary:
	return THEMES[clampi((level - 1) / 3, 0, THEMES.size() - 1)]


static func boss_attacks(level: int) -> Array:
	return BOSS_ATTACKS.keys().filter(func(id): return BOSS_ATTACKS[id] <= level)


## Los dos primeros comandantes son para aprender: menos vida y golpes más flojos.
static func boss_strength(level: int) -> float:
	return minf(0.78 + 0.11 * (level - 1), 1.0)


static func boss_warning(level: int) -> float:
	return maxf(1.0 - 0.03 * (level - 1), 0.74)


static func boss_pause(level: int) -> float:
	return maxf(1.0 - 0.04 * (level - 1), 0.66)


## Lo que se estrena en un nivel, en frases cortas: enemigo, desbloqueos y jefe.
static func news(level: int) -> Array:
	var out: Array = []
	for id in Foes.DATA:
		if Foes.DATA[id]["nivel"] == level and level > 1:
			out.append("Nuevo enemigo: %s" % Foes.DATA[id]["nombre"])
	for id in Weapons.ORDER:
		if Weapons.DATA[id]["nivel"] == level and level > 1:
			out.append("Nueva arma: %s" % Weapons.DATA[id]["nombre"])
	for id in Abilities.ORDER:
		if Abilities.DATA[id]["nivel"] == level and level > 1:
			out.append("Nueva habilidad: %s" % Abilities.DATA[id]["nombre"])
	for id in Boons.DATA:
		if Boons.DATA[id][2] == level and level > 1:
			out.append("Nueva mejora de asalto: %s" % Boons.DATA[id][0])
	for id in BOSS_ATTACKS:
		if BOSS_ATTACKS[id] == level and level > 1:
			out.append("El comandante aprende: %s" % BOSS_NAMES.get(id, id))
	return out
