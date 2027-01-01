## Las seis formas de un comandante. Cada nivel trae la siguiente: a media vida se transforma
## y usa más seguido su ataque propio. Desde el nivel 7 vuelven las mismas seis, más fuertes.
extends RefCounted

## Cada comandante es distinto: sus propios ataques (ninguno se repite), su arma, su vida, su daño,
## su velocidad, cuánto avisa y una maña que solo tiene él.
const FORMS := [
	{"titulo": "Señor de las Brasas", "color": Color(1.0, 0.42, 0.08), "tamano": 1.15, "velocidad": 1.1,
		"ataques": ["barrido", "cruz"], "arma": "mandoble", "vida": 1.0, "dano": 1.0, "paso": 1.0, "calma": 1.0,
		"aviso": "Arde el suelo a su alrededor y deja fuego por donde pisa."},
	{"titulo": "Heraldo del Hielo", "color": Color(0.45, 0.75, 1.0), "tamano": 1.15, "velocidad": 1.05,
		"ataques": ["ola", "marca"], "arma": "lanza", "vida": 1.2, "dano": 0.9, "paso": 0.82, "calma": 1.1,
		"aviso": "Su escarcha te frena si te acercas: entra, pega y sal."},
	{"titulo": "Voz de la Tormenta", "color": Color(0.75, 0.6, 1.0), "tamano": 1.12, "velocidad": 1.2,
		"ataques": ["tormenta"], "arma": "estoque", "vida": 0.8, "dano": 0.9, "paso": 1.32, "calma": 0.9,
		"aviso": "Se envuelve en estática: rompe el escudo antes de poder herirlo."},
	{"titulo": "el Portapeste", "color": Color(0.45, 0.95, 0.25), "tamano": 1.2, "velocidad": 1.05,
		"ataques": ["lluvia", "vortice"], "arma": "mayal", "vida": 1.3, "dano": 0.85, "paso": 0.9, "calma": 1.05,
		"aviso": "Se cura mientras no lo golpeas: no le des tregua."},
	{"titulo": "la Sombra", "color": Color(0.65, 0.2, 0.9), "tamano": 1.05, "velocidad": 1.3,
		"ataques": ["embestida", "salto"], "arma": "sable", "vida": 0.72, "dano": 1.25, "paso": 1.45, "calma": 0.85,
		"aviso": "Frágil y veloz: esquiva tus golpes, espera a que falle el suyo."},
	{"titulo": "el Coloso", "color": Color(0.95, 0.75, 0.3), "tamano": 1.45, "velocidad": 0.92,
		"ataques": ["mazazos"], "arma": "martillo", "vida": 1.6, "dano": 1.3, "paso": 0.7, "calma": 1.25,
		"aviso": "Su coraza frena los golpes: castígalo justo después de que ataque."},
]


static func of(level: int) -> Dictionary:
	return FORMS[index(level)]


static func index(level: int) -> int:
	return posmod(level - 1, FORMS.size())


## El ataque propio de la forma `form`. `turn` cuenta las veces que ya lo ha usado.
static func signature(boss, form: int, turn: int) -> void:
	var world = boss.world
	var alive: Array = world.players.filter(func(p): return p.is_alive())
	if alive.is_empty():
		return
	var warn: float = preload("res://src/core/levels.gd").warning(boss.stage)
	var here: Vector3 = boss.global_position
	var color: Color = FORMS[form]["color"]
	world.sound("aviso")
	world.sparks(here + Vector3(0, 1.6, 0), color, 34, 6.0)
	match form:
		0:  # anillo de fuego y una llamarada a los pies de cada uno
			for i in 8:
				world.zone(here + Vector3(5.0, 0, 0).rotated(Vector3.UP, TAU * i / 8.0 + turn * 0.4), 1.7, warn + 0.35,
					boss._amount(18.0), false, boss.net_id, "fuego")
			for p in alive:
				world.zone(p.global_position, 2.2, warn + 0.1, boss._amount(20.0), false, boss.net_id, "fuego")
		1:  # hileras de escarcha que avanzan hacia cada jugador
			for p in alive:
				var dir: Vector3 = p.global_position - here
				dir.y = 0
				dir = dir.normalized() if dir.length() > 0.5 else boss.forward()
				for i in 4:
					world.zone(here + dir * (2.6 + i * 2.6), 1.6, warn * 0.6 + i * 0.22, boss._amount(20.0), false, boss.net_id, "lento")
		2:  # rayos uno detrás de otro
			for i in 7:
				var p = alive[i % alive.size()]
				var at: Vector3 = p.global_position
				if i >= alive.size():
					at += Vector3(boss.rng.randf_range(1.5, 4.0), 0, 0).rotated(Vector3.UP, boss.rng.randf() * TAU)
				world.zone(at, 1.6, warn * 0.8 + i * 0.2, boss._amount(16.0), false, boss.net_id, "rayo")
		3:  # charcos que se quedan y un estallido tóxico bajo cada uno
			for i in 3:
				var at := here + Vector3(boss.rng.randf_range(2.5, 6.0), 0, 0).rotated(Vector3.UP, TAU * i / 3.0 + boss.rng.randf())
				world.patch(at, 2.0, 7.0, boss._amount(6.0), "veneno", 1)
			for p in alive:
				world.zone(p.global_position, 2.2, warn + 0.2, boss._amount(16.0), false, boss.net_id, "veneno")
		4:  # salta a la espalda de alguien
			var prey = alive[boss.rng.randi_range(0, alive.size() - 1)]
			var behind: Vector3 = world.safe_point(prey.global_position, prey.global_position - prey.forward() * 2.8)
			world.sparks(here + Vector3(0, 0.6, 0), color, 40, 5.0)
			boss.global_position = behind
			boss.reset_physics_interpolation()
			boss.face(prey.global_position - behind)
			world.sparks(behind + Vector3(0, 0.6, 0), color, 40, 5.0)
			world.zone(behind, 2.8, warn * 0.75, boss._amount(28.0), false, boss.net_id)
		5:  # dos anillos de temblor, uno tras otro
			for ring in [[4.0, 7, 0.0], [7.6, 12, 0.55]]:
				for i in ring[1]:
					world.zone(here + Vector3(ring[0], 0, 0).rotated(Vector3.UP, TAU * i / ring[1]), 1.5, warn + ring[2],
						boss._amount(20.0), false, boss.net_id)
