## Mejoras que se eligen durante un asalto. Solo duran esa partida.
extends RefCounted

const SeedUtil = preload("res://src/core/seed_util.gd")

## id: [nombre, qué hace, nivel de campaña en que empieza a salir]
const DATA := {
	"filo": ["Filo voraz", "+15% de daño", 1],
	"corazon": ["Corazón de roble", "+25 de vida máxima y curas 40", 1],
	"sangre": ["Sed de sangre", "Recuperas 3 de vida al acertar", 1],
	"aliento": ["Aliento largo", "La resistencia vuelve un 40% más rápido", 1],
	"ira": ["Ira antigua", "La Furia se llena un 50% más rápido", 1],
	"reflejos": ["Ojo de halcón", "Desviar es mucho más fácil", 1],
	"pies": ["Pies ligeros", "Te mueves más rápido y esquivar cuesta menos", 1],
	"alforja": ["Alforja honda", "Un frasco más, y lleno", 1],
	"memoria": ["Manos rápidas", "Las habilidades se recargan un 35% antes", 1],
	"trueno": ["Desvío atronador", "Cada desvío suelta una onda que daña y aparta", 1],
	"estallido": ["Golpe que estalla", "El golpe final del combo daña a los de alrededor", 1],
	"danza": ["Paso cortante", "Esquivar rozando a un enemigo lo hiere", 1],
	"fenix": ["Última brasa", "Una vez por asalto, un golpe mortal no te mata", 1],
	"espinas": ["Manto de espinas", "Quien te golpea de cerca se hiere", 2],
	"cazador": ["Cazador de nombres", "+25% de daño a capitanes, élites y comandantes", 3],
	"sangre_fria": ["Sangre fría", "Con menos de la mitad de vida, +30% de daño", 4],
	"ceniza_viva": ["Ceniza viva", "Quien muere a tus manos estalla", 6],
}
const REPEATABLE := ["filo", "corazon", "sangre"]


## Tres opciones distintas; la misma semilla y momento dan las mismas.
static func offer(seed_text: String, number: int, player_id: String, owned: Array, level := 1) -> Array:
	var rng := SeedUtil.rng(seed_text, "mejora %d %s" % [number, player_id])
	var pool: Array = DATA.keys().filter(func(id): return DATA[id][2] <= level and (id in REPEATABLE or not id in owned))
	var out: Array = []
	while out.size() < 3 and not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


static func apply(p, id: String) -> void:
	p.boons.append(id)
	match id:
		"filo":
			p.damage_mult += 0.15
		"corazon":
			p.max_hp += 25.0
			p.heal(40.0)
		"sangre":
			p.lifesteal += 3.0
		"aliento":
			p.st_regen *= 1.4
		"ira":
			p.fury_mult *= 1.5
		"reflejos":
			p.parry_window = 0.28
		"pies":
			p.base_speed *= 1.12
			p.dodge_cost = 14.0
		"alforja":
			p.abilities.max_flasks += 1
			p.abilities.flasks += 1
		"memoria":
			p.abilities.cooldown_mult *= 0.65
		"fenix":
			p.rebirth = 1
