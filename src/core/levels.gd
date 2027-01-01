## Cómo cambia la fortaleza con el nivel de campaña y con cuántos juegan: más dura,
## enemigos nuevos y más por desbloquear. Lógica pura (sin 3D), fácil de probar y de ajustar.
extends RefCounted

const Foes = preload("res://src/core/foes.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Boons = preload("res://src/core/boons.gd")
const Abilities = preload("res://src/actors/abilities.gd")
const EnemyGen = preload("res://src/core/enemy_gen.gd")

const FINAL := 30  # hasta aquí cada nivel trae algo nuevo; después sigue sin fin

## Cada nivel es una zona distinta, con su color y su suelo. En casi todas los enemigos aguantan un
## elemento y temen otro: hay que cambiar de brasero. "estilo" elige los adornos (decor.gd).
const THEMES := [
	{"nombre": "Las Murallas", "niebla": Color(0.1, 0.085, 0.075), "ambiente": Color(0.5, 0.47, 0.5), "antorcha": Color(1.0, 0.6, 0.25), "luna": Color(0.82, 0.8, 0.82),
		"estilo": 0, "suelo": Color(0, 0, 0, 0), "resiste": "", "teme": "", "adorno": "", "fauna": [],
		"aliento": 1.0, "paso": 1.0, "aviso": ""},
	{"nombre": "Las Dunas Muertas", "niebla": Color(0.3, 0.2, 0.08), "ambiente": Color(0.75, 0.62, 0.4), "antorcha": Color(1.0, 0.72, 0.3), "luna": Color(1.0, 0.9, 0.62),
		"estilo": 0, "suelo": Color(0.85, 0.66, 0.33, 0.75), "resiste": "fuego", "teme": "hielo", "adorno": "arena", "fauna": ["bombardero", "lobo", "serpiente", "lancero"],
		"aliento": 0.8, "paso": 1.0, "aviso": "El calor te ahoga: recuperas resistencia más lento."},
	{"nombre": "El Pantano Podrido", "niebla": Color(0.08, 0.12, 0.02), "ambiente": Color(0.46, 0.58, 0.3), "antorcha": Color(0.7, 0.95, 0.25), "luna": Color(0.76, 0.9, 0.52),
		"estilo": 3, "suelo": Color(0.22, 0.36, 0.05, 0.55), "resiste": "veneno", "teme": "fuego", "adorno": "juncos", "fauna": ["serpiente", "arana", "rata", "chaman"],
		"aliento": 1.0, "paso": 1.0, "aviso": ""},
	{"nombre": "Las Cumbres Heladas", "niebla": Color(0.16, 0.21, 0.3), "ambiente": Color(0.6, 0.72, 0.9), "antorcha": Color(0.55, 0.8, 1.0), "luna": Color(0.82, 0.92, 1.0),
		"estilo": 4, "suelo": Color(0.86, 0.93, 1.0, 0.65), "resiste": "hielo", "teme": "fuego", "adorno": "hielo", "fauna": ["lobo", "oso", "criomante", "jabali"],
		"aliento": 1.0, "paso": 1.0, "aviso": ""},
	{"nombre": "Las Cisternas Inundadas", "niebla": Color(0.02, 0.11, 0.18), "ambiente": Color(0.35, 0.55, 0.75), "antorcha": Color(0.35, 0.85, 1.0), "luna": Color(0.6, 0.85, 1.0),
		"estilo": 1, "suelo": Color(0.05, 0.34, 0.55, 0.62), "resiste": "fuego", "teme": "rayo", "adorno": "agua", "fauna": ["serpiente", "rata", "lancero", "escudero"],
		"aliento": 1.0, "paso": 0.9, "aviso": "El agua frena a todos: cuesta más escapar."},
	{"nombre": "La Forja Negra", "niebla": Color(0.17, 0.05, 0.02), "ambiente": Color(0.62, 0.42, 0.36), "antorcha": Color(1.0, 0.36, 0.1), "luna": Color(1.0, 0.68, 0.55),
		"estilo": 2, "suelo": Color(0.35, 0.07, 0.02, 0.45), "resiste": "fuego", "teme": "hielo", "adorno": "brasas", "fauna": ["bruto", "portabrasas", "bombardero"],
		"aliento": 1.0, "paso": 1.0, "aviso": ""},
	{"nombre": "Las Catacumbas", "niebla": Color(0.04, 0.11, 0.08), "ambiente": Color(0.4, 0.55, 0.47), "antorcha": Color(0.45, 0.95, 0.6), "luna": Color(0.65, 0.9, 0.75),
		"estilo": 1, "suelo": Color(0.03, 0.09, 0.07, 0.4), "resiste": "veneno", "teme": "fuego", "adorno": "huesos", "fauna": ["nigromante", "espectro", "rata", "asesino"],
		"aliento": 1.0, "paso": 1.0, "aviso": ""},
	{"nombre": "El Trono de Ceniza", "niebla": Color(0.09, 0.07, 0.14), "ambiente": Color(0.55, 0.52, 0.7), "antorcha": Color(0.75, 0.6, 1.0), "luna": Color(0.82, 0.8, 1.0),
		"estilo": 5, "suelo": Color(0.22, 0.14, 0.34, 0.4), "resiste": "rayo", "teme": "veneno", "adorno": "ceniza", "fauna": ["caballero", "gargola", "hechicero", "segador"],
		"aliento": 1.0, "paso": 1.0, "aviso": ""},
]

const BossForms = preload("res://src/actors/boss_forms.gd")

## Ataques del comandante y desde qué nivel los conoce. "marca" solo sale con compañeros.
const BOSS_ATTACKS := {"barrido": 1, "salto": 1, "embestida": 2, "lluvia": 3, "ola": 5, "mazazos": 7,
	"cruz": 11, "tormenta": 16, "vortice": 21}
const BOSS_NAMES := {"barrido": "Torbellino", "salto": "Aplastamiento", "embestida": "Embestida", "lluvia": "Lluvia de ceniza",
	"ola": "Ola de ceniza", "mazazos": "Tres mazazos", "cruz": "Cruz de fuego", "tormenta": "Tormenta de ceniza", "vortice": "Vórtice"}

## Bestias legendarias que se cazan en su guarida cada cinco niveles.
const HUNTS := {5: "oso", 10: "jabali", 15: "arana", 20: "lobo", 25: "serpiente", 30: "cuervo"}
const HUNT_NAMES := {"oso": "El Viejo Oso", "jabali": "Colmillo de Hierro", "arana": "La Tejedora", "lobo": "El Alfa Gris",
	"serpiente": "La Sierpe Ancestral", "cuervo": "El Cuervo de Ceniza"}


## Los primeros niveles perdonan: 0 en el primero, 1 (sin ayuda) desde el sexto.
static func settled(level: int) -> float:
	return clampf((level - 1) / 5.0, 0.0, 1.0)


## Descuento de vida y de golpes a los enemigos mientras se aprende.
static func early_hp(level: int) -> float:
	return lerpf(0.94, 1.1, settled(level))


static func early_damage(level: int) -> float:
	return lerpf(0.9, 1.12, settled(level))


static func hp(level: int) -> float:
	return 1.0 + 0.12 * minf(level - 1, 9) + 0.08 * maxf(level - 10, 0)


static func damage(level: int) -> float:
	return 1.0 + 0.08 * minf(level - 1, 9) + 0.045 * maxf(level - 10, 0)


static func speed(level: int) -> float:
	return 1.0 + minf(0.015 * (level - 1), 0.16)


static func aggression(level: int) -> float:
	return 1.05 + minf(0.045 * (level - 1), 0.8)


## Cuánto avisa en rojo un soldado antes de pegar (cada vez menos).
static func warning(level: int) -> float:
	return maxf(1.35 - 0.035 * (level - 1), 1.02)


## Cuántos enemigos pueden atacar a la vez, además de uno por jugador.
static func attackers(level: int) -> int:
	if level < 5:
		return 1
	return 2 if level < 14 else 3


## Guardias por sala: [mínimo, máximo].
static func guards(level: int) -> Array:
	if level <= 1:
		return [2, 2]
	if level <= 8:
		return [2, 3]
	return [3, 4]


static func captains(level: int, players := 1) -> int:
	return clampi(1 + level / 3, 1, 7) + [0, 0, 1, 1, 2][clampi(players, 1, 4)]


## Cuántos capitanes vivos guarda la crónica.
static func roster(level: int) -> int:
	return clampi(6 + level / 2, 6, 18)


static func affix_chance(level: int, players := 1) -> float:
	if level < 3:
		return 0.0
	return minf(0.08 + 0.022 * (level - 3), 0.45) + 0.06 * (players - 1)


static func affix_count(level: int) -> int:
	if level < 10:
		return 1
	return 2 if level < 24 else 3


## Salas del camino principal: [mínimo, máximo].
static func path_rooms(level: int) -> Array:
	if level <= 1:
		return [6, 7]
	if level <= 3:
		return [7, 8]
	if level <= 7:
		return [8, 9]
	return [9, 11] if level <= 15 else [10, 12]


static func branches(level: int) -> Array:
	if level <= 1:
		return [3, 4]
	if level <= 5:
		return [4, 5]
	return [5, 6] if level <= 15 else [6, 8]


static func theme_index(level: int) -> int:
	return posmod(level - 1, THEMES.size())


static func theme(level: int) -> Dictionary:
	return THEMES[theme_index(level)]


static func boss_attacks(level: int, players := 1) -> Array:
	var out: Array = BossForms.of(level)["ataques"].duplicate()
	if players < 2 and out.size() > 1:
		out.erase("marca")
	return out


## El primer comandante es para aprender: algo menos de vida y golpes.
static func boss_strength(level: int) -> float:
	return minf(1.0 + 0.06 * (level - 1), 1.18)


static func boss_warning(level: int) -> float:
	return maxf(1.0 - 0.025 * (level - 1), 0.72)


static func boss_pause(level: int, players := 1) -> float:
	return maxf(1.0 - 0.035 * (level - 1), 0.62) * (1.0 - 0.07 * (players - 1))


## Con compañeros, la fortaleza se pone más brava: vida y daño de todos.
static func crowd_hp(players: int, level := FINAL) -> float:
	return 1.0 + lerpf(0.48, 0.65, settled(level)) * (players - 1)


static func crowd_damage(players: int, level := FINAL) -> float:
	return 1.0 + 0.08 * (players - 1) * lerpf(0.5, 1.0, settled(level))


## La bestia legendaria de este nivel ("" si no hay): fija cada cinco niveles y,
## desde el seis, a veces aparece otra ya conocida.
static func hunt(level: int, roll: float) -> String:
	if HUNTS.has(level):
		return HUNTS[level]
	var beasts: Array = HUNTS.values()
	if level > FINAL:
		return beasts[level % beasts.size()] if roll < 0.6 else ""
	var seen: Array = HUNTS.keys().filter(func(l): return l < level)
	if level >= 6 and not seen.is_empty() and roll < 0.18:
		return HUNTS[seen[int(roll * 1000.0) % seen.size()]]
	return ""


## Lo que se estrena en un nivel, en frases cortas.
static func news(level: int) -> Array:
	var out: Array = []
	if level <= 1:
		return out
	if theme_index(level) != theme_index(level - 1):
		out.append("Nueva zona: %s" % theme(level)["nombre"])
	for id in Foes.DATA:
		if Foes.DATA[id]["nivel"] == level:
			out.append("Nuevo enemigo: %s" % Foes.DATA[id]["nombre"])
	if HUNTS.has(level):
		out.append("Cacería: %s" % HUNT_NAMES[HUNTS[level]])
	for id in Foes.AFFIXES:
		if Foes.AFFIXES[id]["nivel"] == level:
			out.append("Nueva rareza: %s" % Foes.AFFIXES[id]["nombre"])
	for id in EnemyGen.DONES:
		if EnemyGen.DONES[id][2] == level:
			out.append("Capitanes con don nuevo: %s" % EnemyGen.DONES[id][0])
	for id in Weapons.ORDER:
		if Weapons.DATA[id]["nivel"] == level:
			out.append("Nueva arma: %s" % Weapons.DATA[id]["nombre"])
	for id in Abilities.ORDER:
		if Abilities.DATA[id]["nivel"] == level:
			out.append("Nueva habilidad: %s" % Abilities.DATA[id]["nombre"])
	var boons: Array = []
	for id in Boons.DATA:
		if Boons.DATA[id][2] == level:
			boons.append(Boons.DATA[id][0])
	if not boons.is_empty():
		out.append("Nuevas mejoras de asalto: %s" % ", ".join(boons))
	for id in BOSS_ATTACKS:
		if BOSS_ATTACKS[id] == level:
			out.append("El comandante aprende: %s" % BOSS_NAMES[id])
	match level:
		2:
			out.append("Llega el mercader. Y ojo con los cofres")
		3:
			out.append("Salas de desafío y pactos de ceniza")
	return out
